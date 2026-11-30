// LED controller: front panel.
//
// Printed face down: the visible front face is z = 0, and everything
// behind the panel (outer wall, ribs, standoffs, screen and mic mounts) is at z > 0.
// Seen from the front, Y is flipped: high Y is the bottom of the panel.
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
// Set by hand to match the screen's viewable area (42 x 22: the glass less
// 6 mm at the USB end and 2 mm on the other sides). The glass rests behind
// the lip this leaves.
window_center = [73, 25];
window_size = [42, 22];
window_corner_radius = 2;
window_bevel = 1;

/* [Board placement] */
// Where the center of the board's screen sits on the panel. Set by hand to
// line the viewable area up with the window.
esp32_screen_position = [75, 25];   // screen glass left edge 50 mm from the panel edge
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
mic_gap = 2; // [1.5:0.5:10]
// Turns the mic board about the hole, to line its headers up (degrees)
mic_rotation = 0; // [0:15:345]

/* [Case] */
// Outer wall round the whole panel, extending back from the panel's back face
wall_thickness = 2;
wall_depth = 20;
// Ribs across the panel (along Y), cut back wherever a part needs room
rib_thickness = 1.6;
rib_height = 12;
// Gap kept between ribs and any part (mm)
rib_clearance = 0.5;

/* [Screen mount] */
// Glass held this far off the back of the panel, so screwing down never presses on it
screen_clearance = 0.3; // [0:0.1:1]
// Gap round the glass inside the holder, per side: small = snug
screen_fit = 0.15; // [0:0.05:0.5]
screen_holder_wall = 1.2;
// How far the holder reaches back from the panel (covers the glass edge)
screen_holder_depth = 1.5;
// Standoffs for M2 self-tapping screws (M2 x 6)
standoff_diameter = 4.5;
standoff_hole = 1.7;
// Gap kept between standoffs and parts on the board (mm)
standoff_clearance = 0.3;

/* [Mic mount] */
// Gap round the mic board in its pocket, per side
mic_pocket_fit = 0.2;
mic_pocket_wall = 1.2;
// Width of the ledge the board's front rests on (stays clear of the solder tails)
mic_ledge = 1.2;

/* [Holes] */
knob_diameter = 8;
switch_diameter = 6;
mic_diameter = 2;

// [x, y, diameter]
panel_holes = [
    [28,                 panel_size[1] / 2,                 knob_diameter],     // Left knob
    [panel_size[0] - 30, panel_size[1] / 2,                 knob_diameter],     // Right knob
    [panel_size[0] - 11, panel_size[1] / 4,                 switch_diameter],   // Top switch
    [panel_size[0] - 11, panel_size[1] - panel_size[1] / 4, switch_diameter],   // Bottom switch
    [11.5,               panel_size[1] - 11.5,              mic_diameter],      // Mic port (front view: bottom left)
];

// Which of esp32_mounting_holes get standoffs: the four corners. The pair at
// x = 7 would sit under the screen.
esp32_standoff_holes = [0, 1, 4, 5];

// Where the ribs run (panel x), in the gaps between parts. There's no room
// for one between the right encoder and the switches. check.sh checks every
// rib clears the parts by rib_clearance.
rib_x = [42, 116];

// Parts behind the panel, by index, for part_keepout() and check.sh
part_names = ["esp32", "left encoder", "right encoder", "power switch", "mode switch", "mic"];

// Draw the panel with the parts in place. check.sh turns this off.
show_assembly = true;

assert(window_bevel < panel_size.z, "window_bevel must be less than the panel thickness");


// *********************************************************************************
// Main
// *********************************************************************************

if (show_assembly) assembly();

// The printed panel, with every part shown in place for checking fit
module assembly() {
    face_plate();

    // The ESP32 board behind the window
    translate([0, 0, board_gap])
        esp32_placement()
        fit_check()
        esp32();

    // Encoders (with knobs) in the two knob holes
    encoder_placement(panel_holes[0], left_encoder_rotation) fit_check() ky040();
    encoder_placement(panel_holes[1], right_encoder_rotation) fit_check() ky040();

