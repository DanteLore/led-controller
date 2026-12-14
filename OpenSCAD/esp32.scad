// ESP32 dev board with built-in screen: a model for checking fit, not for printing.
//
// Load with:  include <esp32.scad>
// (include, not use, so the main file can see the esp32_* dimensions too.
// This file must never draw anything at the top level.)
//
// Board coordinates: origin at the bottom-left corner of the PCB,
// components on top (+Z), USB port at the x = 0 end.
// Colours honour $alpha, e.g. esp32($alpha = 0.3) for a see-through board.

use <lib/shapes.scad>
use <lib/pin_header.scad>


// Board
esp32_board_size = [63.7, 31.6, 1.2];   // measured (2026-12-12)

// The ESP32 module and the rest of the parts on the underside (the header
// side): 3.05 mm deep (4.25 measured from the screen-side face). Where they
// sit isn't measured yet, so this is the worst case: a slab over the whole
// underside between the header rows.
esp32_underside_depth = 3.05;
// The module's antenna: the last 7 mm at the far end from the USB port.
// Copper and metal parts behind it detune the Wi-Fi.
esp32_antenna_length = 7;

// Mounting holes: [x, y, diameter], measured (2026-12-12). The USB-end pair
// are plated, 2 mm; the rest 1.94 mm. All centres 2 mm in from the long edges.
// The USB-end pair's x splits two readings: 2.06 from the edge, 2.22 working
// back from pin 1 (16.72 - 14.5).
esp32_mounting_holes = [
    [2.1,                          2,                         2],
    [2.1,                          esp32_board_size.y - 2,    2],
    [6.57,                         2,                         1.94],
    [6.57,                         esp32_board_size.y - 2,    1.94],
    [esp32_board_size.x - 3.75,    2,                         1.94],
    [esp32_board_size.x - 3.75,    esp32_board_size.y - 2,    1.94],
];

// Screen (the glass, not the viewable area)
esp32_screen_size = [50, 26, 1];
esp32_screen_offset = [8, 2, 4];   // bottom-left corner of the glass, from the board origin

// Viewable area: how far in from each edge of the glass the picture starts.
// [USB end (x = 0 side), far end, y = 0 side, y = max side]. Measured.
esp32_screen_viewable_inset = [6, 2, 2, 2];
esp32_screen_viewable_min = [esp32_screen_offset.x + esp32_screen_viewable_inset[0],
                             esp32_screen_offset.y + esp32_screen_viewable_inset[2]];
esp32_screen_viewable_max = [esp32_screen_offset.x + esp32_screen_size.x - esp32_screen_viewable_inset[1],
                             esp32_screen_offset.y + esp32_screen_size.y - esp32_screen_viewable_inset[3]];

// The screen's ribbon cable wraps round the glass edge at the USB end, down
// to the PCB. Printed parts keep this much room clear beyond that edge.
esp32_screen_ribbon_room = 3;

// Center of the screen's front face: the point used to line the board up
// with the window on the panel
esp32_screen_face_center = esp32_screen_offset
    + [esp32_screen_size.x / 2, esp32_screen_size.y / 2, esp32_screen_size.z];

// USB-C port. The outer size is what matters for fit.
esp32_usb_size = [8, 9, 3.5];
esp32_usb_corner_radius = 1.2;
esp32_usb_overhang = 2;            // how far it sticks out past the board edge
esp32_usb_wall = 0.3;              // just for looks
esp32_usb_offset = [
    -esp32_usb_overhang,
    (esp32_board_size.y - esp32_usb_size.y) / 2,
    esp32_board_size.z
];

// Pin headers along both long edges, under the board, 0.1" pitch.
// Measured (2026-12-12): pin 1 from the USB-end edge, and the rows 28.55 mm
// apart centre to centre (29.3 over the pins' outsides, 27.8 between their
// insides). The rows are assumed centred across the board.
esp32_header_pins = 15;
esp32_header_x0 = 16.72;           // center of pin 1
esp32_header_row_spacing = 28.55;
esp32_header_rows_y = [
    (esp32_board_size.y - esp32_header_row_spacing) / 2,
    (esp32_board_size.y + esp32_header_row_spacing) / 2,
];

