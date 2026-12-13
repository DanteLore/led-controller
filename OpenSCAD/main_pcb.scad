// Main PCB behind the panel, with its parts: a mock-up for checking the
// layout, not the board itself (that will be KiCad). See pcb/DESIGN.md.
//
// Load with:  include <main_pcb.scad>   after face_plate.scad
// This file must never draw anything at the top level.
//
// Everything is in panel coordinates (x from the left, y from the top, both
// seen from the front, z back from the front face). The PCB's front face
// looks at the panel and carries the panel parts; everything else is on its
// back face, in the box behind. Back-face positions are given as seen from
// the front too.
//
// Every part is through-hole, so its pins come out of the other face:
// each part type has a body (on its own face) and pins (through the board
// and out of the far face, with a solder fillet). checks.scad tests pins
// against the parts on the far face.

use <lib/shapes.scad>
use <lib/pin_header.scad>

// *********************************************************************************
// Board
// *********************************************************************************

// pcb_front_z (the depth of its front face), pcb_socket_height and the posts
// it screws to (pcb_posts) are in face_plate.scad: the posts are printed with
// the panel
pcb_thickness = 1.6;
pcb_back_z = pcb_front_z + pcb_thickness;

// Inside the panel's wall, stopping short of the toggle switches so their
// wires (and the cables to the box) have a way past
pcb_min = [2.5, 2.5];
pcb_max = [144, 47.5];
pcb_corner_radius = 1.5;

pcb_mounting_hole = 2.9;   // a little oversize: the PCB lines up on the ESP32's pins first
pcb_screw_head = [4.5, 1.8];

// USB for flashing: a plug breakout in the ESP32's port (esp32.scad), four
// short wires to solder pads on the front face, and a JST-XH on the back
// for the lead to the panel-mount socket on the box.
// The breakout's far end and its four pads, in panel coordinates
function usb_breakout_pad(i) = [108 - esp32_usb_breakout_end_x(),
                                esp32_usb_axis()[0] + 10 + (i - 1.5) * esp32_usb_breakout_pad_pitch,
                                7.3 - esp32_usb_axis()[1]];
usb_pads_pos = [118.5, 34];        // 2x2 wire pads, first pad
function usb_pad(i) = usb_pads_pos + [(i % 2) * 2.54, floor(i / 2) * 2.54];
usb_wire_diameter = 1.1;           // 28 AWG with insulation

// How far leads stick out past the far face
lead_trimmed = 1.5;        // cut after soldering
header_tail = 3;           // 0.1" header and socket tails, left as they are

// *********************************************************************************
// Parts: [reference, type, [x, y], rotation, face, label [x, y]]
// *********************************************************************************

// ESP32 header pins, from esp32.scad through esp32_placement():
// panel x = 108 - board x, panel y = board y + 10
function esp32_pin(row, i) =
    [108 - (esp32_header_x0 + i * 2.54), esp32_header_rows_y[row] + 10];

// INMP441 header pins through mic_placement() (mic_rotation = 0 flips y)
function mic_pin(row, i) =
    [panel_holes[4].x + (i - 1) * 2.54, panel_holes[4].y - inmp441_header_rows_y[row]];

c1_pos = [13.25, 18.5];   // clear of the antenna, between J1 and J2 (found by search)

// Pull-ups stand in a row between the ESP32 socket rows, 4 mm apart, under
// the LM2596 (between its pads)
function pullup(i) = [67 + i * 4, 26];

// The breakout headers' pins: each ESP32 pin, moved out of the socket rows
// by this much (B row up, T row down), past the LM2596 and the board edge
breakout_offset = 4.5;
function breakout_pin(row, i) = esp32_pin(row, i) + [0, row == 0 ? -breakout_offset : breakout_offset];

