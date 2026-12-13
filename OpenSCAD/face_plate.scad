// LED controller: front panel.
//
// Printed face down: the visible front face is z = 0, and everything
// behind the panel (outer wall, ribs, standoffs, screen and mic mounts) is at z > 0.
// Seen from the front, Y is flipped: high Y is the bottom of the panel.
// Panel coordinates: origin at the top-left corner, seen from the front.

include <esp32.scad>
include <ky040.scad>   // for the knob
include <ec11.scad>
include <mini_toggle.scad>
include <inmp441.scad>
use <lib/shapes.scad>

// Curve smoothness: big circles stay smooth, small holes don't get needlessly many sides
$fa = 2;
$fs = 0.2;

// Opacity used by every color() in the parts. $ variables pass down through
// module calls, so setting it on a call fades everything inside.
$alpha = 1;


// *********************************************************************************
// Settings
// *********************************************************************************
// Settings with a "// [...]" comment show up in Window -> Customizer.
// They must be plain values (no maths), before the first module call.

/* [Fit check] */
// Lift the ESP32 off the back of the panel
board_gap = 0; // [0:0.5:30]
// ghost = see-through and left out of exports
board_display = "ghost"; // [solid, ghost, hidden]
ghost_opacity = 0.3; // [0.05:0.05:1]

/* [Panel] */
panel_size = [160, 50, 2];

/* [Window] */
// Matches the screen's viewable area; the glass rests behind the lip this leaves
window_center = [73, 25];
window_size = [42, 22];
window_corner_radius = 2;
window_bevel = 1;

/* [Board placement] */
// Center of the screen glass, set so the viewable area lines up with the window
esp32_screen_position = [75, 25];
// 180 puts the USB port on the right, by the switches (the firmware's
// SCREEN_FLIP turns the picture to match)
esp32_rotation = 180; // [0, 180]

/* [Switch placement] */
// 90 = levers throw up/down; 0 = left/right
switch_rotation = 90; // [0, 90]
// Room for the inner nut and washer between the panel and the switch body
switch_nut_gap = 1.5; // [0:0.5:5]
// Tilt the levers to check clearance at either end of their throw
switch_lever_angle = 0; // [-20:5:20]

/* [Mic placement] */
// Between the panel and the board's front face, clearing the chip and solder tails
mic_gap = 2; // [1.5:0.5:10]
// Turn the board to line its headers up
mic_rotation = 0; // [0:15:345]

/* [Case] */
wall_thickness = 2;
wall_depth = 20;
rib_thickness = 1.6;
rib_height = 12;
rib_clearance = 0.5;

/* [Printing] */
// Printed face down. Rounded vertical corners warp less; a chamfer (not a
// fillet) on the front's bed edge prints cleanly and hides elephant's foot;
// fillets where ribs, posts, standoffs and the wall meet the panel's back
// make those joints stronger and print without supports.
corner_radius = 3; // [0:0.5:6]
front_chamfer = 0.6; // [0:0.1:1.5]
fillet_radius = 1.5; // [0:0.25:3]
fillet_step = 0.25;   // fillets are built in steps this tall

/* [PCB posts] */
// Posts off the back of the panel that the main PCB screws to (main_pcb.scad).
// Its front face sits behind the ESP32's header plastic and sockets.
pcb_socket_height = 8.5;
pcb_post_diameter = 6;
pcb_post_hole = 2.2;      // pilot for M2.5 self-tapping screws
// A post this close to the wall gets a web tying it in
pcb_post_web_gap = 3;
pcb_post_web_width = 3;
pcb_posts = [[5.5, 5.5], [5.5, 24], [38, 44.5], [119, 44.5], [140.5, 25], [140.5, 44.5]];

/* [Screen mount] */
// Keeps the glass off the panel, so screwing down never presses on it
screen_clearance = 0.3; // [0:0.1:1]
// Per side: small = snug
screen_fit = 0.15; // [0:0.05:0.5]
screen_holder_wall = 1.2;
screen_holder_depth = 1.5;
standoff_diameter = 4.5;
standoff_hole = 1.7;   // pilot for M2 self-tapping screws
standoff_clearance = 0.3;

/* [Mic mount] */
mic_pocket_fit = 0.2;   // per side
mic_pocket_wall = 1.2;
// The board's front rests on this, clear of the solder tails
mic_ledge = 1.2;

/* [Holes] */
knob_diameter = 8;
switch_diameter = 6;
mic_diameter = 2;

