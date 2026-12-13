// The front panel with the main PCB behind it: a mock-up to look at.
// tools/render_pcb_mockup.sh renders the standard views; or open it and
// use the Customizer.
//
// Shown the right way up: the panel's front faces -Y, its top edge up.

include <face_plate.scad>
include <main_pcb.scad>

/* [Mock-up] */
// all, panel (and its parts), pcb (board and parts only), or part (the printed panel alone)
show = "all"; // [all, panel, pcb, part]
// Cut away everything above this panel y (0 = no cut), to see the stack side on
section_y = 0; // [0:1:50]
// Cut away everything left of this panel x (0 = no cut), to see the stack side on
section_x = 0; // [0:0.5:160]
// How much to keep beyond section_x
section_slice = 200; // [1:1:200]
// Move the PCB back, to see its front face
explode = 0; // [0:1:60]

show_assembly = false;
board_display = "solid";

rotate([-90, 0, 0])   // panel coordinates to the right way up
difference() {
    union() {
        if (show == "part") face_plate();
        if (show == "all" || show == "panel") mockup_panel();
        if (show == "all" || show == "pcb") main_pcb(explode);
    }
    // Cut faces take the cutter's colour
    if (section_y > 0) color("#f4d6b8") translate([-10, -10, -40]) cube([200, section_y + 10, 120]);
    if (section_x > 0) color("#f4d6b8") {
        translate([-10, -10, -40]) cube([section_x + 10, 70, 120]);
        translate([section_x + section_slice, -10, -40]) cube([200, 70, 120]);
    }
}

// The panel and everything mounted on it, with the KY-040s swapped for the
// PCB's EC11s, plus the posts the PCB screws to
module mockup_panel() {
    face_plate();
    esp32_placement() esp32();
    esp32_placement() esp32_usb_breakout();
    usb_wires();
    switch_placement(panel_holes[2]) mts102(switch_lever_angle);
    switch_placement(panel_holes[3]) mts103(switch_lever_angle);
    mic_placement(panel_holes[4]) inmp441();
}
