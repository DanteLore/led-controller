#!/bin/bash
# Fit checks for the front panel.
#
#   ./check.sh
#
# Renders face_plate.scad (which runs its asserts), then each check in
# checks.scad, and reports any solid overlap with its size and position.
# Exits non-zero if anything fails. Needs OpenSCAD on the PATH (or set OPENSCAD).

set -u
cd "$(dirname "$0")"
OPENSCAD=${OPENSCAD:-openscad}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
failed=0

# Use the fast Manifold backend where this OpenSCAD has it (2024+ builds);
# 2021.01 doesn't know the option and would refuse to run at all.
backend=()
"$OPENSCAD" --help 2>&1 | grep -q -- --backend && backend=(--backend=manifold)

# Must match part_names in face_plate.scad
parts=("esp32" "left encoder" "right encoder" "power switch" "mode switch" "mic")

# Volume and bounding box of an ASCII STL, or nothing if it's empty
measure() {
    python3 -I - "$1" <<'EOF'
import sys
tris, cur = [], []
for line in open(sys.argv[1]):
    w = line.split()
    if w and w[0] == "vertex":
        cur.append([float(v) for v in w[1:]])
        if len(cur) == 3:
            tris.append(cur)
            cur = []
vol = abs(sum((a[0] * (b[1] * c[2] - b[2] * c[1]) - a[1] * (b[0] * c[2] - b[2] * c[0])
               + a[2] * (b[0] * c[1] - b[1] * c[0])) / 6 for a, b, c in tris))
if vol > 0.1:          # below this, two parts only touch (faceting noise)
    pts = [p for t in tris for p in t]
    lo = [min(p[i] for p in pts) for i in range(3)]
    hi = [max(p[i] for p in pts) for i in range(3)]
    print("%.2f mm3 at x %.1f..%.1f, y %.1f..%.1f, z %.1f..%.1f"
          % (vol, lo[0], hi[0], lo[1], hi[1], lo[2], hi[2]))
EOF
}

# run LABEL CHECK [extra -D settings...]
run() {
    local label=$1 check=$2
    shift 2
    local out="$tmp/out.stl" log result
    rm -f "$out"
    log=$("$OPENSCAD" "${backend[@]}" -D show_assembly=false -D "check=\"$check\"" "$@" \
          -o "$out" checks.scad 2>&1)
    if grep -qE "ERROR|Assertion|WARNING" <<<"$log"; then
        echo "FAIL  $label: $(grep -m1 -E 'ERROR|Assertion|WARNING' <<<"$log")"
        failed=1
        return
    fi
    # An empty intersection writes no file (and exits non-zero): that's a pass.
    # No file for any other reason means OpenSCAD didn't run properly.
    if [ ! -s "$out" ] && ! grep -qiE "top level object is empty|no top level geometry" <<<"$log"; then
        echo "FAIL  $label: OpenSCAD didn't render: $(tail -n1 <<<"$log")"
        failed=1
        return
    fi
    result=""
    [ -s "$out" ] && result=$(measure "$out")
    if [ -z "$result" ]; then
        echo "ok    $label"
    else
        echo "FAIL  $label: $result"
        failed=1
    fi
}

# The panel itself: renders, and its asserts hold
log=$("$OPENSCAD" "${backend[@]}" -o "$tmp/panel.stl" face_plate.scad 2>&1)
if grep -qE "ERROR|Assertion|WARNING" <<<"$log"; then
    echo "FAIL  panel renders: $(grep -m1 -E 'ERROR|Assertion|WARNING' <<<"$log")"
    failed=1
elif [ ! -s "$tmp/panel.stl" ]; then
    echo "FAIL  panel renders: no output: $(tail -n1 <<<"$log")"
    failed=1
else
    echo "ok    panel renders"
fi

run "panel clear of the esp32"    esp32
run "panel clear of the encoders" encoders
run "panel clear of the switches" switches
run "panel clear of the mic"      mic
run "ribs clear of every part"    ribs

for ((i = 0; i < ${#parts[@]}; i++)); do
    for ((j = i + 1; j < ${#parts[@]}; j++)); do
        run "${parts[i]} clear of ${parts[j]}" parts -D a=$i -D b=$j
    done
done

# Main PCB: the board, then each part against everything it could hit
run "pcb board clear of the panel" pcb_board
run "usb breakout and wires clear" usb_plug
run "no metal or pads behind the antenna" antenna
"$OPENSCAD" -D show_assembly=false -D 'check="pcb_list"' -o "$tmp/list.echo" checks.scad 2>/dev/null
i=0
while IFS= read -r name; do
    run "pcb: $name clear" pcb_part -D a=$i
    i=$((i + 1))
done < <(sed -n 's/^ECHO: "PART:\(.*\)"$/\1/p' "$tmp/list.echo")
[ "$i" -gt 0 ] || { echo "FAIL  pcb: no parts listed"; failed=1; }

exit $failed
