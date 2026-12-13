#!/bin/bash
# Renders the PCB mock-up (OpenSCAD/pcb_mockup.scad) to pcb/renders/*.png.
# Needs OpenSCAD on the PATH (or set OPENSCAD).

set -eu
cd "$(dirname "$0")/.."
OPENSCAD=${OPENSCAD:-openscad}
out=pcb/renders
mkdir -p "$out"

# render NAME CAMERA [extra -D settings...]
# CAMERA = eye x,y,z,centre x,y,z (the model is the right way up, front facing -Y)
render() {
    local name=$1 camera=$2
    shift 2
    local projection=--projection=perspective
    [[ " $* " == *" --projection="* ]] && projection=
    "$OPENSCAD" -o "$out/$name.png" --imgsize=1800,1100 --colorscheme=Tomorrow \
        --camera="$camera" $projection "$@" OpenSCAD/pcb_mockup.scad 2>&1 \
        | grep -E "ERROR|WARNING" || true
    echo "$out/$name.png"
}

render front         80,-280,60,80,10,-25    
render back          -50,280,80,75,15,-25    
render back-low      200,250,-150,75,15,-25  
# Cut through the left knob and through a column of ESP32 socket pins
render section-knob   -80,30,30,40,15,-25      -D section_x=28
render section-esp32  -40,30,30,86,15,-25      -D section_x=73.72
render section-usb    -5,30,30,115,15,-25      -D section_x=115
render usb-back      190,170,40,115,25,-25
render exploded      -150,-130,140,75,25,-25      -D explode=40
render pcb-front     75,-260,40,75,18,-25         -D show='"pcb"'
render pcb-flat-front 73,-250,-25,73,19,-25   -D show='"pcb"' --projection=ortho
render pcb-flat-back  73,300,-25,73,19,-25    -D show='"pcb"' --projection=ortho
render pcb-back      75,290,50,75,18,-25           -D show='"pcb"'

# The printed panel on its own
render part-back      -40,200,90,80,10,-25      -D show='"part"'
render part-front     40,-250,70,80,0,-25       -D show='"part"'
render part-corner    40,60,25,10,8,-10         -D show='"part"'