    // Power switch (SPST) and mode switch (SPDT)
    switch_placement(panel_holes[2]) fit_check() mts102(switch_lever_angle);
    switch_placement(panel_holes[3]) fit_check() mts103(switch_lever_angle);

    // Mic board in its pocket behind the mic hole
    mic_placement(panel_holes[4]) fit_check() inmp441();
}


// *********************************************************************************
// Modules
// *********************************************************************************

// The printed part: panel, outer wall, ribs and all the mounts, with the
// window and holes cut through.
module face_plate() {
    color("grey")
    difference() {
        union() {
            cube(panel_size);
            outer_wall();
            ribs();
            esp32_standoffs();
            screen_holder();
            mic_pocket();
        }
        window();
        drill_holes(panel_holes, panel_size.z);
        esp32_screw_holes();
    }
}

// 2 mm wall round the whole panel, running back wall_depth from the back face
module outer_wall() {
    difference() {
        cube([panel_size.x, panel_size.y, panel_size.z + wall_depth]);
        translate([wall_thickness, wall_thickness, -1])
            cube([panel_size.x - 2 * wall_thickness, panel_size.y - 2 * wall_thickness,
                  panel_size.z + wall_depth + 2]);
    }
}

// Ribs across the panel from wall to wall, stiffening it against button and
// knob presses. Cut back wherever a part (or the USB plug) needs room.
module ribs() {
    difference() {
        rib_blanks();
        part_keepouts(rib_clearance, usb_plug = false);
        usb_rib_cut(rib_clearance);
    }
}

// The ribs before anything is cut out of them
module rib_blanks() {
    for (x = rib_x)
        translate([x - rib_thickness / 2, wall_thickness - 0.01, panel_size.z - 0.01])
        cube([rib_thickness, panel_size.y - 2 * wall_thickness + 0.02, rib_height]);
}

// The gap the ribs leave for the USB plug, with its sides sloping out at
// 45° as they go back from the panel, so the rib ends are ramps rather than
// square steps. Narrowest (the plug's width) at the back of the panel.
module usb_rib_cut(c) {
    back = esp32_panel_back_z();                       // board coordinates
    deep = -esp32_usb_plug_room.z;                     // furthest back the cut reaches
    splay = back - deep;                               // 45°: widen 1 mm per mm back
    x0 = esp32_usb_offset.x - esp32_usb_plug_room.x;
    x1 = esp32_usb_offset.x;
    y = esp32_usb_offset.y + esp32_usb_size.y / 2;
    w = esp32_usb_plug_room.y / 2;

    esp32_placement()
    hull() {
        box_between([x0, y - w, back], [x1, y + w, back + 1], c);
        box_between([x0, y - w - splay, deep], [x1, y + w + splay, deep + 0.01], c);
    }
}

// One part's keep-out volume (by index into part_names), in place, grown by c
module part_keepout(i, c) {
    if (i == 0) esp32_placement() esp32_keepout(c);
    if (i == 1) encoder_placement(panel_holes[0], left_encoder_rotation) ky040_keepout(c);
    if (i == 2) encoder_placement(panel_holes[1], right_encoder_rotation) ky040_keepout(c);
    if (i == 3) switch_placement(panel_holes[2]) mini_toggle_keepout(c, switch_nut_gap, mts102_body_height);
    if (i == 4) switch_placement(panel_holes[3]) mini_toggle_keepout(c, switch_nut_gap, mts103_body_height);
    if (i == 5) mic_placement(panel_holes[4]) inmp441_keepout(c);
}

// Every part's keep-out volume, in place, grown by c.
// usb_plug = false leaves out the room for the USB plug.
module part_keepouts(c, usb_plug = true) {
    for (i = [0 : len(part_names) - 1]) part_keepout(i, c);
    if (usb_plug) esp32_placement() esp32_usb_plug_keepout(c);
}

// The back of the panel, in board coordinates (see esp32_placement)
function esp32_panel_back_z() = esp32_screen_face_center.z + screen_clearance;

