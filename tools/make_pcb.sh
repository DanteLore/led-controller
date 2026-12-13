#!/bin/bash
# Builds the KiCad board from the OpenSCAD layout, checks it and renders it:
#
#   pcb/led-controller.kicad_pcb    placed, netted, routed, ground poured
#   pcb/led-controller.dsn / .ses   the autorouter's input and output
#   pcb/drc.json                    KiCad's design-rule check
#   pcb/renders/kicad-*.png         KiCad 3D renders, both faces
#
# Needs OpenSCAD on the PATH and KiCad (KICAD_APP, default ~/Applications/KiCad).
# Routing needs Java and the Freerouting jar (FREEROUTING); without them the
# board is left unrouted, with just the ground pours.
set -euo pipefail
cd "$(dirname "$0")/.."
OPENSCAD=${OPENSCAD:-openscad}
KICAD_APP=${KICAD_APP:-$HOME/Applications/KiCad/KiCad.app}
KICAD_PY="$KICAD_APP/Contents/Frameworks/Python.framework/Versions/Current/bin/python3"
KICAD_CLI="$KICAD_APP/Contents/MacOS/kicad-cli"
JAVA=${JAVA:-/opt/homebrew/opt/openjdk/bin/java}
FREEROUTING=${FREEROUTING:-$HOME/Applications/freerouting/freerouting-2.6.0.jar}
export KICAD_SHARE="$KICAD_APP/Contents/SharedSupport"
export KICAD10_3DMODEL_DIR="$KICAD_SHARE/3dmodels"
board=pcb/led-controller.kicad_pcb
layout=$(mktemp -t pcb).echo
trap 'rm -f "$layout"' EXIT

"$OPENSCAD" -o "$layout" OpenSCAD/pcb_export.scad 2>/dev/null
grep -q '"kind": "board"' "$layout" || { echo "no layout from OpenSCAD" >&2; exit 1; }
"$KICAD_PY" pcb/build_pcb.py "$layout" "$board"

if [[ -x "$JAVA" && -f "$FREEROUTING" ]]; then
    rm -f pcb/led-controller.ses
    "$JAVA" -jar "$FREEROUTING" -de pcb/led-controller.dsn -do pcb/led-controller.ses \
        --router.autorouter.max_passes=100 --router.autorouter.fallback_strategies=continue-no-neck \
        --gui.enabled=false > pcb/freerouting.log 2>&1 \
        || { echo "Freerouting failed: see pcb/freerouting.log" >&2; exit 1; }
    "$KICAD_PY" pcb/route_pcb.py "$board" pcb/led-controller.ses
else
    echo "no Freerouting ($FREEROUTING): left unrouted" >&2
    "$KICAD_PY" pcb/route_pcb.py "$board"
fi

"$KICAD_CLI" pcb drc --format json --severity-all -o pcb/drc.json "$board" >/dev/null
python3 -I - pcb/drc.json <<'EOF'
import json, sys, collections
d = json.load(open(sys.argv[1]))
v = d.get("violations", [])
print("DRC: %d violations, %d unconnected" % (len(v), len(d.get("unconnected_items", []))))
for t, n in collections.Counter(x["type"] for x in v).most_common():
    print("  %4d  %s" % (n, t))
EOF

mkdir -p pcb/renders
render() {   # NAME, then kicad-cli render options
    local name=$1
    shift
    "$KICAD_CLI" pcb render --width 1800 --height 900 --background opaque "$@" \
        -o "pcb/renders/kicad-$name.png" "$board" >/dev/null 2>&1
}
render front      --side top    --quality basic --zoom 1.5
render back       --side bottom --quality basic --zoom 1.5
render front-iso  --side top    --quality high  --zoom 1.3 --rotate '-50,0,-25' --perspective
render back-iso   --side bottom --quality high  --zoom 1.3 --rotate '-50,0,25' --perspective
echo "rendered pcb/renders/kicad-{front,back,front-iso,back-iso}.png"
