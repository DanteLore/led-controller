#include "player.h"
#include "library.h"
#include "esp_log.h"
#include "esp_timer.h"
#include "nvs.h"
#include <math.h>
#include <string.h>

// Perceptual, so 50% looks half as bright (roughly 22% PWM after gamma)
#define BRIGHTNESS_DEFAULT 50

// Speed is in knob steps; every SPEED_STEPS_PER_DOUBLING steps doubles it,
// so each click feels like the same-sized change at any speed
#define SPEED_STEPS_PER_DOUBLING  5
#define SPEED_STEPS_MAX          15   // ±15 steps = 1/8x to 8x

// Brightness, speeds and the patch playing are saved this long after the last change, so
// turning a knob writes the flash once rather than on every click
#define SAVE_DELAY_US  (3 * 1000000)

#define NVS_NAMESPACE  "player"
#define NVS_KEY        "settings"
#define SETTINGS_VERSION 2

static const char *TAG = "player";

// Each patch remembers its own speed, by name: positions move when the
// library is saved. Room for the library plus a few old names.
#define SPEEDS_MAX  (PATCH_MAX * 2)
typedef struct {
    char name[PATCH_NAME_MAX + 1];
    int8_t steps;
} speed_t;

// What's saved in NVS
typedef struct {
    uint8_t version;
    uint8_t brightness;
    char patch[PATCH_NAME_MAX + 1];   // the last library patch played, to start on at boot
    uint8_t speed_count;
    speed_t speeds[SPEEDS_MAX];
} settings_t;

static int mode;
static settings_t settings = { .version = SETTINGS_VERSION, .brightness = BRIGHTNESS_DEFAULT };
static int64_t changed_us;          // when a setting last changed and wasn't saved; 0 = all saved

// What's showing this frame. The set is only valid with the library locked.
static const patch_set_t *showing_set;
static int showing_index;           // patch in the set
static bool draft;
static int slot;                    // mode, or the draft's patch
static char name[PATCH_NAME_MAX + 1];

// Effect time advances by real time × the mode's speed, so changing speed
// changes the rate of motion without making the effect jump
static int64_t effect_us, last_frame_us;

// What was on last frame, to spot changes from the knobs, switch or web
static uint32_t last_version;
static int last_slot = -1;
static bool was_draft;
static int last_step = -1;

static int clamp(int v, int lo, int hi)
{
    return v < lo ? lo : v > hi ? hi : v;
}

static float speed_multiplier(int steps)
{
    return powf(2.0f, (float)steps / SPEED_STEPS_PER_DOUBLING);
}

static int mode_count(void)
{
    return library_patches()->count;
}

// ---- Saved settings

static void load_settings(void)
{
    nvs_handle_t nvs;
    if (nvs_open(NVS_NAMESPACE, NVS_READONLY, &nvs) != ESP_OK)
        return;   // nothing saved yet
    settings_t saved;
    size_t size = sizeof(saved);
    if (nvs_get_blob(nvs, NVS_KEY, &saved, &size) == ESP_OK && size == sizeof(saved)
        && saved.version == SETTINGS_VERSION && saved.speed_count <= SPEEDS_MAX) {
        settings = saved;
        if (settings.brightness > BRIGHTNESS_MAX) settings.brightness = BRIGHTNESS_DEFAULT;
        settings.patch[PATCH_NAME_MAX] = 0;
        ESP_LOGI(TAG, "Saved settings: %s, brightness %d%%, %d speeds",
                 settings.patch, settings.brightness, settings.speed_count);
    }
    nvs_close(nvs);
}

static void save_settings(void)
{
    nvs_handle_t nvs;
    esp_err_t err = nvs_open(NVS_NAMESPACE, NVS_READWRITE, &nvs);
    if (err == ESP_OK) {
        err = nvs_set_blob(nvs, NVS_KEY, &settings, sizeof(settings));
        if (err == ESP_OK) err = nvs_commit(nvs);
        nvs_close(nvs);
    }
    if (err != ESP_OK)
        ESP_LOGW(TAG, "Couldn't save settings: %s", esp_err_to_name(err));
}

// Position of a patch in the library, or -1
static int library_position(const char *patch)
{
    const patch_set_t *set = library_patches();
    for (int i = 0; i < set->count; i++)
        if (strcmp(set->patches[i].name, patch) == 0) return i;
    return -1;
}

static bool in_library(const char *patch)
{
    return library_position(patch) >= 0;
}

// The speed remembered for a patch, or NULL if there isn't one
static speed_t *find_speed(const char *patch)
{
    for (int i = 0; i < settings.speed_count; i++)
        if (strcmp(settings.speeds[i].name, patch) == 0) return &settings.speeds[i];
    return NULL;
}

static int speed_steps(const char *patch)
{
    const speed_t *s = find_speed(patch);
    return s ? s->steps : 0;
}

// When the table is full, a name no longer in the library makes way
static void set_speed_steps(const char *patch, int steps)
{
    speed_t *s = find_speed(patch);
    if (!s && settings.speed_count < SPEEDS_MAX)
        s = &settings.speeds[settings.speed_count++];
    for (int i = 0; !s && i < SPEEDS_MAX; i++)
        if (!in_library(settings.speeds[i].name)) s = &settings.speeds[i];
    if (!s) return;
    strlcpy(s->name, patch, sizeof(s->name));
    s->steps = (int8_t)steps;
}

