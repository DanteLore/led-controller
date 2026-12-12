// Fit checks for face_plate.scad. Run ./check.sh rather than opening this:
// it renders each check below in turn and reports any solid overlap.
//
// Each check is an intersection that should come out empty (or with zero
// volume, where two things just touch).

include <face_plate.scad>
include <main_pcb.scad>

check = "";      // which check to draw (set by check.sh)
a = 0;           // part indices into part_names, for check = "parts"
b = 1;

// The printed panel against each part's model: nothing printed may be inside a part
if (check == "esp32")    intersection() { face_plate(); esp32_placement() esp32(); }
if (check == "encoders") intersection() {
    face_plate();
    union() {
        encoder_placement(panel_holes[0], left_encoder_rotation) ky040(knob = false);
        encoder_placement(panel_holes[1], right_encoder_rotation) ky040(knob = false);
    }
}
if (check == "switches") intersection() {
    face_plate();
    union() {
        switch_placement(panel_holes[2]) mts102();
        switch_placement(panel_holes[3]) mts103();
    }
}
if (check == "mic")      intersection() { face_plate(); mic_placement(panel_holes[4]) inmp441(); }

// Two parts' keep-out volumes against each other
if (check == "parts")    intersection() { part_keepout(a, 0); part_keepout(b, 0); }

// Every rib sits in a gap, rib_clearance from all parts (the USB plug gap is cut on purpose)
if (check == "ribs")     intersection() { rib_blanks(); part_keepouts(rib_clearance, usb_plug = false); }

// Main PCB. Each part (body and pins) against everything it could hit:
// the other parts' bodies and pins, and on the front face the panel, its
// parts and the posts; on the back, the screw heads. The ESP32's and mic's
// header pins must land in their sockets' holes, so they count too.
if (check == "pcb_list") for (q = pcb_parts) echo(str("PART:", q[0]));
if (check == "pcb_part") {
  intersection() {
    union() { part(a); part_pins_placed(a); part_clearance(a); }
    union() {
        for (i = [0 : len(pcb_parts) - 1]) if (i != a) {
            if (part_face(i) == part_face(a)) { part(i); part_clearance(i); }
            part_pins_placed(i);
        }
        if (part_face(a) == "front") pcb_front_obstacles();
        else pcb_screw_heads();
    }
  }
  // a back-face part's pins, where they come out of the front face, against
  // the panel and everything on it
  if (part_face(a) == "back") intersection() {
    part_pins_placed(a, tails_only = true);
    pcb_front_obstacles();
  }
  // and its pads against the other parts' pads
  intersection() {
    part_pads(a);
    for (i = [0 : len(pcb_parts) - 1]) if (i != a) part_pads(i);
  }
}
// The USB breakout and its wires against the panel, the board and the parts
// (the wires end in J7's pads, so J7 is left out)
if (check == "usb_plug") intersection() {
    union() { esp32_placement() esp32_usb_breakout(); usb_wires(); }
    union() {
        face_plate();
        pcb_posts_printed();
        translate([0, 0, 0.01]) pcb_board();   // the wires end on its face
        for (i = [0 : len(pcb_parts) - 1]) if (pcb_parts[i][1] != "wirepads4") { part(i); part_pins_placed(i); }
    }
}
// No metal part behind the ESP32's antenna
if (check == "antenna") intersection() {
    pcb_antenna_zone();
    for (i = [0 : len(pcb_parts) - 1])
        if (is_metal(part_type(i)))
            { part(i); part_clearance(i); }
}
// The board itself against the panel and its parts
if (check == "pcb_board") intersection() { pcb_board(); pcb_front_obstacles(); }

module pcb_front_obstacles() {
    face_plate();
    pcb_posts_printed();
    esp32_placement() esp32();
    switch_placement(panel_holes[2]) mts102();
    switch_placement(panel_holes[3]) mts103();
    mic_placement(panel_holes[4]) inmp441();
    esp32_placement() esp32_usb_breakout();
    usb_wires();
}
