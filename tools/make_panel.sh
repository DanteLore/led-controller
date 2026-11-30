#!/bin/bash
# Front panel artwork: takes the panel's dimensions from the OpenSCAD model
# (OpenSCAD/panel_dims.scad -> panel/cad-dims.js), then renders
# panel/front-panel.html to panel/front-panel.pdf.
# Needs OpenSCAD and Chrome (for the panel's Futura fonts, so run it on the Mac).
# Both outputs are committed.
set -euo pipefail
cd "$(dirname "$0")/.."
OPENSCAD=${OPENSCAD:-openscad}
echo_file=$(mktemp -t panel).echo
trap 'rm -f "$echo_file"' EXIT

"$OPENSCAD" -D show_assembly=false -o "$echo_file" OpenSCAD/panel_dims.scad 2>/dev/null
line=$(grep -m1 '^ECHO: "const CAD' "$echo_file") || { echo "no dimensions from OpenSCAD" >&2; exit 1; }
{
    echo "// Made by tools/make_panel.sh from OpenSCAD/panel_dims.scad: don't edit."
    line=${line#ECHO: \"}
    echo "${line%\"}"
} > panel/cad-dims.js

"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless --no-pdf-header-footer \
    --print-to-pdf=panel/front-panel.pdf "file://$PWD/panel/front-panel.html" 2>/dev/null
echo "wrote panel/cad-dims.js and panel/front-panel.pdf"
