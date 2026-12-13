// EC11 rotary encoder with push switch, soldered to the main PCB, with its
// knob: a model for checking fit, not for printing.
//
// Load with:  include <ec11.scad>   (after ky040.scad, for the knob)
// This file must never draw anything at the top level.
//
// Pins as KiCad's RotaryEncoder_Alps_EC11E-Switch_Vertical_H20mm (three at
// 2.5 mm on one side, two switch pins 5 mm apart on the other). Body and
// bushing measured (2026-12-12); the 30 mm shaft is the one to buy.
//
// Encoder coordinates: origin on the shaft axis at the PCB's face, the body
// standing on it and the shaft pointing up (+Z), towards the panel.
// Colours honour $alpha.

ec11_body = [12, 12.5, 6.35];
ec11_bushing = [7, 7];          // diameter, length
ec11_shaft = [6, 30];           // diameter, length from the PCB
ec11_knob_gap = 1;              // knob's back face in front of the panel
ec11_pin_tail = 3.4;            // pins are ~5 mm below the body

// knob_z: where the knob's back face is, in encoder coordinates
module ec11(knob_z = undef) {
    color("#2a8", $alpha) translate([-ec11_body.x / 2, -ec11_body.y / 2, 0]) cube([ec11_body.x, ec11_body.y, 1.5]);
    color("silver", $alpha) {
        translate([-ec11_body.x / 2, -ec11_body.y / 2, 1.5]) cube([ec11_body.x, ec11_body.y, ec11_body.z - 1.5]);
        translate([0, 0, ec11_body.z]) cylinder(d = ec11_bushing[0], h = ec11_bushing[1]);
        cylinder(d = ec11_shaft[0], h = ec11_shaft[1]);
    }
    if (knob_z != undef) translate([0, 0, knob_z]) ky040_knob();
}

// Keep-out volume (encoder coordinates), grown by c: the body and bushing.
// The shaft passes through the panel's hole.
module ec11_keepout(c) {
    translate([-ec11_body.x / 2 - c, -ec11_body.y / 2 - c, -c])
        cube([ec11_body.x + 2 * c, ec11_body.y + 2 * c, ec11_body.z + 2 * c]);
    translate([0, 0, ec11_body.z - c]) cylinder(d = ec11_bushing[0] + 2 * c, h = ec11_bushing[1] + 2 * c);
}
