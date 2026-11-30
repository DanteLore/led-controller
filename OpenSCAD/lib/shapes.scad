// General-purpose shapes.
// Load with:  use <lib/shapes.scad>
//
// Every module here builds at the origin and takes all its sizes as
// parameters, so it works for any part. Position it with translate().


// Rounded rectangle, origin at the bottom-left corner like square(size).
// Shrinks the square, then grows it back with a round offset, which
// leaves the size unchanged and turns each corner into an arc.
// radius must be no more than half the shorter side.
module rounded_rectangle(size, radius) {
    offset(r = radius)
    offset(delta = -radius)
    square(size);
}


// Like cube(size), but the four edges running along X are rounded.
// The two end faces (at x = 0 and x = size.x) stay flat, e.g. a USB-C port.
// Draws the Y-Z cross-section in 2D, extrudes it, then rotates the
// extrusion so it runs along X.
module rounded_bar(size, radius) {
    rotate([90, 0, 90])               // 2D x -> Y, 2D y -> Z, extrusion -> X
    linear_extrude(size.x)
    rounded_rectangle([size.y, size.z], radius);
}


// Cuts any 2D child shape through a plate of the given thickness, with a
// 45° chamfer of depth `bevel` on the underside (z = 0).
// Use inside difference(). Only exact for convex shapes (hull() fills in
// any inside corners).
module beveled_cut(thickness, bevel) {
    // the straight-through hole (1 mm overshoot each side avoids thin skins)
    translate([0, 0, -1])
        linear_extrude(thickness + 2)
        children();

    // the chamfer: a funnel from the shape (at bevel depth) out to the
    // shape + 1 mm below the underside, keeping the slope at 45°
    hull() {
        translate([0, 0, bevel])
            linear_extrude(0.01)
            children();
        translate([0, 0, -1])
            linear_extrude(0.01)
            offset(delta = bevel + 1)
            children();
    }
}


// Round holes through a plate of the given thickness.
// holes = [[x, y, diameter], ...]. Use inside difference().
module drill_holes(holes, thickness) {
    for (h = holes)
        translate([h.x, h.y, -1])
        cylinder(d = h.z, h = thickness + 2);
}


// Box between two corners, grown by c on every side.
// Handy for keep-out volumes: box_between([x0, y0, z0], [x1, y1, z1], 0.5).
module box_between(lo, hi, c = 0) {
    translate(lo - [c, c, c])
    cube(hi - lo + [2 * c, 2 * c, 2 * c]);
}
