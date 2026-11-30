// Fit checks for face_plate.scad. Run ./check.sh rather than opening this:
// it renders each check below in turn and reports any solid overlap.
//
// Each check is an intersection that should come out empty (or with zero
// volume, where two things just touch).

include <face_plate.scad>

check = "";      // which check to draw (set by check.sh)
a = 0;           // part indices into part_names, for check = "parts"
b = 1;

// The printed panel against each part's model: nothing printed may be inside a part
if (check == "esp32")    intersection() { face_plate(); esp32_placement() esp32(); }
if (check == "encoders") intersection() {
    face_plate();
    union() {
        encoder_placement(panel_holes[0], left_encoder_rotation) ky040(knob = false);
        encoder_placement(panel_holes[1], right_encoder_rotation) ky040(knob = false);
    }
}
if (check == "switches") intersection() {
    face_plate();
    union() {
        switch_placement(panel_holes[2]) mts102();
        switch_placement(panel_holes[3]) mts103();
    }
}
if (check == "mic")      intersection() { face_plate(); mic_placement(panel_holes[4]) inmp441(); }

// Two parts' keep-out volumes against each other
if (check == "parts")    intersection() { part_keepout(a, 0); part_keepout(b, 0); }

// Every rib sits in a gap, rib_clearance from all parts (the USB plug gap is cut on purpose)
if (check == "ribs")     intersection() { rib_blanks(); part_keepouts(rib_clearance, usb_plug = false); }