// [x, y, diameter]
panel_holes = [
    [28,                 panel_size[1] / 2,                 knob_diameter],     // Left knob
    [panel_size[0] - 30, panel_size[1] / 2,                 knob_diameter],     // Right knob
    [panel_size[0] - 11, panel_size[1] / 4,                 switch_diameter],   // Top switch: power
    [panel_size[0] - 11, panel_size[1] - panel_size[1] / 4, switch_diameter],   // Bottom switch: mode
    [11.5,               panel_size[1] - 11.5,              mic_diameter],      // Mic, bottom left
];

// The corner holes; the middle pair would be in the way of the screen's ribbon cable
esp32_standoff_holes = [0, 1, 4, 5];

// Panel x of each rib, in the gaps between parts. No room for one between the
// right encoder and the switches.
rib_x = [42, 116];

// Parts behind the panel, by index, for part_keepout() and check.sh
part_names = ["esp32", "left encoder", "right encoder", "power switch", "mode switch", "mic"];

// check.sh turns this off
show_assembly = true;

assert(window_bevel < panel_size.z, "window_bevel must be less than the panel thickness");
assert(corner_radius == 0 || corner_radius > wall_thickness, "corner_radius must be 0 or more than wall_thickness");

// The PCB's front face: the ESP32's back face (7.3 behind the front), its
// header plastic (2.5), the sockets, and 0.2 so the pins never bottom out
pcb_front_z = 7.3 + 2.5 + pcb_socket_height + 0.2;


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
    ec11_placement(panel_holes[0]) fit_check() ec11(knob_z = pcb_front_z + ec11_knob_gap);
    ec11_placement(panel_holes[1]) fit_check() ec11(knob_z = pcb_front_z + ec11_knob_gap);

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
            shell();
            ribs();
            esp32_standoffs();
            screen_holder();
            mic_pocket();
            pcb_posts();
        }
        window();
        drill_holes(panel_holes, panel_size.z);
        esp32_screw_holes();
    }
}

// The panel and its outer wall, rounded at the corners and chamfered round
// the front edge, with a fillet inside where the wall meets the panel
module shell() {
    difference() {
        hull() {
            linear_extrude(0.01) offset(delta = -front_chamfer) shell_outline();
            translate([0, 0, front_chamfer]) linear_extrude(panel_size.z + wall_depth - front_chamfer) shell_outline();
        }
        translate([0, 0, panel_size.z]) linear_extrude(wall_depth + 1) cavity_outline();
    }
    intersection() {
        base_fillet_inside(fillet_radius) cavity_outline();
        linear_extrude(panel_size.z + wall_depth) shell_outline();
    }
}

module shell_outline() {
    rounded_rectangle([panel_size.x, panel_size.y], corner_radius);
}

module cavity_outline() {
    translate([wall_thickness, wall_thickness])
    rounded_rectangle([panel_size.x - 2 * wall_thickness, panel_size.y - 2 * wall_thickness],
                      max(corner_radius - wall_thickness, 0));
}

// Fillet profile: how far out a fillet of radius r reaches, h above its base
function fillet_reach(r, h) = r - sqrt(r * r - (r - h) * (r - h));

// A fillet round the 2D child footprint where it meets the back of the panel,
// built in fillet_step layers (it prints in layers anyway)
module base_fillet(r) {
    if (r > 0)
    for (h = [0 : fillet_step : r - fillet_step / 2])
        translate([0, 0, panel_size.z + h - 0.01])
        linear_extrude(fillet_step + 0.01)
        offset(r = fillet_reach(r, h)) children();
}

// The same inside a 2D child outline (a cavity): a ring round its edge
module base_fillet_inside(r) {
    if (r > 0)
    for (h = [0 : fillet_step : r - fillet_step / 2])
        translate([0, 0, panel_size.z + h - 0.01])
        linear_extrude(fillet_step + 0.01)
        difference() {
            children();
            offset(delta = -fillet_reach(r, h)) children();
        }
}

// Posts for the main PCB, filleted at the base. Posts close to the wall get
// a web tying them in (pcb_post_web_gap).
module pcb_posts() {
    difference() {
        union() {
            translate([0, 0, panel_size.z - 0.01])
                linear_extrude(pcb_front_z - panel_size.z + 0.01)
                pcb_post_footprints();
            base_fillet(fillet_radius) pcb_post_footprints();
        }
        for (p = pcb_posts) translate([p.x, p.y, panel_size.z + 2]) cylinder(d = pcb_post_hole, h = 50);
    }
}