// Standoffs from the back of the panel up to the PCB at the corner mounting
// holes, trimmed wherever they'd touch a part on the board.
// The holes at the far end sit right beside the glass (that's the board's
// design), so those standoffs get a flat face along the screen's end, about
// 0.5 mm from the screw hole: a clean D shape rather than a corner bitten out.
module esp32_standoffs() {
    esp32_placement()
    difference() {
        for (i = esp32_standoff_holes) {
            h = esp32_mounting_holes[i];
            translate([h.x, h.y, esp32_board_size.z])
                cylinder(d = standoff_diameter, h = esp32_panel_back_z() - esp32_board_size.z + 0.01);
        }
        esp32_front_keepout(standoff_clearance);
        screen_band(standoff_clearance);
    }
}

// The strip of board the screen runs along, the full width of the board
// (board coordinates), grown by c along X
module screen_band(c) {
    box_between([esp32_screen_offset.x - c, -1, esp32_board_size.z],
                [esp32_screen_offset.x + esp32_screen_size.x + c, esp32_board_size.y + 1,
                 esp32_screen_offset.z + esp32_screen_size.z + c]);
}

// Pilot holes for M2 self-tapping screws, through the standoffs and 1 mm
// into the panel (leaving 1 mm of front face). Use M2 x 6.
module esp32_screw_holes() {
    esp32_placement()
    for (i = esp32_standoff_holes) {
        h = esp32_mounting_holes[i];
        translate([h.x, h.y, -1])
            cylinder(d = standoff_hole, h = esp32_panel_back_z() + 2);
    }
}

// A frame round the screen glass on the back of the panel, holding it snugly
// in place sideways. Trimmed clear of the parts on the board.
module screen_holder() {
    top = esp32_panel_back_z() + 0.01;
    esp32_placement()
    difference() {
        translate([0, 0, top - 0.01 - screen_holder_depth])
        linear_extrude(screen_holder_depth + 0.01)
        difference() {
            offset(delta = screen_fit + screen_holder_wall) screen_outline();
            offset(delta = screen_fit) screen_outline();
        }
        esp32_front_keepout(standoff_clearance, screen = false);
    }
}

module screen_outline() {
    translate([esp32_screen_offset.x, esp32_screen_offset.y])
    square([esp32_screen_size.x, esp32_screen_size.y]);
}

// A round pocket behind the mic hole that the mic board drops into from the
// back. Its front rests on a ledge (forming a small sealed chamber behind the
// hole), and two keys fit the notches in the board's edge so it can't turn.
module mic_pocket() {
    top = mic_gap + 0.01;                         // the back of the panel, in mic coordinates
    bottom = -(inmp441_pcb_thickness + 0.4);      // just past the back of the board
    id = inmp441_pcb_diameter + 2 * mic_pocket_fit;

    mic_placement(panel_holes[4]) {
        // wall
        difference() {
            translate([0, 0, bottom]) cylinder(d = id + 2 * mic_pocket_wall, h = top - bottom);
            translate([0, 0, bottom - 1]) cylinder(d = id, h = top - bottom + 2);
        }
        // ledge the board's front rests on
        difference() {
            cylinder(d = id + 0.01, h = top);
            translate([0, 0, -1]) cylinder(d = id - 2 * mic_ledge, h = top + 2);
        }
        // keys into the edge notches
        for (a = inmp441_notch_angles)
            rotate([0, 0, a])
            translate([inmp441_pcb_diameter / 2, 0, bottom])
            cylinder(d = inmp441_notch_diameter - 2 * mic_pocket_fit, h = top - bottom);
    }
}

module window() {
    translate(window_center - window_size / 2)
    beveled_cut(panel_size.z, window_bevel)
    rounded_rectangle(window_size, window_corner_radius);
}

// Moves its children from board coordinates to panel coordinates: the board
// flipped screen-side down, screen face centered on esp32_screen_position
// screen_clearance off the back of the panel, turned by esp32_rotation.
// Anything tied to the board goes through this, e.g. later:
//   esp32_placement() for (h = esp32_mounting_holes) translate([h.x, h.y]) standoff();
module esp32_placement() {
    translate([esp32_screen_position.x, esp32_screen_position.y, panel_size.z + screen_clearance])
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
