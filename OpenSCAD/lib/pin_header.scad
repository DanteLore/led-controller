// Standard 0.1" (2.54 mm) male pin header.
// Load with:  use <lib/pin_header.scad>
//
// Colours honour $alpha (set it on the call, e.g. pin_header(10, $alpha = 0.3)).

pin_pitch       = 2.54;
pin_size        = 0.64;  // square pin
pin_body_height = 2.5;   // black plastic spacer
pin_long_length = 6;     // above the plastic
pin_tail_length = 3;     // below the plastic (through the PCB)
pin_tip_taper   = 0.3;   // length of the pointed tip at each end


// Single-row header with `pins` pins.
// Origin is the centre of pin 1, on the bottom of the plastic; pins run along +X.
// The plastic sits on z = 0, the long pins point up (+Z) and the short
// solder tails point down (-Z), ready to go through a PCB.
// To mount one under a board (pins pointing down), mirror([0, 0, 1]) it.
// body_color is the plastic: black on most headers, yellow on some modules.
module pin_header(pins, body_color = "#222") {
    // plastic body: one chamfered block per pin, like the real thing
    color(body_color, $alpha)
    for (i = [0 : pins - 1])
        translate([i * pin_pitch, 0, 0])
        linear_extrude(pin_body_height)
        offset(delta = 0.3, chamfer = true)
        offset(delta = -0.3)
        square(pin_pitch, center = true);

    // pins
    color("gold", $alpha)
    for (i = [0 : pins - 1])
        translate([i * pin_pitch, 0, -pin_tail_length])
        pin_shaft(pin_tail_length + pin_body_height + pin_long_length);
}


// One square pin of the given length, standing on z = 0, tapered at both ends.
module pin_shaft(length) {
    // bottom tip, widening from half size
    linear_extrude(pin_tip_taper, scale = 2)
        square(pin_size / 2, center = true);
    // shaft
    translate([0, 0, pin_tip_taper])
        linear_extrude(length - 2 * pin_tip_taper)
        square(pin_size, center = true);
    // top tip, narrowing to half size
    translate([0, 0, length - pin_tip_taper])
        linear_extrude(pin_tip_taper, scale = 0.5)
        square(pin_size, center = true);
}