static void setting_changed(void)
{
    changed_us = esp_timer_get_time();
    if (!changed_us) changed_us = 1;
}

static void save_when_settled(int64_t now)
{
    if (changed_us && now - changed_us >= SAVE_DELAY_US) {
        save_settings();
        changed_us = 0;
    }
}

void player_init(void)
{
    load_settings();
    library_lock();
    // Back to the last patch played, or the library's default if it's gone
    int last = library_position(settings.patch);
    mode = last >= 0 ? last : library_patches()->startup;
    last_version = library_version();
    library_unlock();
    last_frame_us = esp_timer_get_time();
}

void player_step(int step)
{
    if (!step) return;
    library_lock();
    bool leaving_draft = library_draft() != NULL;
    mode = leaving_draft ? library_draft_index() : (mode + step + mode_count()) % mode_count();
    library_unlock();
    if (leaving_draft)
        library_stop_draft();
}

void player_select(int new_mode)
{
    mode = new_mode;
    library_stop_draft();
}

void player_set_brightness(int value)
{
    value = clamp(value, 0, BRIGHTNESS_MAX);
    if (value == settings.brightness) return;
    settings.brightness = (uint8_t)value;
    setting_changed();
}

// ---- Each frame, with the library locked

// A save may have changed or removed the patch at this position
static void follow_library(void)
{
    if (library_version() == last_version && mode < mode_count())
        return;
    last_version = library_version();
    if (mode >= mode_count())
        mode = 0;
    last_slot = -1;
}

// The draft if one's playing, or the mode
static void choose_what_to_show(void)
{
    const patch_set_t *draft_set = library_draft();
    draft = draft_set != NULL;
    showing_set = draft ? draft_set : library_patches();
    showing_index = draft ? library_draft_index() : mode;
    slot = showing_index;
}

static const char *showing_name(void)
{
    return showing_set->patches[showing_index].name;
}

// A different mode starts from its beginning; edits to the same draft
// patch carry on from where they are, so changes can be seen smoothly
static void notice_changes(void)
{
    bool moved = slot != last_slot || draft != was_draft;
    if (!moved && strcmp(showing_name(), name) == 0)
        return;
    if (moved)
        effect_us = 0;
    strlcpy(name, showing_name(), sizeof(name));
    ESP_LOGI(TAG, "%s %s", draft ? "Web draft" : "Patch", name);
    if (!draft && strcmp(settings.patch, name) != 0) {
        strlcpy(settings.patch, name, sizeof(settings.patch));
        setting_changed();
    }
    last_slot = slot;
    was_draft = draft;
    last_step = -1;
}

static void turn_knobs(int brightness_delta, int speed_delta)
{
    if (brightness_delta) {
        player_set_brightness(settings.brightness + brightness_delta);
        ESP_LOGI(TAG, "Brightness %d%%", settings.brightness);
    }
    if (speed_delta) {
        int steps = clamp(speed_steps(name) + speed_delta, -SPEED_STEPS_MAX, SPEED_STEPS_MAX);
        if (steps != speed_steps(name)) {
            set_speed_steps(name, steps);
            setting_changed();
        }
        ESP_LOGI(TAG, "Speed %.2fx", speed_multiplier(steps));
    }
}

static uint32_t advance_clock(int64_t now)
{
    effect_us += (int64_t)((now - last_frame_us) * speed_multiplier(speed_steps(name)));
    last_frame_us = now;
    return effect_us / 1000;
}

// Pulses hit as hard as the music does, boldly only when the tracker
// believes in the beat, and not at all in a breakdown
static void render_patch(uint32_t ms, const beat_state_t *beat, rgb16_t *frame, int count)
{
    uint32_t beat_milli = (uint32_t)(uint64_t)(beat->position * 1000);
    patch_render(showing_set, showing_index, ms, beat_milli, beat->pulse, frame, count);
    int playing = patch_playlist_step(showing_set, showing_index, ms);
    if (playing >= 0 && playing != last_step) {
        const patch_t *p = &showing_set->patches[showing_index];
        ESP_LOGI(TAG, "%s: %s", p->name, showing_set->patches[p->playlist[playing].patch].name);
    }
    last_step = playing;
}

void player_frame(int64_t now, int brightness_delta, int speed_delta, const beat_state_t *beat,
                  rgb16_t *frame, int count)
{
    library_lock();
    follow_library();
    choose_what_to_show();
    notice_changes();
    turn_knobs(brightness_delta, speed_delta);
    // The beat clock comes from the music, so the speed knob doesn't touch it
    uint32_t ms = advance_clock(now);
    render_patch(ms, beat, frame, count);
    library_unlock();
    save_when_settled(now);
}

player_status_t player_status(void)
{
    int steps = speed_steps(name);
    return (player_status_t){
        .mode = mode,
        .draft = draft,
        .name = name,
        .brightness = settings.brightness,
        .speed = speed_multiplier(steps),
        .speed_position = (float)(steps + SPEED_STEPS_MAX) / (2 * SPEED_STEPS_MAX),
        .level = (uint32_t)settings.brightness * LEVEL_FULL / BRIGHTNESS_MAX,
    };
}