// Buttons at the USB end
esp32_button_body_size = [3.5, 4.5, 2];
esp32_button_cap_size = [2, 3.5, 0.4];
esp32_button_cap_corner_radius = 0.5;
esp32_button_positions = [
    [0, 5,                                                       esp32_board_size.z],
    [0, esp32_board_size.y - 5 - esp32_button_body_size.y,       esp32_board_size.z],
];


module esp32() {
    // PCB
    color("lime", $alpha)
    difference() {
        cube(esp32_board_size);
        drill_holes(esp32_mounting_holes, esp32_board_size.z);
    }

    // Parts on the underside, worst case
    color("#444", $alpha) esp32_underside();

    // Screen
    color("black", $alpha)
    translate(esp32_screen_offset)
    cube(esp32_screen_size);

    // Viewable area, drawn on the glass so it can be lined up with the window
    color("royalblue", $alpha)
    translate([esp32_screen_viewable_min.x, esp32_screen_viewable_min.y,
               esp32_screen_offset.z + esp32_screen_size.z])
    cube([esp32_screen_viewable_max.x - esp32_screen_viewable_min.x,
          esp32_screen_viewable_max.y - esp32_screen_viewable_min.y, 0.01]);

    // USB port: a hollow shell, open at the front
    color("silver", $alpha)
    translate(esp32_usb_offset)
    difference() {
        rounded_bar(esp32_usb_size, esp32_usb_corner_radius);

        translate([-1, esp32_usb_wall, esp32_usb_wall])
        rounded_bar(esp32_usb_size - [0, 2 * esp32_usb_wall, 2 * esp32_usb_wall],
                    esp32_usb_corner_radius - esp32_usb_wall);
    }

    // Pin headers: plastic under the board, long pins pointing down,
    // solder tails poking up through the board
    for (y = esp32_header_rows_y)
        translate([esp32_header_x0, y, 0])
        mirror([0, 0, 1])
        pin_header(esp32_header_pins);

    // Buttons
    for (p = esp32_button_positions)
        translate(p)
        esp32_button();
}


// A tactile button: metal body with a rounded cap centered on top.
// Origin is the bottom-left corner of the body, like cube().
module esp32_button() {
    color("silver", $alpha)
    cube(esp32_button_body_size);

    color("white", $alpha)
    translate([
        (esp32_button_body_size.x - esp32_button_cap_size.x) / 2,
        (esp32_button_body_size.y - esp32_button_cap_size.y) / 2,
        esp32_button_body_size.z
    ])
    linear_extrude(esp32_button_cap_size.z)
    rounded_rectangle([esp32_button_cap_size.x, esp32_button_cap_size.y],
                      esp32_button_cap_corner_radius);
}


// *********************************************************************************
// Keep-out volumes (board coordinates), grown by clearance c on every side.
// Printed parts are cut back by these so they never touch the board.
// *********************************************************************************

esp32_header_tail = 2;     // solder tails stick out this far on the component side
esp32_header_back = 8.5;   // plastic + long pins on the back side

// Everything on the component (screen) side of the PCB. The screen module
// is treated as solid from the PCB up to the glass. screen = false leaves
// the screen out, for the screen holder, which hugs the glass more closely.
module esp32_front_keepout(c, screen = true) {
    top = esp32_board_size.z;

    if (screen)
        box_between([esp32_screen_offset.x, esp32_screen_offset.y, top],
                    esp32_screen_offset + esp32_screen_size, c);

    // Ribbon cable round the glass edge at the USB end (also with screen = false,
    // so the screen holder leaves that side open). Runs past the glass face so
    // nothing printed is left in its way.
    box_between([esp32_screen_offset.x - esp32_screen_ribbon_room, esp32_screen_offset.y, top],
                [esp32_screen_offset.x,
                 esp32_screen_offset.y + esp32_screen_size.y,
                 esp32_screen_offset.z + esp32_screen_size.z + 1], c);

    box_between(esp32_usb_offset, esp32_usb_offset + esp32_usb_size, c);

    for (p = esp32_button_positions)
        box_between(p, p + esp32_button_body_size + [0, 0, esp32_button_cap_size.z], c);