pcb_parts = [
    // Front face: the panel parts
    ["J3 ESP32 B1-B15",  "socket15", esp32_pin(0, 14), 0, "front", [73.5, 14.5]],
    ["J4 ESP32 T1-T15",  "socket15", esp32_pin(1, 14), 0, "front", [73.5, 37.1]],
    ["J5 mic",           "socket3",  mic_pin(0, 0),    0, "front", [5.6, 42.3]],
    ["J6 mic",           "socket3",  mic_pin(1, 0),    0, "front", [11.5, 31.4]],
    ["SW1 left knob",    "ec11",     panel_holes[0],   0, "front", [22, 34.6]],
    ["SW2 right knob",   "ec11",     panel_holes[1],   0, "front", [130, 34.6]],
    ["J7 USB plug wires","wirepads4",usb_pads_pos,     0, "front", [119.8, 39.8]],

    // Back face: power
    ["J1 24V in",        "term2",    [12, 8],          0, "back", [19.6, 8]],
    ["Q1 IRF4905",       "to220",    [30, 6],          0, "back", [30, 10.9]],
    ["R10 gate-source",  "res",      [42, 4.4],        0, "back", [51, 4.4]],
    ["R11 gate",         "res",      [42, 7.6],        0, "back", [51, 7.6]],
    ["D2 15V zener",     "diode",    [42, 11],         0, "back", [50.5, 11]],
    ["C1 1000uF 35V",    "cap_bulk", c1_pos,           0, "back", [13.25, 26.6]],
    ["J2 strip",         "term3",    [18, 42],         0, "back", [20.5, 36.2]],
    ["R1 330R data",     "res",      [35, 36],         0, "back", [35, 38.8]],
    ["U2 LM2596",        "lm2596",   [60, 13.5],          0, "back", [81.85, 37.3]],
    ["D1 1N5817",        "diode",    [106, 24],        90, "back", [110, 24]],
    ["C2 100uF",         "cap_small",[109.5, 34.5],        0, "back", [114.5, 34.5]],
    ["C3 100nF",         "cap_cer",  [106, 40],        0, "back", [110.5, 40]],
    ["J8 USB to socket", "term4",    [126, 40.5],        0, "back", [122.3, 40.5]],
    // Toggles: wires come round the PCB's right edge into these
    ["J9 power toggle",  "term2",    [139.5, 7.5],       90, "back", [133.5, 8.8]],
    ["J10 mode toggle",  "term3",    [139.5, 31.5],      90, "back", [133.2, 34]],

    // Back face: pull-ups to 3V3
    ["R2 left CLK",      "res",      pullup(0),        90, "back", pullup(0) + [0, 7.3]],
    ["R3 left DT",       "res",      pullup(1),        90, "back", pullup(1) + [0, 7.3]],
    ["R4 left SW",       "res",      pullup(2),        90, "back", pullup(2) + [0, 7.3]],
    ["R5 right CLK",     "res",      pullup(3),        90, "back", pullup(3) + [0, 7.3]],
    ["R6 right DT",      "res",      pullup(4),        90, "back", pullup(4) + [0, 7.3]],
    ["R7 right SW",      "res",      pullup(5),        90, "back", pullup(5) + [0, 7.3]],
    ["R8 mode A",        "res",      pullup(6),        90, "back", pullup(6) + [0, 7.3]],
    ["R9 mode B",        "res",      pullup(7),        90, "back", pullup(7) + [0, 7.3]],

    // For other projects, fitted only when wanted: every ESP32 pin on a
    // header beside its socket row (J11 the B row, J12 the T row), and I2C
    // on GPIO21/22 (shared with the right knob; R6/R7 are its pull-ups)
    ["J11 ESP32 B1-B15 out", "header15", breakout_pin(0, 14), 0, "back", [73.5, 4.2]],
    ["J12 ESP32 T1-T15 out", "header15", breakout_pin(1, 14), 0, "back", [51, 44.5]],
    ["J13 I2C",          "header4",  [98, 7],          0, "back", [110.5, 7]],
];

function part_type(i) = pcb_parts[i][1];
function part_face(i) = pcb_parts[i][4];

// *********************************************************************************
// Part types: body (standing on z = 0, growing +Z, on its own face) and
// pins: [x, y, width, depth, tail], tail = how far past the far face
// *********************************************************************************

// EC11: see ec11.scad

// LM2596 module: pads in the corners, IN+/IN- at one end, OUT+/OUT- at the
// other. Board, pad spacing and pot height measured (2026-12-12); the pads
// are assumed centred on the board. Stands on four single female sockets
// with male pins soldered into the module, which lifts it clear of the
// right encoder's pins and leaves room underneath.
buck_size = [43.7, 21.2, 1.6];
buck_pad_spacing = [40, 17];
buck_pot_height = 14;                   // above the module's board
buck_stand = pcb_socket_height + 2.5;   // socket + male header plastic
// Snapped from a bigger panel, so the board edges are less certain than the
// pin spacing: other parts keep this far clear of its outline
buck_edge_margin = 2;
function buck_pads() = [for (sx = [-1, 1], sy = [-1, 1])
                            [buck_size.x / 2 + sx * buck_pad_spacing.x / 2,
                             buck_size.y / 2 + sy * buck_pad_spacing.y / 2]];

