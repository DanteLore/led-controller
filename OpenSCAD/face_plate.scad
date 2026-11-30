// LED controller: front panel.
//
// Printed face down: the visible front face is z = 0, and everything
// behind the panel (the ESP32 board, later its standoffs) is at z > 0.
// Panel coordinates: origin at the bottom-left corner of the front face.

include <esp32.scad>
include <ky040.scad>
include <mini_toggle.scad>
include <inmp441.scad>
use <lib/shapes.scad>

// Curve smoothness: at most 2° per segment, segments no shorter than 0.2 mm.
// Big circles stay smooth, small holes don't get needlessly many sides.
$fa = 2;
$fs = 0.2;

// Opacity used by every color() in the board parts. $ variables pass down
// through module calls, so esp32($alpha = 0.3) fades the whole board.
$alpha = 1;


// *********************************************************************************
// Settings
// *********************************************************************************
// Settings with a "// [...]" comment show up in Window -> Customizer.
// They must be plain values (no maths), before the first module call.

/* [Fit check] */
// Lift the board off the back of the panel (mm)
board_gap = 0; // [0:0.5:30]
// How to show the board and encoders: ghost = see-through and left out of exports
board_display = "ghost"; // [solid, ghost, hidden]
// How see-through ghost parts are (lower = fainter)
ghost_opacity = 0.3; // [0.05:0.05:1]

/* [Panel] */
panel_size = [160, 50, 2];

/* [Window] */
// Set by hand to match the screen's viewable area. For now it matches the
// whole screen glass (50 x 26) until the viewable area is measured.
window_center = [65, 25];
window_size = [50, 26];
window_corner_radius = 2;
window_bevel = 1;

/* [Board placement] */
// Where the center of the board's screen sits on the panel. Set by hand to
// line the viewable area up with the window.
esp32_screen_position = [65, 25];   // screen glass left edge 40 mm from the panel edge
// Turns the board about the screen center. 180 = USB port on the right, by
// the switches (the firmware's SCREEN_FLIP turns the picture to match)
esp32_rotation = 180; // [0, 180]

/* [Encoder placement] */
// Turns each encoder about its shaft. 270 = board upright, long edge facing
// left, with the narrow side (7.9 mm from the shaft) towards the left
left_encoder_rotation = 270; // [0, 90, 180, 270]
// 270 gives the most room for the USB plug to its left
right_encoder_rotation = 270; // [0, 90, 180, 270]

/* [Switch placement] */
// 90 = levers throw along the panel's Y (up/down); 0 = along X
switch_rotation = 90; // [0, 90]
// Gap between the back of the panel and the switch body: the inner nut and washer (mm)
switch_nut_gap = 1.5; // [0:0.5:5]
// Tilt the levers to check clearance at either end of their throw (degrees)
switch_lever_angle = 0; // [-20:5:20]

/* [Mic placement] */
// Gap between the back of the panel and the mic board's front face (mm).
// Keep it above ~1.5 to clear the mic chip and the header solder tails.
mic_gap = 3; // [0:0.5:10]
// Turns the mic board about the hole, to line its headers up (degrees)
mic_rotation = 0; // [0:15:345]

/* [Panel] */
knob_diameter = 8;
switch_diameter = 6;
mic_diameter = 2;

// [x, y, diameter]
panel_holes = [
    [18,                 panel_size[1] / 2,                 knob_diameter],     // Left knob
    [panel_size[0] - 40, panel_size[1] / 2,                 knob_diameter],     // Right knob
    [panel_size[0] - 21, panel_size[1] / 4,                 switch_diameter],   // Top switch
    [panel_size[0] - 21, panel_size[1] - panel_size[1] / 4, switch_diameter],   // Bottom switch
    [8,                  panel_size[1] - 8,                 mic_diameter],      // Mic port
];


// *********************************************************************************
// Main
// *********************************************************************************

face_plate();

// Fit check only: the ESP32 board behind the window
translate([0, 0, board_gap])
    esp32_placement()
    fit_check()
    esp32();

// Fit check only: encoders (with knobs) in the two knob holes
encoder_placement(panel_holes[0], left_encoder_rotation) fit_check() ky040();
encoder_placement(panel_holes[1], right_encoder_rotation) fit_check() ky040();

// Fit check only: power switch (SPST) and mode switch (SPDT)
switch_placement(panel_holes[2]) fit_check() mts102(switch_lever_angle);
switch_placement(panel_holes[3]) fit_check() mts103(switch_lever_angle);

// Fit check only: mic board floating behind the mic hole (mounting to come)
mic_placement(panel_holes[4]) fit_check() inmp441();


// *********************************************************************************
// Modules
// *********************************************************************************

module face_plate() {
    color("grey")
    difference() {
        cube(panel_size);
        window();
        drill_holes(panel_holes, panel_size.z);
    }
}

module window() {
    translate(window_center - window_size / 2)
    beveled_cut(panel_size.z, window_bevel)
    rounded_rectangle(window_size, window_corner_radius);
}

// Moves its children from board coordinates to panel coordinates: the board
// flipped screen-side down, screen face centered on esp32_screen_position
// and resting on the back of the panel, turned by esp32_rotation.
// Anything tied to the board goes through this, e.g. later:
//   esp32_placement() for (h = esp32_mounting_holes) translate([h.x, h.y]) standoff();
module esp32_placement() {
    translate([esp32_screen_position.x, esp32_screen_position.y, panel_size.z])
    rotate([0, 0, esp32_rotation])
    rotate([180, 0, 0])
    translate(-esp32_screen_face_center)
    children();
}

// Moves its children from encoder coordinates to panel coordinates: the
// shaft through the hole at hole = [x, y, ...] pointing out of the front,
// with the encoder body against the back of the panel, turned by rotation.
module encoder_placement(hole, rotation = 0) {
    translate([hole.x, hole.y, panel_size.z])
    rotate([180, 0, 0])
    rotate([0, 0, rotation])
    children();
}

// Moves its children from switch coordinates to panel coordinates: the
// bushing through the hole pointing out of the front, with the body
// switch_nut_gap behind the panel (the inner nut sits in that gap).
module switch_placement(hole) {
    translate([hole.x, hole.y, panel_size.z + switch_nut_gap])
    rotate([180, 0, 0])
    rotate([0, 0, switch_rotation])
    children();
}

// Moves its children from mic coordinates to panel coordinates: the board
// centered behind the hole, front face toward the panel, mic_gap behind it.
module mic_placement(hole) {
    translate([hole.x, hole.y, panel_size.z + mic_gap])
    rotate([180, 0, 0])
    rotate([0, 0, mic_rotation])
    children();
}

// Shows its children according to board_display: solid, ghost (see-through,
// left out of renders and exports) or hidden. $alpha set here reaches every
// color() inside the children.
module fit_check() {
    if (board_display == "solid")
        children();
    else if (board_display == "ghost") {
        $alpha = ghost_opacity;
        %children();
    }
}
