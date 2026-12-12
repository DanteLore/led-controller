// Miniature toggle switches (MTS series, M6 bushing): models for checking
// fit, not for printing.
//
//   mts102()  power switch, SPST ON-OFF, 2 pins   (Gebildet listing)
//   mts103()  mode switch, SPDT ON-OFF-ON, 3 pins (Xiciki listing)
//
// Load with:  include <mini_toggle.scad>
// This file must never draw anything at the top level.
//
// Sizes come from the sellers' drawings; the power switch is measured (2026-12-12).
//
// Switch coordinates: origin on the bushing axis, at the top face of the
// body. The bushing and lever point up (+Z), the body and pins are below.
// The pins run along X, and the lever throws along X too.
// Colours honour $alpha.

mini_toggle_thread_diameter = 6;
mini_toggle_pin_size = [0.8, 1.9, 3.6];
mini_toggle_pin_pitch = 4.5;
mini_toggle_lever_base_diameter = 2.5;
mini_toggle_lever_tip_diameter = 3.5;

// Body footprints, heights (body top to the base the pins come out of)
// and bushing lengths (body top to the top of the bushing)
mts102_body_size = [13.23, 7.8];
mts102_body_height = 9.7;
mts102_thread_length = 10;
mts103_body_size = [13, 7.8];
mts103_body_height = 10.5;
mts103_thread_length = 9;


// Power switch: SPST, two pins (one end and the middle)
module mts102(lever_angle = 0) {
    mini_toggle(pins = [-1, 0], body_size = mts102_body_size, body_height = mts102_body_height,
                thread_length = mts102_thread_length, lever_length = 11, lever_angle = lever_angle);
}

// Mode switch: SPDT ON-OFF-ON, three pins
module mts103(lever_angle = 0) {
    mini_toggle(pins = [-1, 0, 1], body_size = mts103_body_size, body_height = mts103_body_height,
                thread_length = mts103_thread_length, lever_length = 10, lever_angle = lever_angle);
}


// Generic mini toggle. pins = pin positions in multiples of the pitch,
// lever_angle tilts the lever along X (about +/-20° at either end of its throw).
module mini_toggle(pins, body_size, body_height, thread_length, lever_length, lever_angle = 0) {
    // body
    color("dodgerblue", $alpha)
    translate([-body_size.x / 2, -body_size.y / 2, -body_height])
    cube([body_size.x, body_size.y, body_height]);

    // solder pins
    color("silver", $alpha)
    for (i = pins)
        translate([i * mini_toggle_pin_pitch - mini_toggle_pin_size.x / 2,
                   -mini_toggle_pin_size.y / 2,
                   -body_height - mini_toggle_pin_size.z])
        cube(mini_toggle_pin_size);

    // threaded bushing
    color("silver", $alpha)
    cylinder(d = mini_toggle_thread_diameter, h = thread_length);

    // lever, pivoting at the top of the bushing
    color("silver", $alpha)
    translate([0, 0, thread_length])
    rotate([0, lever_angle, 0])
    hull() {
        cylinder(d = mini_toggle_lever_base_diameter, h = 0.1);
        translate([0, 0, lever_length - mini_toggle_lever_tip_diameter / 2])
            sphere(d = mini_toggle_lever_tip_diameter);
    }
}


// Keep-out volume (switch coordinates), grown by clearance c: body and pins,
// plus the inner nut between the body and the panel (nut_gap deep).
mini_toggle_nut_across_corners = 11;   // M6 nut
module mini_toggle_keepout(c, nut_gap, body_size, body_height) {
    translate([0, 0, -body_height - mini_toggle_pin_size.z - c])
    linear_extrude(body_height + mini_toggle_pin_size.z + 2 * c)
    offset(delta = c)
    square(body_size, center = true);

    cylinder(d = mini_toggle_nut_across_corners + 2 * c, h = nut_gap);
}