function part_pins(type) =
    type == "socket15" ? [for (i = [0 : 14]) [i * 2.54, 0, 0.64, 0.64, header_tail]] :
    type == "socket3"  ? [for (i = [0 : 2])  [i * 2.54, 0, 0.64, 0.64, header_tail]] :
    type == "ec11"     ? concat(
                             [for (y = [-2.5, 0, 2.5]) [-7.5, y, 0.8, 0.8, ec11_pin_tail]],
                             [for (y = [-2.5, 2.5])    [7, y, 0.8, 0.8, ec11_pin_tail]],
                             [for (y = [-5.6, 5.6])    [0, y, 2.2, 0.8, 2]]) :
    type == "term2"    ? terminal_pins(2) :
    type == "term3"    ? terminal_pins(3) :
    type == "term4"    ? terminal_pins(4) :
    type == "to220"    ? [for (x = [-2.54, 0, 2.54]) [x, 0, 0.8, 0.5, lead_trimmed]] :
    type == "res"      ? [for (x = [-5.08, 5.08]) [x, 0, 0.6, 0.6, lead_trimmed]] :
    type == "diode"    ? [for (x = [-5.08, 5.08]) [x, 0, 0.8, 0.8, lead_trimmed]] :
    type == "cap_bulk" ? [for (x = [-2.5, 2.5]) [x, 0, 0.8, 0.8, lead_trimmed]] :
    type == "cap_small"? [for (x = [-1.25, 1.25]) [x, 0, 0.5, 0.5, lead_trimmed]] :
    type == "cap_cer"  ? [for (x = [-1.27, 1.27]) [x, 0, 0.5, 0.5, lead_trimmed]] :
    type == "header15" ? [for (i = [0 : 14]) [i * 2.54, 0, 0.64, 0.64, header_tail]] :
    type == "header4"  ? [for (i = [0 : 3])  [i * 2.54, 0, 0.64, 0.64, header_tail]] :
    type == "lm2596"   ? [for (p = buck_pads()) [p.x, p.y, 0.64, 0.64, header_tail]] :
    type == "wirepads4"? [for (i = [0 : 3]) [(i % 2) * 2.54, floor(i / 2) * 2.54, 0.6, 0.6, 0.5]] :
    [];

module part_body(type) {
    if (type == "socket15") socket_strip(15);
    if (type == "socket3")  socket_strip(3);
    if (type == "ec11")     ec11(knob_z = pcb_front_z + ec11_knob_gap);
    if (type == "term2")    terminal_block(2);
    if (type == "term3")    terminal_block(3);
    if (type == "term4")    terminal_block(4);
    if (type == "to220")    to220();
    if (type == "res")      axial(6.3, 2.4, 10.16, "#d8c39a");
    if (type == "diode")    axial(5.2, 2.7, 10.16, "#222");
    if (type == "cap_bulk") radial_cap(13.1, 21, "#203a8a");      // measured; 5 mm lead spacing is standard
    if (type == "cap_small")radial_cap(6.3, 11, "#222");
    if (type == "cap_cer")  ceramic_cap();
    if (type == "header15") header_strip(15);
    if (type == "header4")  header_strip(4);
    if (type == "lm2596")   lm2596();
}

// *********************************************************************************
// Placement
// *********************************************************************************

// Children modelled standing on z = 0, growing +Z, placed on the PCB's
// front face (growing toward the panel)
module on_front(p, a = 0) {
    translate([p.x, p.y, pcb_front_z]) mirror([0, 0, 1]) rotate([0, 0, a]) children();
}

// ... and on the back face (growing into the box)
module on_back(p, a = 0) {
    translate([p.x, p.y, pcb_back_z]) rotate([0, 0, a]) children();
}

module on_face(p, a, face) {
    if (face == "front") on_front(p, a) children();
    else on_back(p, a) children();
}

// Part i's body, in place
module part(i) {
    q = pcb_parts[i];
    on_face(q[2], q[3], q[4]) part_body(q[1]);
}

// Part i's pins: through the board and out of the far face, with solder.
// tails_only = just what sticks out of the far face (for the checks).
module part_pins_placed(i, tails_only = false) {
    q = pcb_parts[i];
    on_face(q[2], q[3], q[4])
    for (p = part_pins(q[1])) translate([p.x, p.y, 0]) {
        z0 = tails_only ? -pcb_thickness - 0.01 : 0.01;
        color("silver", $alpha)
        translate([-p[2] / 2, -p[3] / 2, -pcb_thickness - p[4]])
            cube([p[2], p[3], p[4] + pcb_thickness + z0]);
        // solder fillet on the far face
        color("#c8c8c8", $alpha)
        translate([0, 0, -pcb_thickness])
            mirror([0, 0, 1])
            cylinder(d1 = max(p[2], p[3]) + 1.2, d2 = max(p[2], p[3]), h = 0.8, $fn = 16);
    }
}

