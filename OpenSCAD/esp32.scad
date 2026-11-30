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
esp32_board_size = [63.7, 31.5, 1];

// Mounting holes: [x, y, diameter]
esp32_mounting_hole_diameter = 2;
esp32_mounting_holes = [
    [2,                         2,                         esp32_mounting_hole_diameter],
    [2,                         esp32_board_size.y - 2,    esp32_mounting_hole_diameter],
    [7,                         2,                         esp32_mounting_hole_diameter],
    [7,                         esp32_board_size.y - 2,    esp32_mounting_hole_diameter],
    [esp32_board_size.x - 4,    2,                         esp32_mounting_hole_diameter],
    [esp32_board_size.x - 4,    esp32_board_size.y - 2,    esp32_mounting_hole_diameter],
];

// Screen (the glass, not the viewable area)
esp32_screen_size = [50, 26, 1];
esp32_screen_offset = [8, 2, 4];   // bottom-left corner of the glass, from the board origin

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

// Pin headers along both long edges, under the board
esp32_header_pins = 15;
esp32_header_x0 = 16.5;            // center of pin 1
esp32_header_rows_y = [
    1.27,                          // half a 0.1" pitch in from each edge
    esp32_board_size.y - 1.27,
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

    // Screen
    color("black", $alpha)
    translate(esp32_screen_offset)
    cube(esp32_screen_size);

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
