// Exports the main PCB's layout for pcb/build_pcb.py: run tools/make_pcb.sh
// rather than opening this. Echoes one JSON object per line, in panel
// coordinates (mm, x right and y down, seen from the front: the same as
// KiCad's top view, with the front face as KiCad's front).

include <face_plate.scad>
include <main_pcb.scad>

show_assembly = false;

function rot2(a, p) = [p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a)];
function q(s) = str("\"", s, "\"");

// Every part, with its pins where they go through the board
for (q_ = pcb_parts) {
    pins = [for (p = part_pins(q_[1])) q_[2] + rot2(q_[3], p)];
    echo(str("{\"kind\": \"part\", \"name\": ", q(q_[0]), ", \"ref\": ", q(split_ref(q_[0])),
             ", \"type\": ", q(q_[1]), ", \"face\": ", q(q_[4]),
             ", \"label\": ", len(q_) > 5 ? str(q_[5]) : "null", ", \"pins\": ", str(pins), "}"));
}

// The board: outline, corner radius, mounting holes
echo(str("{\"kind\": \"board\", \"min\": ", str(pcb_min), ", \"max\": ", str(pcb_max),
         ", \"corner_radius\": ", pcb_corner_radius, ", \"thickness\": ", pcb_thickness,
         ", \"holes\": ", str(pcb_posts), ", \"hole_diameter\": ", pcb_mounting_hole,
         ", \"screw_head\": ", pcb_screw_head[0], "}"));

// Behind the ESP32's antenna (see pcb_antenna_zone): a rectangle, through
// esp32_placement (rotation 180: panel x = 108 - board x, panel y = board y + 10)
antenna_inset = 1.27 + 0.3;
echo(str("{\"kind\": \"antenna\", \"min\": ",
         str([108 - (esp32_board_size.x + antenna_margin), esp32_header_rows_y[0] + antenna_inset + 10]),
         ", \"max\": ",
         str([108 - (esp32_board_size.x - esp32_antenna_length - antenna_margin), esp32_header_rows_y[1] - antenna_inset + 10]),
         "}"));

// The ESP32's header pins, by name (HARDWARE.md: B row at board y = row 0,
// T row at row 1, pin 1 at the USB end)
for (row = [0, 1], i = [0 : esp32_header_pins - 1])
    echo(str("{\"kind\": \"esp32_pin\", \"name\": ", q(str(row == 0 ? "B" : "T", i + 1)),
             ", \"at\": ", str(esp32_pin(row, i)), "}"));

// The mic's header pins, by name. NOT VERIFIED: the layout is from photos
// (see pcb/DESIGN.md, measurements).
mic_names = [["L/R", "WS", "SCK"], ["SD", "VDD", "GND"]];
for (row = [0, 1], i = [0 : 2])
    echo(str("{\"kind\": \"mic_pin\", \"name\": ", q(mic_names[row][i]), ", \"at\": ", str(mic_pin(row, i)), "}"));
