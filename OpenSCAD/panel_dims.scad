// The panel's key dimensions, for the printed artwork (panel/front-panel.html).
// Run tools/make_panel.sh rather than opening this: it writes them to
// panel/cad-dims.js and renders the PDF.
//
// Everything is as seen from the front, in mm: x from the left edge,
// y from the top edge (the same as panel coordinates).

include <face_plate.scad>

// The window as it opens on the front face: the bevel widens it there
window_front_size = window_size + 2 * [window_bevel, window_bevel];
window_front_radius = window_corner_radius + window_bevel;

function hole_js(h) = str("{ x: ", h.x, ", y: ", h.y, ", d: ", h[2], " }");

echo(str("const CAD = {",
    " panel: { w: ", panel_size.x, ", h: ", panel_size.y, " },",
    " window: { x: ", window_center.x, ", y: ", window_center.y,
        ", w: ", window_front_size.x, ", h: ", window_front_size.y, ", r: ", window_front_radius, " },",
    " knobs: [", hole_js(panel_holes[0]), ", ", hole_js(panel_holes[1]), "],",
    " toggles: [", hole_js(panel_holes[2]), ", ", hole_js(panel_holes[3]), "],",
    " mic: ", hole_js(panel_holes[4]),
    " };"));
