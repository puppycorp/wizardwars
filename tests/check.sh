#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
unset WAYLAND_DISPLAY DISPLAY
export SDL_VIDEODRIVER=offscreen SDL_AUDIODRIVER=dummy
target/flex --platform tests/survival.flex wizardwars.seta -o target/test-survival
target/flex --platform tests/peer.flex wizardwars.seta -o target/test-peer
target/flex --platform tests/replay.flex wizardwars.seta -o target/test-replay
target/flex --platform tests/combat-frames.flex wizardwars.seta -o target/test-combat-frames
target/test-survival
target/test-replay
python3 tests/lan.py
capture() {
    name="$1"
    shift
    target/wizardwars --seed 235 --capture "target/$name.png" "$@"
}
capture duel
capture incoming --ticks 106
capture blade --blade
capture survival --mode survival --ticks 425
capture royale --mode royale --ticks 1400
capture escape --mode escape --ticks 18
capture campaign --mode campaign --ticks 215
capture nexus --mode moba --ticks 300
capture sandbox --mode sandbox --build weaver
capture map --map
capture menu --menu
capture defeat --ticks 2200
target/test-combat-frames
python3 tests/frames.py