    for (y = esp32_header_rows_y)
        box_between([esp32_header_x0 - 0.5, y - 0.5, top],
                    [esp32_header_x0 + (esp32_header_pins - 1) * 2.54 + 0.5, y + 0.5,
                     top + esp32_header_tail], c);
}

// The whole board: component side, PCB and the headers on the back
module esp32_keepout(c) {
    esp32_front_keepout(c);
    box_between([0, 0, 0], esp32_board_size, c);
    esp32_underside(c);
    for (y = esp32_header_rows_y)
        box_between([esp32_header_x0 - 1.27, y - 1.27, -esp32_header_back],
                    [esp32_header_x0 + (esp32_header_pins - 1) * 2.54 + 1.27, y + 1.27, 0], c);
}

// Room for a right-angle USB-C plug and its cable bend, off the end of the port
esp32_usb_plug_room = [20, 14, 20];   // length out from the port, width, depth behind
module esp32_usb_plug_keepout(c) {
    center_y = esp32_usb_offset.y + esp32_usb_size.y / 2;
    box_between([esp32_usb_offset.x - esp32_usb_plug_room.x, center_y - esp32_usb_plug_room.y / 2,
                 -esp32_usb_plug_room.z],
                [esp32_usb_offset.x, center_y + esp32_usb_plug_room.y / 2,
                 esp32_usb_offset.z + esp32_usb_size.z + 2], c);
}

// A USB-C plug breakout board in the port (plug, plastic carrier, small PCB
// with V, D-, D+, G pads at its far end), wired to the main PCB for flashing
// through the box. Board coordinates. Measured (2026-12-14): it reaches 11.9 mm
// out past the ESP32 board's edge and is 8.25 mm across at its widest. The
// split between plug, carrier and PCB, and the heights, are still estimated.
esp32_usb_breakout_reach = 11.9;            // out past the board edge, plugged in
esp32_usb_breakout_width = 8.25;
esp32_usb_breakout_inside = 6.5;            // plug length inside the port
esp32_usb_breakout_shell = [9.2, esp32_usb_breakout_width, 2.6];  // length (inside + out), width, height
esp32_usb_breakout_carrier = [1.5, esp32_usb_breakout_width, 3.6];
esp32_usb_breakout_pcb = [esp32_usb_breakout_reach - esp32_usb_overhang       // the rest
                          - (esp32_usb_breakout_shell.x - esp32_usb_breakout_inside)
                          - esp32_usb_breakout_carrier.x,
                          esp32_usb_breakout_width, 1];
esp32_usb_breakout_pad_pitch = 2;

// The plug's axis, at the middle of the port: [y, z]
function esp32_usb_axis() = [esp32_usb_offset.y + esp32_usb_size.y / 2,
                             esp32_usb_offset.z + esp32_usb_size.z / 2];
// Board x of the breakout's far end, where the wires come off
function esp32_usb_breakout_end_x() = -esp32_usb_breakout_reach;

module esp32_usb_breakout() {
    a = esp32_usb_axis();
    shell_x1 = esp32_usb_offset.x + esp32_usb_breakout_inside;
    shell_x0 = shell_x1 - esp32_usb_breakout_shell.x;
    carrier_x0 = shell_x0 - esp32_usb_breakout_carrier.x;
    color("silver", $alpha) box_centered_yz(shell_x0, shell_x1, a, esp32_usb_breakout_shell);
    color("#222", $alpha) box_centered_yz(carrier_x0, shell_x0, a, esp32_usb_breakout_carrier);
    color("#0a6b4a", $alpha) box_centered_yz(esp32_usb_breakout_end_x(), carrier_x0, a, esp32_usb_breakout_pcb);
}

// Box from x0 to x1, centred on the plug's axis a = [y, z], size [_, y, z]
module box_centered_yz(x0, x1, a, size) {
    translate([x0, a[0] - size.y / 2, a[1] - size.z / 2]) cube([x1 - x0, size.y, size.z]);
}

// The underside parts' worst-case slab (board coordinates), grown by c
module esp32_underside(c = 0) {
    inset = 1.27 + 0.3;   // clear of the header plastic
    box_between([0, esp32_header_rows_y[0] + inset, -esp32_underside_depth],
                [esp32_board_size.x, esp32_header_rows_y[1] - inset, 0], c);
}
