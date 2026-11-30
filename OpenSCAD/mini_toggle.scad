// Miniature toggle switches (MTS series, M6 bushing): models for checking
// fit, not for printing.
//
//   mts102()  power switch, SPST ON-OFF, 2 pins   (Gebildet listing)
//   mts103()  mode switch, SPDT ON-OFF-ON, 3 pins (Xiciki listing)
//
// Load with:  include <mini_toggle.scad>
// This file must never draw anything at the top level.
//
// Sizes come from the sellers' drawings: body 13 x 7.8 mm, M6 thread,
// 6 mm mounting hole, 20 mm from body top to lever tip (MTS-102),
// 9 + 10 mm (MTS-103), pins 0.8 x 1.9 x 3.6 mm at 4.5 mm pitch.
//
// Switch coordinates: origin on the bushing axis, at the top face of the
// body. The bushing and lever point up (+Z), the body and pins are below.
// The pins run along X, and the lever throws along X too.
// Colours honour $alpha.

mini_toggle_body_size = [13, 7.8];
mini_toggle_thread_diameter = 6;     // M6
mini_toggle_thread_length = 9;       // body top to the top of the bushing
mini_toggle_pin_size = [0.8, 1.9, 3.6];
mini_toggle_pin_pitch = 4.5;
mini_toggle_lever_base_diameter = 2.5;
mini_toggle_lever_tip_diameter = 3.5;

// Body heights (body top to the base the pins come out of)
mts102_body_height = 9.6;
mts103_body_height = 10.5;


// Power switch: SPST, two pins (one end and the middle)
module mts102(lever_angle = 0) {
    mini_toggle(pins = [-1, 0], body_height = mts102_body_height, lever_length = 11, lever_angle = lever_angle);
}

// Mode switch: SPDT ON-OFF-ON, three pins
module mts103(lever_angle = 0) {
    mini_toggle(pins = [-1, 0, 1], body_height = mts103_body_height, lever_length = 10, lever_angle = lever_angle);
}


// Generic mini toggle. pins = pin positions in multiples of the pitch,
// lever_angle tilts the lever along X (about +/-20° at either end of its throw).
module mini_toggle(pins, body_height, lever_length, lever_angle = 0) {
    // body
    color("dodgerblue", $alpha)
    translate([-mini_toggle_body_size.x / 2, -mini_toggle_body_size.y / 2, -body_height])
    cube([mini_toggle_body_size.x, mini_toggle_body_size.y, body_height]);

    // solder pins
    color("silver", $alpha)
    for (i = pins)
        translate([i * mini_toggle_pin_pitch - mini_toggle_pin_size.x / 2,
                   -mini_toggle_pin_size.y / 2,
                   -body_height - mini_toggle_pin_size.z])
        cube(mini_toggle_pin_size);

    // threaded bushing
    color("silver", $alpha)
    cylinder(d = mini_toggle_thread_diameter, h = mini_toggle_thread_length);

    // lever, pivoting at the top of the bushing
    color("silver", $alpha)
    translate([0, 0, mini_toggle_thread_length])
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
module mini_toggle_keepout(c, nut_gap, body_height) {
    translate([0, 0, -body_height - mini_toggle_pin_size.z - c])
    linear_extrude(body_height + mini_toggle_pin_size.z + 2 * c)
    offset(delta = c)
    square(mini_toggle_body_size, center = true);

    cylinder(d = mini_toggle_nut_across_corners + 2 * c, h = nut_gap);
}
