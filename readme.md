# WizardWars

WizardWars is a third-person arena game built in Flexscript for browsers and x86-64 Linux. SetaScript drives the combatants and shaders. Pick a spell build, duel another wizard and turn a well-timed block into a shot at a new target. Destroy a watch house, freeze water into cover or tether loose objects to the scenery.

## Play in a browser

Choose a mode and set **Max players** to **1** for **Play solo**. A solo Duel pits you against a bot.

In Duel, Survival, Sandbox, Battle Royale and Capture the Flag, pick **Courtyard** for open ground, [**The Vault**](PLAY.md#the-vault) for a two-storey hall with breakable walls, balconies, stairs and a collapsible bridge, or [**The Ministry**](PLAY.md#the-ministry) for a sculpted 95×95×16m **9-wing** wizard palace (Octagonal Rotunda, Wizengamot Courtroom, Department of Mysteries, Offices, Auror Vaults, Arcane Library, Crystal Conservatory and Twin Sanctums) with 16 Floo fireplaces, 8 staircases and 16 load-bearing pillars. Add `?arena=vault` or `?arena=ministry` to the home page URL to preselect a map, or `?mode=ctf` for Capture the Flag. Room invites always use the host's map. Recordings retain the layout and destruction rules of the version that made them.

For a shared room, select **Create Server**, then **Copy Link**. Send the link to friends on your network. Opening it assigns a seat and loads the game immediately. The host can choose **Start solo** or **Start match** with the players already there. A full room starts as soon as everyone is ready. Friends can join before the match or between rematches. See the [browser controls](PLAY.md#browser-rooms).

### Run a private room service

On the computer hosting the game, install the build dependencies below and Bun (tested with 1.3.11). Start one service for the group.

```sh
./build.sh serve --lan
```

Open the printed URL on a device on the same network. The host needs one reachable TCP port, **42421** by default. Set `PORT` to choose another. On Linux, `--lan` uses the default IPv4 route. To select a network interface explicitly, run `./build.sh serve --lan enp7s0` with your own interface name. The service listens on that private IPv4 address and accepts only its local subnet. It leaves the firewall unchanged. Use the printed numeric address so the host and invitation checks match.

For two tabs on just this computer, run `./build.sh serve` and visit `http://127.0.0.1:42421/`. A loopback link only works on that computer. For a separate host, `./build.sh web` creates a self-contained `target/web/` directory. Copy that directory to a machine with Bun and run `bun server.mjs --lan` there. Players only need a WebGL 2 browser. Hardware acceleration is recommended.

Each shared room has a random invitation URL. Anyone with network access can create rooms and anyone with the link can claim an open seat. Use a trusted network. Links expire after a minute with nobody connected, after 30 minutes of inactivity in the lobby, or when the service stops. Every mode supports one player. The maximum is two in Duel, ten in Nexus and Capture the Flag, and eight in other modes. The service allows 64 rooms and eight simultaneous games by default.

The [room service](web/rooms.mjs) starts a separate WebAssembly instance per active match. The [web platform](web/client.flex) links the shared Flexscript simulation and SetaScript actors, input, character models, shaders and HUD. The host validates controls, advances time at 60 ticks per second and sends each seat its accepted turns over WebSocket. Browsers reproduce each turn and verify the checksum. Desktop TCP rooms and browser rooms have separate transports.

The [browser loader](web/assets.mjs) checks each download against the size and CRC32 recorded by the build. If a file is incomplete or damaged, it requests a fresh uncompressed copy once. Deploy the entire build together so the resource list, models and game code stay in sync.

## Play on Linux

Run [run.sh](run.sh) to build and start the game. It forwards game options to the executable.

```sh
./run.sh
```

**Enter** starts a duel against a bot. **H** hosts a multiplayer room and **J** joins one. Use the arrows to choose a mode, **M** to switch maps, **Tab** to change builds, and **V** for experimental modes. In a match, hold **Tab** for controls and the player roster.

See the [player guide](PLAY.md) for abilities, pickups, multiplayer instructions and objectives. The main modes are Duel, Survival, Sandbox, Battle Royale and Zombie Escape. Experimental modes include a three-encounter campaign, Nexus 5v5, [Boss Hunt](PLAY.md#boss-hunt), [Dungeon](PLAY.md#dungeon) and [Capture the Flag](PLAY.md#capture-the-flag).

Press **V**, **3**, then **Enter** or run `./run.sh --mode boss` to face the Hollow King. His two-handed slam tears up the courtyard and sends a shockwave through the pillars. Jump the wave, dodge falling stone and turn his fireballs back on him.

## Spatial audio

[Flexscript's spatial mixer](flexscript/docs/game.md#spatial-audio) supplies the stereo PCM for desktop SDL and browser Web Audio. Both use a 24 kHz, 32-voice pool. The [game mixer](game/mixer.flex) follows the observed wizard or replay camera. It checks the current collision boxes for cover, including the remaining material in breached walls and floors. Indoor maps have stronger reflections.

The simulation emits [sound events](game/sound-events.flex) at world positions. One-shots can overlap, jets refresh a moving loop per caster and nearby burning timber supplies a continuous fire bed. The mixer chooses variations independently of match RNG. Nearby hits and parries briefly lower background effects. UI and remaining procedural cues mix in dry. Dedicated servers open no sound assets. Replays regenerate audio from gameplay events, so the replay format and network protocol stay unchanged.

The build packs [mono WAVs](assets/sounds/) into `target/sounds.pack` and generates the matching cue names in `target/sounds.flex`. Rebuild both together after editing a sample. Files with the same base name, such as `pulse-1.wav` and `pulse-2.wav`, are alternatives. Keep `torch.wav` and `spray.wav` seamless. Use the speaker button in a browser or launch with `--mute` on desktop.

## Hit reactions and knockouts

A confirmed health loss supplies the incoming direction, damage after armor, and the wizard’s pose before death. [Impact handling](game/impacts.flex) keeps a short hit history and a separate Flexscript ragdoll for each falling wizard. It shares the arena’s solid geometry, so a body can slide through a breach or fall from an upper floor. These rigs cannot move props, block shots, or delay flags and respawns.

[Impact effects](game/impact-art.flex) sample the solved joints. The first wall and floor contacts trigger spatial audio once, even when a frame is drawn more than once. A direct Frost bolt shatters a fully frozen enemy wizard in place. Other frozen victims break on the first hard surface. A fatal Firebolt launches the body along the incoming vector and leaves a trail sampled from the actual flight. The client finishes a decisive fall on a local clock after the last turn. Seeking rebuilds the visual state from the recorded turns. No extra frames or fields are written to FXRP or sent over the network.

[Wizard hit detection](game/wizard-hits.flex) tests the moving edge against neck and limb capsules. A complete neck cut kills. An arm cut shortens that limb in the replicated pose and leaves its owner in control. A stone with a radius of at least 120 mm moving at least 190 mm per tick must reach the skull to kill outright. Guard and immunity checks still apply. Replay protocol 26 enables these rules. Older recordings retain their original hit detection and Frost behavior.

Protocol 27 adds [interactive debris](game/loose.flex). Gravity, wand levitation and Lasso can catch severed parts and the fourteen solid pieces from a [Frost shatter](game/injuries.flex). The host and clients simulate these objects from accepted turns, including their map contacts and collisions with one another. Each throw can hurt one enemy, with the same armor, shield and immunity checks as thrown rubble. Ambient pieces and the fine ice spray cause no damage.

Separate bounded pools for wizard and monster parts keep their handles independent of rubble and fighter respawns. A held part cannot expire or be recycled. The match checksum covers motion, ownership and any frozen fall that can still produce pieces. Playback after the result is visual only. Protocol 26 and earlier keep detached parts out of gameplay.

## Multiplayer

For browser invites, see [Play in a browser](#play-in-a-browser). The following instructions cover native TCP rooms.

Choose the host's mode and build, press **H**, then press **L** to select a LAN IPv4 address. Change the total player count with **Left / Right** and press **Enter**. On the other computers, select a build, press **J** and enter the host's address. The default TCP port is 42420. To test on one machine, leave the address blank. See the [player guide](PLAY.md#multiplayer) for room controls and disconnect rules.

Duel is one-on-one. Battle Royale, Survival, Sandbox, Zombie Escape, Campaign, Boss Hunt and Dungeon accept 2–8 humans. Nexus and Capture the Flag accept 2–10 humans on alternating teams. Bots fill the unused wizard seats in Battle Royale, Nexus and Capture the Flag.

```sh
# Host and play in the same process
./run.sh --host 192.168.1.40 --mode royale --players 4
# Host the Hollow King fight with five other players
./run.sh --host 192.168.1.40 --mode boss --players 6
# Or run a dedicated host with no local player
./run.sh --server 192.168.1.40 --mode survival --players 3
# Each guest joins the chosen host
./run.sh --join 192.168.1.40 --build weaver --name Willow
```

Substitute a reachable address and use identical game builds and mods. Use `--port N` on all machines to change the port. Players can use `--name` to choose a wizard name of up to eight letters A–Z or digits. Names are displayed in uppercase.

The dedicated host needs no display, OpenGL context, audio device or asset files at runtime. It accepts a new group after each match. Use `--once` for one match or `--ticks N` to stop a dedicated test session after N simulation ticks.

Rooms are for trusted networks. Anyone who can reach the listening address can request a seat. There is no authentication, transport encryption, public matchmaking, join in progress or reconnection. Clients reproduce the full simulation, including concealed wizards, so a modified client could reveal hidden information.

## Build and package

The build needs Git, a Flexscript seed compiler on PATH (tested with 0.0.6), Python 3 with NumPy and Pillow, and Fontconfig with sans and serif fonts. Set `FLEXSCRIPT_COMPILER` to an alternate seed executable if needed. The game uses glibc, SDL2 2.26+ and OpenGL 4.5. Headless captures use EGL. The Linux host reads command-line arguments from `/proc/self/cmdline` because the SetaScript entry point takes no arguments.

The first build clones the revision in [flexscript.lock](flexscript.lock) into `flexscript/` if the local SDK checkout is missing. An existing checkout on another revision is left untouched and the build stops with a diagnostic. The compiler and converted assets live under `target/`. Once built, run `./target/wizardwars` from the repository root. The game runs without Python or a compiler.

The pinned SDK includes [native SetaScript actors and messages](https://github.com/J45k4/flexscript/blob/2885545e7615f41654eb7420a17f1a5864793a65/docs/frontend-extensions.md#actors-and-messages), [articulated physics links](https://github.com/J45k4/flexscript/blob/2885545e7615f41654eb7420a17f1a5864793a65/libs/physics/articulation.flex) and the [ragdoll bindings](https://github.com/J45k4/flexscript/blob/2885545e7615f41654eb7420a17f1a5864793a65/libs/game/ragdoll.seta). If you have a clean SDK checkout at an older revision, update it from the project root with `git -C flexscript fetch origin` followed by `git -C flexscript checkout --detach "$(cat flexscript.lock)"`.

```sh
./build.sh package
tar -xzf target/WizardWars-linux-x86_64.tar.gz
./WizardWars/play
```

The archive includes the native executable with embedded shaders, baked models, the mountain skyline, stone and wood textures, the fire flow texture, a font atlas, the sound bank, a launcher and the player guide.

## Options and checks

```sh
./run.sh --mode duel --build tempest --seed 235
./run.sh --mode duel --arena vault
./run.sh --mode survival --blade --mute
./run.sh --mode survival --crossbow --fps
./run.sh --mode duel --wand --fps
./run.sh --mode dungeon --fps
./run.sh --mode dungeon --vr --ipd 64
./run.sh --mode sandbox
./target/wizardwars --mode escape --seed 235 --capture target/escape.png --ticks 150
./target/wizardwars --map --seed 235 --capture target/map.png
./run.sh --mode duel --wand --record match.wwr
./run.sh --replay match.wwr --replay-cam god
./target/wizardwars --help
./build.sh test
```

The mode names are `duel`, `survival`, `sandbox`, `royale`, `escape`, `campaign`, `moba`, `boss`, `dungeon` and `ctf`. The builds are `ember`, `tempest` and `weaver`. Use `--arena courtyard`, `--arena vault` or `--arena ministry` to pick a map, `--wand` to start with the 27 cm magic wand in slot 6 (fast arcane bolts, timed flick block/reflect, stun on MMB, disarm on R), `--crossbow` to start with the Windlass Crossbow in slot 9 (hold RMB / wind crank two-handed in VR before firing), `--fps` to start in first-person view (or press **C** in-game), `--record FILE` to save a deterministic `FXRP` v1 replay, `--replay FILE` (with optional `--replay-cam player|god|overhead` and `--ticks N`) to watch a saved match with variable speed (`0.1x`–`8x`), single-tick stepping, timeline scrubbing, and free-fly God view, and `--vr`, `--vr-sbs`, or `--vr-openxr` with optional `--ipd N` (45–85 mm) for stereo VR with 1:1 hand-tracked sword swings, wand aiming/flick reflection, two-handed Bow/Crossbow, and body holsters. Interactive games pick a new seed at startup unless supplied. A capture defaults to seed 42, advances the specified number of ticks without input, then writes a 1280 × 720 PNG. Use `--menu` or `--map` instead of `--ticks` to capture those views.

The [tests](tests/) exercise charged spells, [wand knockdowns](tests/stun.flex), [walkable craters and debris hits](tests/firebolt.flex), blade contact, dodging, timed reflection, movement, inventories, collapse, bot navigation, sound and complete matches. They test actor lifetimes and message delivery, compare 21,000 ticks from both viewpoints against ten reference runs, check ten legacy runs, run independent TCP rooms in all ten modes and inspect OpenGL frame readbacks. The [network suite](tests/lan.py) also stalls a client, verifies bot takeover, drives the graphical lobby and exercises the server from an empty directory. No desktop session is needed. Use `LIBGL_ALWAYS_SOFTWARE=1 ./build.sh test` on a machine with Mesa software rendering.

### Browser checks

Run `./build.sh test-web` with Bun, Chromium and a matching `chromedriver` on PATH. Set `CHROMIUM` to choose the browser executable or `WEB_TEST_VULKAN=1` to exercise Vulkan-backed WebGL. The tests verify solo and full rosters in all nine modes, concurrent rooms, input, checksums, early starts and rematches. Two independent headless browser profiles exercise **Play solo**, **Create Server**, **Copy Link**, **Start solo**, automatic entry, rendering, controls and a disconnect. To run the server checks alone after building, use `bun tests/web.mjs`.

## SetaScript

[WizardWars](wizardwars.seta) links to the [Flexscript host](wizardwars.flex) through the pinned compiler's `--platform` option. Both compile into one native program. Each test links the same SetaScript modules to a different host.

- [`Fighter`](game/actors.seta) owns each combatant's health, mana, Firebolt charge, team, role, immunity, stuns, shields, parry and respawn timers. A `Handle<Fighter>` identifies one of 72 seats. Each spawn also gets a fresh generation number. Commands, projectiles and damage carry that generation, so a shot can outlive its caster but expires if a new fighter takes the seat.
- [`Brain`](game/brains.seta) owns bot decisions, orc windup and recovery, monster bites and tower cooldowns. Bots send the same typed `input` message as human players.
- [`Strike` and the turn loop](game/turns.seta) track each swing's animation frame, combo, recoil and targets already struck. Each 60 Hz tick updates timers, delivers input in seat order, resolves committed strikes and advances other units. Both wizards can block in the same tick or knock one another out.

The SetaScript compiler checks `actor`, `message` and `on` declarations. `send` queues a message and returns false when the inbox is full. `deliver` processes the current batch in order. `ask` runs a handler immediately when the caller needs a result, such as the outcome of an impact. The host chooses each turn and the clients replay its accepted controls. Flexscript provides physics, inventory, effects and networking.

The [frontal shield](game/ward.flex) sweeps projectiles against the same curved face you see in the arena. Its flat 36 cm centre strip returns shots along your aim during a parry. Each wing bends the return sideways by twice the local surface angle, preserving your vertical aim. A charged Firebolt touches the shield with the outside of its core. The flash marks that contact point.

[Shield recoil](game/combat.flex) adds `projectile mass × (incoming velocity − outgoing velocity) / wizard mass` to the defender's velocity on each axis, rounded to the nearest millimetre per tick. The wizard's ten dynamic ragdoll links total 63 kg. An absorbed shot stops, a parry uses the actual return direction, and a chunk uses its rebound velocity before drag. The [shield tests](tests/shield.flex) cover mirrored deflections, mana, momentum transfer, wall contact and recovery.

The [Fighter actor](game/actors.seta) prices the magnitude of that impulse before recoil rounding. At base rank, each 300 kg·mm/tick costs one mana. A parry costs 4.5 mana up front plus that variable fee on a return. A held block adds a 2.1 mana impact fee and the dome doubles the block cost. Holding a guard also costs mana each tick. If a return would overdraw the wizard, a held guard tries the cheaper block and pays only for the outcome it can afford.

### Combat animation

The wand in slot **6** (`--wand`) is a 27 cm tracked stick (`-50..+220 mm` around the grip). Primary fire launches fast `WAND_BOLT` projectiles from the wand tip along its pointing axis (dodged by sidestep/crouch or caught by a shield or timed wand flick). Timed wrist flicks in VR (or `RMB` / `V`-guided flicks on desktop) block or reflect incoming projectiles — including white-core neon `PULSE`, `ARC`, and `REPLAY` laser bolts — back along aim or wand axis, and shorten the flick cooldown on a successful reflection so rapid blaster volleys can be chain-deflected. Its middle-click stun bolt sends a `topple` message on an unblocked, nonlethal hit, and pressing **T** (or Right Thumbstick Up / right pinky pinch in VR; Right Thumbstick Down / left pinky pinch for Stun in VR) casts **Levitation** (`LEVITATE=29`) using the same unified force-based telekinesis system as Gravity (slot 5) to hover, rip cover blocks, catch mid-air rubble/pickups, and steer fighters, monsters, and objects. Whipping your aim or VR wand swings the held target and pressing **T** (or R-Stick Up / right pinky pinch) again releases them so they fly along their swing momentum (fast blocks/rubble arm impact damage). The standalone `Gravity gun` pickup has been removed (replaced by `Crossbow` in supply/dungeon racks). Capture and upkeep charge force-based mana scaled by mass, gravity, and opposing motion; holding slows the caster, drops on guard/stun/death/exhaustion/range, and leaves the caster exposed because non-stunned targets can still fire back. The [Fighter actor](game/actors.seta) chooses the impulse and spin for the target's species and calls `ragdoll_launch_spin`. The [turn loop](game/turns.seta) calls `ragdoll_step` once per 60 Hz tick and blends back toward the fighter's stance over the final 13 ticks. Ordinary parry staggers stay separate.

WizardWars and Flexscript's [robotics helpers](https://github.com/J45k4/flexscript/blob/2885545e7615f41654eb7420a17f1a5864793a65/libs/robotics/README.md) use the same [rigid-body solver](https://github.com/J45k4/flexscript/blob/2885545e7615f41654eb7420a17f1a5864793a65/libs/physics/solver.flex). Each fall has a swept pelvis and ten dynamic [links](https://github.com/J45k4/flexscript/blob/2885545e7615f41654eb7420a17f1a5864793a65/libs/physics/articulation.flex). Ball joints connect the spine, hips and shoulders. The neck, elbows and knees have limited hinges. Two 120 Hz physics steps handle gravity and impacts per game tick. The pelvis reserves room to stand back up.

The [WizardWars adapter](game/ragdoll.flex) supplies the interrupted attack pose, live terrain and loose items. Falling limbs can knock away dropped weapons and rubble. Stone resists a hit more than wood. Held items stay under the caster's control. The solver returns each object's velocity to its normal movement code for a single position update. Each character has its own solve, so two falling characters do not directly collide. The [same API](https://github.com/J45k4/flexscript/blob/2885545e7615f41654eb7420a17f1a5864793a65/docs/game.md#humanoid-ragdolls) works in a [standalone SetaScript actor](https://github.com/J45k4/flexscript/blob/2885545e7615f41654eb7420a17f1a5864793a65/examples/seta/ragdoll.seta).

The [wizard clothing](game/fallen.flex) and [orc and zombie skeletons](game/fallen-orc.flex) follow interpolated joint positions. Spiders and lane creeps use the same motion to tilt and fold their legs. Only the simulation advances the joints. The shared checksum covers the two joint samples, rig, launch spin, fall clock and loose objects.

The [blade sweep](game/blade.flex) follows the grip and the glowing bevel of the sword. [Animated hit detection](game/anatomy.flex) samples the same joints as the orc and zombie meshes and uses the spider’s walking gait for each of its eight legs. The [cut test](game/cutting.flex) measures speed at the contact point. The sharp edge has to enter from outside, cross the bone and continue through the far side. A stopped cut leaves one wound. Thrusts, the flat and the back of the blade cannot sever a limb. [Combat tests](tests/cutting.flex) compare the same stroke at different heights, blade angles and display rates.

On desktop, [hold V to guide the sword](game/mouse-blade.flex) independently of the camera. Drag with the left mouse button to commit the stroke. The first movement sets the edge orientation. The mouse and OpenXR controls feed the same 60 Hz simulation in solo and multiplayer games.

The [mesh split](game/slice-mesh.flex) cuts the skinned arm triangles at the measured position and angle, closes both surfaces and keeps the remaining arm animated. A second cut higher up releases just the section between the two planes. The remaining hit shape ends at the new cut. An interrupted edge strike leaves a groove on armour or a wound on skin. The mark follows the struck joint. [Loose parts](game/gore.flex) inherit the strike direction and tumble under gravity. A fatal cut releases the posed skeleton into the ragdoll solver. Wood, ice and stone use the same weapon sweep for contact and recoil.

The [animation code](game/choreography.flex) places the feet, shifts the hips and turns the shoulders through the cut. The hands follow the hilt, with a sliding front grip for spear thrusts. The cloth follows the legs and the head turns independently of the chest.

Between simulation ticks the renderer samples the same swept segments at the display refresh rate. Contact and recoil use the confirmed pose immediately. The fading ribbon follows the last four intervals of the blade path. It deals no damage. The [orc bake](tools/orc.py) builds three skeletal poses per tick for the slam and sweep, with the feet planted and a fixed pose at impact.

The [Hollow King](game/king-model.flex) uses jointed arms that solve for the elbow from each shoulder and hand target. His poses, warnings and hit windows follow the same [attack clock](game/brains.seta). The [encounter](game/king.flex) chooses the marked ground and tests the expanding wave against the players and supports. The [effects](game/king-fx.flex) use those same positions and distances.

### Destruction

The Vault's [six pillars](game/pillars.flex) each share one damage reserve across the full height of the shaft. A blast counts once per pillar. The two posts under the bridge carry separate parts of the span. Each stone column carries a corner gallery and its upper wall. When the reserve runs out, the game briefly solves the remaining supports without the failing pillars to [mark the endangered floor](game/pillar-art.flex). On release it solves again, so later hits can change the outcome. Unsupported sections fall under gravity, strike wizards and shields, then break into smaller debris.

[Impacts](game/breach.flex) use the Flexscript fracture library to cut across joints. The entry point, direction, charge and material determine the size and shape of a breach. A hit on the rim removes more material there. Each damaged piece stores an 8 × 8 × 8 mask. The engine builds collision boxes and a faceted mesh from that mask. A narrow hole can pass a shot while the sill still blocks a wizard. A post carries weight only where its remaining material touches the floor above.

[Terrain](game/terrain.flex) keeps deep craters in 225 mm courses and cuts the exposed course into smaller fragments. The impact tick and map seed vary the edge without using the bots' random stream. [Stair treads](game/stairs.flex) can lose individual sections. Carved walls, floor inlays and carpet edges follow the surviving faces. When a heavily damaged map reaches its geometry budget, the next piece that would exceed it breaks away entirely. Existing holes keep their shapes.

[Fragments](game/fragments.flex) from the ground and buildings share swept movement with loose items. A heavy piece can knock out another support. [Combat](game/combat.flex) tests each flight segment against fighters, including the radius of the chunk. A 19-tick grace period limits repeated wounds from one shower without stopping weapon hits. [Cracks, dust and tumbling shards](game/breakage.flex) show the damage.

### Fire and smoke

[Room air](game/air.flex) runs on the server and each client every six turns (10 Hz). The match allocates a 99 × 18 × 99 grid of metre cells on the first gas source. Flexscript advances only the active region. It projects face velocities to reduce divergence, transports heat, fuel and smoke, burns hot fuel and lets the gas cool. The top vents outdoors. Indoors, smoke collects below ceilings and finds its way around obstacles.

Each damaged piece contributes up to 64 open channels per axis from its fracture mask. A blind cut leaves the partition sealed. A breach or fallen span allows a draft and redirects the plume. [Timber](game/arena.flex) conducts heat across surviving contacts and warms in hot currents. Frost removes heat and fuel locally, extinguishes exposed wood and delays reignition. These are game-scale approximations. The model uses relative heat and fuel levels and does not track chemical species.

The [game tests](tests/fire.flex) exercise a through-cut, a protected fire, a collapsed bridge, downwind ignition, a blast and a Frost impact. Replays restore the gas by running the same turns. A headless host needs no graphics device or recorded volume snapshots.

### Frost and thaw

[Frost](game/thermal.flex) uses the SDK’s [thermal layer](flexscript/libs/physics/thermal.flex) for players, monsters and terrain. A bolt deposits 360 units of cold out of 1,000. Holding the same button follows the bolt with a 12 m spray that deposits 56 units per hit on a fighter. A fractional clock slows spell recovery and charging as cold builds. Full frost interrupts attacks and temporarily locks the pose. A fire hit releases the target, and hot air can shorten the freeze.

A sparse set tracks the state, liquid film and contact point on each chilled surface. Water carries some of a hit into adjoining wet cells. Frozen sheets and irregular ridges use the same height for rendering and collision at their centres. Material, local air heat and exposure time determine how quickly each site thaws. Frost makes wood and stone easier to fracture. These are deterministic gameplay units and thresholds, with no absolute temperature scale.

The [renderer](game/frost.flex) projects each hit onto the existing clothing, limbs and equipment. An RGBA8 texture carries the surface data, including a continuous water phase for the slushy edges. The renderer can skip uploads while the field is unchanged. [Combat tests](tests/frost.flex) cover accumulated cold, interrupted casts, friendly fire, slipping, headroom and the older one-hit rules.

### Shaders

Edit the SetaScript stages under [game/shaders](game/shaders/) and rerun `./build.sh`. [The shader build](tools/shaders.py) compiles each stage with the SDK's `--target glsl` and `--target wgsl` and embeds both versions in the game. Generated files live under `target/shaders/`. The desktop client uses OpenGL 4.5.

The [renderer](game/render.flex) uses the same sunlight direction for the sky, mountains, water, characters and arena shadows. [Landscape](tools/landscape.py) and [surface](tools/surfaces.py) bakes generate the horizon and tileable material textures locally. The arena, outer forest and character outfits use separate cached meshes so breaking a wall only replaces the arena geometry.

The world renders into a multisampled half-float buffer with reciprocal depth in alpha. Translucent sword trails blend over the depth-tested scene. [The finishing passes](game/finish.flex) add contact shading, collect bright pixels at quarter resolution and blend their glow into the scene. The HUD is drawn last to keep text, aim and attack timing sharp.

[Smoke](game/smoke.flex) uploads the visible region of the gas grid to Flexscript's six-pass GPU solver. It refines the flow at 1–4 samples per metre along each axis, projects the velocity and advects the gas. It uses the two most recent simulation states and the match clock, so a replay can seek directly to a frame and both eyes in VR share the result. The GPU output never enters the match checksum.

[Fire](game/fire.flex) uses world-space volumes for burning wood, charged spells, jets, blasts and the sword's ring of fire. [The shader](game/shaders/fire-fragment.seta) traces each view ray through the hot gas and smoke, stopping at opaque surfaces in perspective views. The local wind bends flames and carries embers. A [baked 64³ texture](tools/turbulence.py) adds curls below the resolution of the fluid grid.

The optional [WebGPU test](tests/webgpu.sh) uses Node.js, Dawn and a Vulkan adapter. It compares 14 scenes against OpenGL and saves both versions under `target/` with the suffixes `-gl.png` and `-wgpu.png`. Combat cases cover a resting katana, a moving blade and trail, a charging wizard, an airborne orc, the Hollow King's shockwave, a shield parry, a frozen pose and icy paving, repeated arm cuts, a scored bracer and an explosion behind an orc (`inferno`). Arena cases cover a Dungeon chamber, the Vault, its upper gallery and a collapse. The test adapts clip depth, shadow orientation and the packed vertex format to WebGPU. It exercises the shaders independently of the desktop window.

```sh
npm install --prefix target/verify-webgpu --no-save webgpu@0.6.2
./build.sh test-webgpu
```

## How multiplayer works

WizardWars uses the [Flexscript multiplayer API](https://github.com/J45k4/flexscript/blob/2885545e7615f41654eb7420a17f1a5864793a65/docs/game-multiplayer.md) with its own native TCP transport. The host assigns each connection a seat. It sends the mode, map seed, starting slot and roster to everyone and waits for matching initial world checksums before starting.

- The authority runs at 60 Hz. Remote players submit sequenced controls only. The SDK checks the sequence and limits outstanding inputs to 16. The game adds the remaining buttons, press edges, slot and full pitch precision in one extra word. A gap briefly retains held controls, clears transient actions and releases held buttons after six ticks.
- A mouse-guided sword or OpenXR weapon adds a [24-byte hand sample](game/hand-input.flex) to the usual 48-byte command. The host checks reach and orientation, places the weapon relative to that player's eyes and [measures the gesture](game/tracking.flex). Consecutive tracked samples stay on separate ticks during catch-up. Snapshots carry accepted poses in seat order. The [replay checks](tests/tracked-room.flex) and [loopback matches](tests/lan.py) compare cuts on the host and guests.
- Each SDK snapshot includes poses, the tick and the recipient's acknowledgement. The two public words per wizard encode the accepted controls and stable seat. Clients replay that turn through SetaScript and compare the resulting poses and world checksum. This also covers terrain edits, AI, projectiles and ragdolls. A mismatch ends the affected connection.
- Clients predict their own movement and aim against the confirmed arena and interpolate remote poses for display. Only confirmed turns apply hits, cast spells, spend mana or change terrain. All peers must use the same build with protocol 25. Checksums cover accumulated frost, sliding, frozen surfaces, room air, timber heat, individual cuts, pillar strength, collapse timing, falling sections, Capture the Flag state and The Ministry arena. Protocol 24 recordings retain the one-hit freeze with simulated fire. Protocol 23 recordings retain the timed fire spread. Protocol 22 preserves the earlier Vault pillar rules, protocol 21 keeps the earlier cut geometry and support rules, protocol 20 uses the original two-storey Vault, protocol 19 uses the single-floor Vault and protocol 18 retains instant Frost.

## Modding

Edit [mods/rules.flex](mods/rules.flex) and rebuild. The hooks set starting abilities, material mass, mana recovery, duel length, wave size and custom scenery. For example, put the following inside `mod_arena()` before its return.

```text
put_cell(3,0,-8,ROCK);
put_cell(3,1,-8,WOOD);
place_loot(1500,-6500,POTION);
```

Block coordinates use one-metre cells, with horizontal coordinates from -49 to 49 and vertical levels from 0 to 6. Pickup coordinates use millimetres. Keep slot 1 populated and place spells in slots 1–5. Mods are trusted Flexscript source compiled into the executable. Rebuild and share the same package with everyone.

## Implementation

- [wizardwars.flex](wizardwars.flex) starts the desktop host. [app.flex](game/app.flex) handles the window, menus and input.
- [match.flex](game/match.flex) connects the actor scheduler to the world simulation. [network.flex](game/network.flex) runs the room, [stream.flex](game/stream.flex) handles bounded TCP messages and [replication.flex](game/replication.flex) connects the simulation to the SDK. [lobby.flex](game/lobby.flex) and [party.flex](game/party.flex) handle room controls and the roster.
- [combat.flex](game/combat.flex), [items.flex](game/items.flex), [motion.flex](game/motion.flex) and [tether.flex](game/tether.flex) implement the player actions.
- [blade.flex](game/blade.flex) shares sword poses between rendering and swept collision. [orc.flex](game/orc.flex) defines the attack areas for both warnings and impacts. [fire.flex](game/fire.flex) draws the spell and explosion. [terrain.flex](game/terrain.flex) carves craters and builds the floor used for rendering and collision.
- [arena.flex](game/arena.flex) uses the engine's fracture grid and collision controller. [survival.flex](game/survival.flex), [campaign.flex](game/campaign.flex), [lane.flex](game/lane.flex), [king.flex](game/king.flex) and [dungeon.flex](game/dungeon.flex) contain mode rules and AI.
- [wizard.flex](game/wizard.flex), [scene.flex](game/scene.flex), [render.flex](game/render.flex), [hud.flex](game/hud.flex) and the [shaders](game/shaders/) draw the animated characters, world and interface.
- [tools/bake.py](tools/bake.py) converts the original GLBs and prepares the glyph atlas. [tools/orc.py](tools/orc.py) bakes the walk, slam and sweep poses for GPU skinning.

The [Android project](android/) is a separate Kotlin and C++ OpenXR prototype. The desktop build uses the Flexscript and SetaScript modules in [game/](game/) and the rules in [mods/](mods/).
