#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
unset WAYLAND_DISPLAY DISPLAY
export SDL_VIDEODRIVER=offscreen SDL_AUDIODRIVER=dummy
target/flex --platform tests/survival.flex wizardwars.seta -o target/test-survival
target/flex --platform tests/spatial-audio.flex wizardwars.seta -o target/test-spatial-audio
target/flex --platform tests/combat.flex wizardwars.seta -o target/test-combat
target/flex --platform tests/impacts.flex wizardwars.seta -o target/test-impacts
target/flex --platform tests/peer.flex wizardwars.seta -o target/test-peer
target/flex --platform tests/replay.flex wizardwars.seta -o target/test-replay
target/flex --platform tests/recording.flex wizardwars.seta -o target/test-recording
target/flex --platform tests/combat-frames.flex wizardwars.seta -o target/test-combat-frames
target/flex --platform tests/network.flex wizardwars.seta -o target/test-network
target/flex --platform tests/room-ui.flex wizardwars.seta -o target/test-room-ui
target/test-network
target/test-spatial-audio
target/test-combat
target/test-impacts
target/test-survival
target/test-replay
target/test-recording
python3 -u tests/lan.py
capture() {
    name="$1"
    shift
    target/wizardwars --seed 235 --capture "target/$name.png" "$@"
}
capture duel
capture incoming --ticks 106
capture blade --blade
capture survival --mode survival --ticks 425
# The spectator looks past the timber supports toward the lava ring.
capture royale --mode royale --ticks 1120
capture escape --mode escape --ticks 18
capture campaign --mode campaign --ticks 215
capture nexus --mode moba --ticks 300
capture boss-123 --mode boss --ticks 123
capture boss-183 --mode boss --ticks 183
capture boss-717 --mode boss --ticks 717
capture dungeon --mode dungeon --ticks 120
capture dungeon-map --mode dungeon --map
capture ctf-vault --mode ctf --arena vault --ticks 90
capture ctf-courtyard --mode ctf --ticks 90
capture ministry-duel --mode duel --arena ministry --ticks 120
capture ministry-ctf --mode ctf --arena ministry --ticks 90
capture ministry-map --mode duel --arena ministry --map
capture fps --mode dungeon --fps --ticks 120
capture fps-blade --mode dungeon --fps --blade --ticks 120
capture vr-sbs --mode dungeon --vr-sbs --ticks 120
capture sandbox --mode sandbox --build weaver
capture map --map
capture menu --menu
capture defeat --ticks 2200
target/wizardwars --mode duel --wand --seed 235 --record target/frame-replay.wwr --capture target/replay-src.png --ticks 150
target/wizardwars --replay target/frame-replay.wwr --ticks 150 --capture target/replay-play.png
target/wizardwars --replay target/frame-replay.wwr --ticks 150 --replay-cam god --capture target/replay-god.png
target/wizardwars --replay target/frame-replay.wwr --ticks 150 --replay-cam overhead --capture target/replay-overhead.png
target/test-combat-frames
python3 tests/frames.py