// The posts and their webs, seen from the front
module pcb_post_footprints() {
    in_min = [wall_thickness, wall_thickness];
    in_max = [panel_size.x - wall_thickness, panel_size.y - wall_thickness];
    for (p = pcb_posts) {
        translate(p) circle(d = pcb_post_diameter);
        w = pcb_post_web_width / 2;
        r = pcb_post_diameter / 2;
        if (p.x - r - in_min.x < pcb_post_web_gap) translate([in_min.x - 0.01, p.y - w]) square([p.x - in_min.x, 2 * w]);
        if (in_max.x - p.x - r < pcb_post_web_gap) translate([p.x, p.y - w]) square([in_max.x - p.x + 0.01, 2 * w]);
        if (p.y - r - in_min.y < pcb_post_web_gap) translate([p.x - w, in_min.y - 0.01]) square([2 * w, p.y - in_min.y]);
        if (in_max.y - p.y - r < pcb_post_web_gap) translate([p.x - w, p.y]) square([2 * w, in_max.y - p.y + 0.01]);
    }
}

// Ribs across the panel from wall to wall, stiffening it against button and
// knob presses. Cut back wherever a part (or the USB plug) needs room.
module ribs() {
    difference() {
        union() {
            rib_blanks();
            base_fillet(fillet_radius)
            for (x = rib_x) translate([x - rib_thickness / 2, wall_thickness]) square([rib_thickness, panel_size.y - 2 * wall_thickness]);
        }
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
    if (i == 1) ec11_placement(panel_holes[0]) ec11_keepout(c);
    if (i == 2) ec11_placement(panel_holes[1]) ec11_keepout(c);
    if (i == 3) switch_placement(panel_holes[2]) mini_toggle_keepout(c, switch_nut_gap, mts102_body_size, mts102_body_height);
    if (i == 4) switch_placement(panel_holes[3]) mini_toggle_keepout(c, switch_nut_gap, mts103_body_size, mts103_body_height);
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
// The holes at the far end sit right beside the glass, so those standoffs get
// a flat face along the screen's end: a clean D shape, not a corner bitten out.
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
    // fillets at their base, trimmed the same way
    difference() {
        base_fillet(fillet_radius)
        for (i = esp32_standoff_holes) {
            h = esp32_mounting_holes[i];
            esp32_placement_2d() translate([h.x, h.y]) circle(d = standoff_diameter);
        }
        esp32_placement() {
            esp32_front_keepout(standoff_clearance);
            screen_band(standoff_clearance);
        }
    }
}

// esp32_placement() for 2D children: board x, y to panel x, y
module esp32_placement_2d() {
    translate([esp32_screen_position.x, esp32_screen_position.y])
    rotate(esp32_rotation)
    mirror([0, 1])
    translate([-esp32_screen_face_center.x, -esp32_screen_face_center.y])
    children();
}

// The strip of board the screen runs along, the full width of the board
// (board coordinates), grown by c along X
module screen_band(c) {
    box_between([esp32_screen_offset.x - c, -1, esp32_board_size.z],
                [esp32_screen_offset.x + esp32_screen_size.x + c, esp32_board_size.y + 1,
                 esp32_screen_offset.z + esp32_screen_size.z + c]);
}

// Pilot holes through the standoffs and partway into the panel, stopping
// short of the front face. Use M2 x 6 self-tapping screws.
module esp32_screw_holes() {
    esp32_placement()
    for (i = esp32_standoff_holes) {
        h = esp32_mounting_holes[i];
        translate([h.x, h.y, -1])
            cylinder(d = standoff_hole, h = esp32_panel_back_z() + 2);
    }
}

// A frame round the screen glass on the back of the panel, holding it snugly
// in place sideways. Trimmed clear of the parts on the board, which leaves it
// open at the USB end for the ribbon cable.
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
// Anything tied to the board (standoffs, screw holes, screen holder) goes through this.
module esp32_placement() {
    translate([esp32_screen_position.x, esp32_screen_position.y, panel_size.z + screen_clearance])
    rotate([0, 0, esp32_rotation])
    rotate([180, 0, 0])
    translate(-esp32_screen_face_center)
    children();
}

// Moves its children from encoder coordinates to panel coordinates: the
// encoder on the main PCB's front face, its shaft through the hole at
// hole = [x, y, ...] and out of the front.
module ec11_placement(hole) {
    translate([hole.x, hole.y, pcb_front_z])
    mirror([0, 0, 1])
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
