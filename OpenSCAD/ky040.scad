// KY-040 rotary encoder module (EC11 encoder on a small PCB) with its
// 15 x 17 mm knob: a model for checking fit, not for printing.
//
// Load with:  include <ky040.scad>
// This file must never draw anything at the top level.
//
// Sizes come from the seller's drawing (board 25 x 19, 28 mm from the bottom
// of the board to the shaft tip, 12.5 mm of plain shaft, knob 15 x 17) and
// from photos against a ruler. Expect +/- 0.5 mm: check the thread and shaft
// with calipers before relying on them for a tight fit.
//
// Encoder coordinates: origin on the shaft axis, at the top face of the
// encoder body (the face that sits against the back of the panel when the
// nut is done up). The shaft points up (+Z), the PCB is below.
// Colours honour $alpha.

use <lib/pin_header.scad>
use <lib/shapes.scad>


// PCB, measured from the component side with the pins on the left (x = 0)
// and the mounting holes along the top edge
ky040_pcb_size = [26, 19.5, 1.6];
ky040_mounting_hole_diameter = 3;
ky040_mounting_holes = [           // [x, y, diameter], board coordinates
    [5.3,  ky040_pcb_size.y - 2.1, ky040_mounting_hole_diameter],
    [22.3, ky040_pcb_size.y - 2.1, ky040_mounting_hole_diameter],
];

// Where the shaft axis sits on the PCB (board coordinates)
ky040_shaft_position = [16.8, 7.9];

// EC11 encoder
ky040_body_size = [12.5, 12.5];    // square footprint
ky040_body_height = 7.4;           // PCB top to the metal top face
ky040_thread_diameter = 7;         // M7 x 0.75
ky040_thread_length = 6.5;
ky040_shaft_diameter = 6;
ky040_shaft_length = 12.5;         // plain shaft above the thread

// Five straight pins pointing back, away from the shaft
ky040_pins = 5;
ky040_pin_row = [2.5, 7.5 - 2 * 2.54];   // pin 1 position, board coordinates; row runs along +Y

// Knob: 15 dia x 17 tall, pushed on until the shaft tip is this far below its top
ky040_knob_diameter = 15;
ky040_knob_height = 17;
ky040_knob_top_above_shaft = 2;


// The whole module: PCB, encoder, pins and (optionally) the knob
module ky040(knob = true) {
    // PCB, positioned so the shaft axis is at the origin
    translate([-ky040_shaft_position.x, -ky040_shaft_position.y, -ky040_body_height]) {
        color("#111", $alpha)
        translate([0, 0, -ky040_pcb_size.z])
        difference() {
            cube(ky040_pcb_size);
            for (h = ky040_mounting_holes)
                translate([h.x, h.y, -1])
                cylinder(d = h.z, h = ky040_pcb_size.z + 2);
        }

        // Straight header: plastic under the board, pins pointing back
        translate([ky040_pin_row.x, ky040_pin_row.y, -ky040_pcb_size.z])
        mirror([0, 0, 1])
        rotate([0, 0, 90])
        pin_header(ky040_pins);
    }

    // Encoder body: green plastic base under a metal top
    color("teal", $alpha)
    translate([-ky040_body_size.x / 2, -ky040_body_size.y / 2, -ky040_body_height])
    cube([ky040_body_size.x, ky040_body_size.y, 1.5]);

    color("silver", $alpha)
    translate([-ky040_body_size.x / 2, -ky040_body_size.y / 2, -ky040_body_height + 1.5])
    cube([ky040_body_size.x, ky040_body_size.y, ky040_body_height - 1.5]);

    // Threaded bushing and shaft
    color("silver", $alpha) {
        cylinder(d = ky040_thread_diameter, h = ky040_thread_length);
        cylinder(d = ky040_shaft_diameter, h = ky040_thread_length + ky040_shaft_length);
    }

    if (knob)
        translate([0, 0, ky040_shaft_top() + ky040_knob_top_above_shaft - ky040_knob_height])
        ky040_knob();
}

// Height of the shaft tip above the body's top face
function ky040_shaft_top() = ky040_thread_length + ky040_shaft_length;


// The knob on its own, standing on z = 0
module ky040_knob() {
    color("#222", $alpha)
    cylinder(d = ky040_knob_diameter, h = ky040_knob_height - 1);

    // silver top ring
    color("silver", $alpha)
    translate([0, 0, ky040_knob_height - 1])
    cylinder(d = ky040_knob_diameter, h = 1);
}


// Keep-out volume (encoder coordinates), grown by clearance c: the body,
// the PCB and the pins behind it. Knob and shaft are in front of the panel.
module ky040_keepout(c) {
    back = ky040_body_height + ky040_pcb_size.z + 8.5;   // to the tips of the pins
    box_between([-ky040_shaft_position.x, -ky040_shaft_position.y, -back],
                [ky040_pcb_size.x - ky040_shaft_position.x,
                 ky040_pcb_size.y - ky040_shaft_position.y,
                 -ky040_body_height], c);
    box_between([-ky040_body_size.x / 2, -ky040_body_size.y / 2, -ky040_body_height],
                [ky040_body_size.x / 2, ky040_body_size.y / 2, 0], c);
}
