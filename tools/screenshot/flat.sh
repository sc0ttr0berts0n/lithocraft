#!/usr/bin/env bash
# A Station's panels laid flat (not in the room), under their prototype's
# picture: the side-by-side every panel ticket hands back (#218).
#
#   GODOT_BIN=<Godot 4.7 console binary> tools/screenshot/flat.sh \
#       --look <Station> --time <seconds> [options]
#
#   --look <Station>     the Station by the name on its screen (Reactor, ...),
#                        seated at it, so a pair's panels are open
#   --time, --scenario, --do, --key
#                        stage the dive as tools/screenshot/shot.sh does
#                        (--key "<seconds> <action> [index]" presses a key or
#                        a strip's or tab's command, so a close-up can show)
#   --prototype <png>    the prototype's picture to set over the game's
#                        (default tools/screenshot/prototypes/<look>.png if
#                        there is one; "none" for the game's alone)
#   --out <file.png>     where the PNG goes (default tools/screenshot/out/
#                        flat-<look>.png, which Godot and git both ignore)
#
# The panels are drawn at their own sharp scale (StationPanel.RENDER_SCALE)
# and the prototype's picture is scaled to their width. Prints the PNG's path
# and exits 0; on any failure prints why, leaves no PNG at that path and
# exits 1. The window opens as the screenshot tool's does (SHOT_MONITOR).

set -u

usage() { sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'; }
fail() { echo "flat.sh: $*" >&2; exit 1; }
slug() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9.' '-' | sed 's/^-//; s/-$//'; }
native() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s' "$1"; fi; }

root="$(cd "$(dirname "$0")/../.." && pwd)"
look=""
out=""
prototype=""
pass=()
while [ $# -gt 0 ]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --out|--prototype|--look|--time|--scenario|--do|--key)
      [ $# -ge 2 ] || fail "$1 needs a value (see --help)"
      case "$1" in
        --out) out="$2" ;;
        --prototype) prototype="$2" ;;
        --look) look="$2"; pass+=("$1" "$2") ;;
        *) pass+=("$1" "$2") ;;
      esac
      shift 2 ;;
    *) fail "unknown argument '$1' (see --help)" ;;
  esac
done

[ -n "${GODOT_BIN:-}" ] || fail "set GODOT_BIN to the Godot 4 binary (the console build on Windows)"
[ -n "$look" ] || fail "--look is needed: the Station whose panels to lay flat"
if [ -z "$prototype" ] && [ -f "$root/tools/screenshot/prototypes/$(slug "$look").png" ]; then
  prototype="$root/tools/screenshot/prototypes/$(slug "$look").png"
fi
if [ -n "$prototype" ] && [ "$prototype" != "none" ]; then
  [ -f "$prototype" ] || fail "no prototype picture at $prototype"
  case "$prototype" in /*|[A-Za-z]:*) ;; *) prototype="$PWD/$prototype" ;; esac
  pass+=(--prototype "$(native "$prototype")")
fi
[ -n "$out" ] || out="$root/tools/screenshot/out/flat-$(slug "$look").png"
case "$out" in /*|[A-Za-z]:*) ;; *) out="$PWD/$out" ;; esac
mkdir -p "$(dirname "$out")" || fail "cannot make the folder for $out"
rm -f "$out" || fail "cannot replace $out"
part="${out%.png}.$$.part.png"
log="$(mktemp)"
trap 'rm -f "$part" "$log"' EXIT

# One import pass, one at a time in a checkout (as shot.sh).
mkdir -p "$root/.godot"
lock="$root/.godot/shot-import.lock"
waited=0
until mkdir "$lock" 2>/dev/null; do
  [ "$waited" -lt 120 ] || { rmdir "$lock" 2>/dev/null; waited=0; }
  sleep 1
  waited=$((waited + 1))
done
"$GODOT_BIN" --headless --path "$(native "$root")" --import >/dev/null 2>&1
rmdir "$lock" 2>/dev/null

IFS=, read -r monitor_x monitor_y monitor_w monitor_h <<<"${SHOT_MONITOR:-3840,275,2560,1440}"
position="$((monitor_x + (monitor_w - 1152) / 2)),$((monitor_y + (monitor_h - 648) / 2))"
timeout "${SHOT_TIMEOUT:-300}" "$GODOT_BIN" --path "$(native "$root")" \
    --audio-driver Dummy --fixed-fps 60 --resolution 1152x648 --position "$position" \
    -s tools/screenshot/flat.gd -- "${pass[@]}" --out "$(native "$part")" >"$log" 2>&1
status=$?

if [ "$status" -ne 0 ] || ! grep -q '^FLAT OK' "$log" || grep -q 'SCRIPT ERROR' "$log" || [ ! -s "$part" ]; then
  grep -v '^Godot Engine\|^$' "$log" >&2
  [ "$status" -ne 124 ] || echo "flat.sh: gave up after ${SHOT_TIMEOUT:-300} s" >&2
  fail "no flat picture (see --help)"
fi
mv -f "$part" "$out" || fail "cannot write $out"
grep '^FLAT OK' "$log" >&2
native "$out"
echo