// Room a part needs beyond its body, for the checks: the LM2596's outline
// grown by its edge margin, from its board up to the top of the pot
module part_clearance(i) {
    q = pcb_parts[i];
    if (q[1] == "lm2596")
        on_face(q[2], q[3], q[4])
        box_between([-buck_edge_margin, -buck_edge_margin, buck_stand],
                    [buck_size.x + buck_edge_margin, buck_size.y + buck_edge_margin,
                     buck_stand + buck_size.z + buck_pot_height]);
}

// Behind the ESP32 module's antenna, through the PCB and into the box, with
// a margin: the KiCad board keeps copper out of it, and no metal part may
// sit in it (checks.scad)
antenna_margin = 3;
antenna_metal_types = ["cap_bulk", "cap_small", "to220", "lm2596", "ec11", "term2", "term3", "term4",
                       "header15", "header4"];
function is_metal(type) = len([for (m = antenna_metal_types) if (m == type) m]) > 0;
module pcb_antenna_zone() {
    inset = 1.27 + 0.3;
    esp32_placement()
    box_between([esp32_board_size.x - esp32_antenna_length - antenna_margin,
                 esp32_header_rows_y[0] + inset, -80],
                [esp32_board_size.x + antenna_margin, esp32_header_rows_y[1] - inset, 0]);
}

// Part i's copper pads (for the checks): pin size + clearance, through the board
pcb_pad_growth = 1.2;
module part_pads(i) {
    q = pcb_parts[i];
    on_face(q[2], q[3], q[4])
    for (p = part_pins(q[1]))
        translate([p.x, p.y, -pcb_thickness])
        linear_extrude(pcb_thickness)
        offset(r = pcb_pad_growth / 2) square([p[2], p[3]], center = true);
}

// *********************************************************************************
// The whole PCB
// *********************************************************************************

// explode moves the board and its parts back, to show the front face
module main_pcb(explode = 0) {
    translate([0, 0, explode]) {
        pcb_board();
        pcb_silkscreen();
        for (i = [0 : len(pcb_parts) - 1]) {
            part(i);
            part_pins_placed(i);
        }
    }
}

module pcb_board() {
    color("#1a6b3c", $alpha)
    translate([0, 0, pcb_front_z])
    difference() {
        translate(pcb_min)
            linear_extrude(pcb_thickness)
            rounded_rectangle(pcb_max - pcb_min, pcb_corner_radius);
        for (p = pcb_posts)
            translate([p.x, p.y, -1]) cylinder(d = pcb_mounting_hole, h = pcb_thickness + 2);
    }
    pcb_screw_heads();
}

// Reference labels on each face, like the silkscreen, readable from that side
silk_size = 1.8;
module pcb_silkscreen() {
    color("white", $alpha)
    for (q = pcb_parts) if (len(q) > 5) {
        ref = split_ref(q[0]);
        size = len(ref) > 2 && q[1] == "res" ? 1.5 : silk_size;
        if (q[4] == "front")
            translate([q[5].x, q[5].y, pcb_front_z - 0.02]) mirror([0, 1, 0]) mirror([0, 0, 1])
            linear_extrude(0.03) text(ref, size = size, halign = "center", valign = "center");
        else
            translate([q[5].x, q[5].y, pcb_back_z - 0.01]) rotate(180)
            linear_extrude(0.03) text(ref, size = size, halign = "center", valign = "center");
    }
}

// The reference: the part name up to its first space
function split_ref(name, i = 0) =
    i >= len(name) || name[i] == " " ? "" : str(name[i], split_ref(name, i + 1));

module pcb_screw_heads() {
    color("silver", $alpha)
    for (p = pcb_posts) on_back(p) cylinder(d = pcb_screw_head[0], h = pcb_screw_head[1]);
}

// *********************************************************************************
// Part models: standing on z = 0, growing +Z
// *********************************************************************************

// Female 0.1" socket strip, pin 1 at the origin, pins along +X
module socket_strip(n) {
    color("#222", $alpha)
    difference() {
        translate([-1.27, -1.27, 0]) cube([n * 2.54, 2.54, pcb_socket_height]);
        for (i = [0 : n - 1])
            translate([i * 2.54 - 0.5, -0.5, 1]) cube([1, 1, pcb_socket_height]);
    }
}


// 0.1" screw terminal blocks (the 2-, 3- and 4-way ones in stock): pin 1 at
// the origin, pins along +X, wires in from -Y, screws on top.
// Depth and height are estimated.
terminal_pitch = 2.54;
terminal_size = [6.5, 8.5];   // depth, height
function terminal_pins(n) = [for (i = [0 : n - 1]) [i * terminal_pitch, 0, 0.8, 0.8, lead_trimmed]];

