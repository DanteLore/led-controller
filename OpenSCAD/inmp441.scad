// INMP441 I2S MEMS microphone breakout (round 14 mm board, pins labelled
// L/R, WS, SCK / SD, VDD, GND): a model for checking fit, not for printing.
//
// Load with:  include <inmp441.scad>
// This file must never draw anything at the top level.
//
// Only the 14 mm diameter comes from the seller's drawing. The header
// layout, the mic chip and the edge notches are estimated from photos.
//
// Mic coordinates: origin at the center of the PCB's front face (the
// smooth side, with the mic chip), front facing +Z, like the other parts:
// +Z points out through the panel. The headers point back (-Z).
// Colours honour $alpha.

use <lib/pin_header.scad>

inmp441_pcb_diameter = 14;
inmp441_pcb_thickness = 1.6;
inmp441_notch_diameter = 2;
inmp441_notch_angles = [240, 300];   // two half-round notches in the edge

// INMP441 chip on the front face, with its sound port through the PCB
inmp441_chip_size = [4.72, 3.76, 1];
inmp441_port_diameter = 1;

// Two rows of three 0.1" pins, rows along X
inmp441_header_pins = 3;
inmp441_header_rows_y = [-3.81, 3.81];


module inmp441() {
    // PCB
    color("#111", $alpha)
    translate([0, 0, -inmp441_pcb_thickness])
    difference() {
        cylinder(d = inmp441_pcb_diameter, h = inmp441_pcb_thickness);

        for (a = inmp441_notch_angles)
            rotate([0, 0, a])
            translate([inmp441_pcb_diameter / 2, 0, -1])
            cylinder(d = inmp441_notch_diameter, h = inmp441_pcb_thickness + 2);

        translate([0, 0, -1])
            cylinder(d = inmp441_port_diameter, h = inmp441_pcb_thickness + 2);
    }

    // Mic chip
    color("silver", $alpha)
    translate([-inmp441_chip_size.x / 2, -inmp441_chip_size.y / 2, 0])
    cube(inmp441_chip_size);

    // Headers: yellow plastic on the back, pins pointing back,
    // solder tails poking through to the front
    for (y = inmp441_header_rows_y)
        translate([-(inmp441_header_pins - 1) * 2.54 / 2, y, -inmp441_pcb_thickness])
        mirror([0, 0, 1])
        pin_header(inmp441_header_pins, body_color = "yellow");
}


// Keep-out volume (mic coordinates), grown by clearance c: the board, the
// chip and solder tails in front of it, and the headers behind it.
module inmp441_keepout(c) {
    translate([0, 0, -inmp441_pcb_thickness - 8.5 - c])
    cylinder(d = inmp441_pcb_diameter + 2 * c, h = inmp441_pcb_thickness + 8.5 + 1.5 + 2 * c);
}