module terminal_block(n) {
    color("#2c6fb8", $alpha)
    translate([-terminal_pitch / 2, -terminal_size[0] / 2, 0])
    cube([n * terminal_pitch, terminal_size[0], terminal_size[1]]);
    color("silver", $alpha)
    for (i = [0 : n - 1]) translate([i * terminal_pitch, 0.8, terminal_size[1]]) cylinder(d = 2, h = 0.3);
}

// TO-220 standing on its legs, tab towards -Y
module to220() {
    color("silver", $alpha) for (x = [-2.54, 0, 2.54]) translate([x - 0.4, -0.25, 0]) cube([0.8, 0.5, 3]);
    color("#222", $alpha) translate([-5, -2.25, 3]) cube([10, 4.5, 9]);
    color("silver", $alpha) difference() {
        translate([-5, -2.25, 3]) cube([10, 1.3, 15.5]);
        translate([0, 0, 15.5]) rotate([90, 0, 0]) cylinder(d = 3.6, h = 5, center = true);
    }
}

module radial_cap(d, h, c) {
    color(c, $alpha) cylinder(d = d, h = h);
    color("silver", $alpha) translate([0, 0, h]) cylinder(d = d - 1, h = 0.2);
}

// Axial part lying flat, centred along X, leads bent down at +/- pitch / 2
module axial(len, d, pitch, c) {
    z = d / 2 + 0.3;
    color(c, $alpha) translate([-len / 2, 0, z]) rotate([0, 90, 0]) cylinder(d = d, h = len);
    color("silver", $alpha) {
        translate([-pitch / 2, 0, z]) rotate([0, 90, 0]) cylinder(d = 0.6, h = pitch);
        for (x = [-pitch / 2, pitch / 2]) translate([x - 0.3, -0.3, 0]) cube([0.6, 0.6, z]);
    }
}

module ceramic_cap() {
    color("#e3b33a", $alpha) translate([-2, -1.25, 0]) cube([4, 2.5, 5]);
}

// Male 0.1" header (lib/pin_header.scad) without its tails: part_pins has those
module header_strip(n) {
    intersection() {
        pin_header(n);
        translate([-2, -2, 0]) cube([n * 2.54 + 2, 4, 10]);
    }
}

// The breakout's four wires, from its pads to J7 on the front face:
// straight on for 2 mm, then to the pad
module usb_wires() {
    color("#c33", $alpha)
    for (i = [0 : 3]) {
        a = usb_breakout_pad(i);
        b = a + [2, 0, 0];
        c = [usb_pad(i).x, usb_pad(i).y, pcb_front_z - usb_wire_diameter / 2 - 0.02];   // just short of the pad
        for (seg = [[a, b], [b, c]]) hull() for (p = seg) translate(p) sphere(d = usb_wire_diameter, $fn = 12);
    }
}

// LM2596 module on four single female sockets. Origin = module's bottom-left corner.
module lm2596() {
    s = buck_size;
    for (p = buck_pads()) translate([p.x, p.y, 0]) {
        color("#222", $alpha) translate([-1.27, -1.27, 0]) cube([2.54, 2.54, pcb_socket_height]);
        color("#333", $alpha) translate([-1.27, -1.27, pcb_socket_height]) cube([2.54, 2.54, 2.5]);
        color("gold", $alpha) translate([-0.32, -0.32, 1]) cube([0.64, 0.64, buck_stand + s.z]);
    }
    translate([0, 0, buck_stand]) {
        color("#1d4fa8", $alpha) difference() {
            cube(s);
            for (h = [[7, 3], [s.x - 7, s.y - 3]]) translate([h.x, h.y, -1]) cylinder(d = 3, h = 4);
        }
        translate([0, 0, s.z]) {
            color("#222", $alpha) translate([19, 7, 0]) cube([12, 12, 7]);                 // inductor
            color("#333", $alpha) translate([6, 8, 0]) cube([10, 9, 4.5]);                 // LM2596
            color("silver", $alpha) translate([8, 4.5, 0]) cylinder(d = 6.3, h = 7.7);     // input cap
            color("silver", $alpha) translate([35, 16, 0]) cylinder(d = 6.3, h = 7.7);     // output cap
            color("#2457c5", $alpha) translate([33, 3, 0]) cube([9.5, 4.5, buck_pot_height - 0.8]);  // trim pot
            color("gold", $alpha) translate([37.5, 3.5, buck_pot_height - 0.8]) cylinder(d = 2, h = 0.8);
        }
    }
}
