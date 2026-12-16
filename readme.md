# WizardWars

WizardWars is a third-person arena game built in Flexscript for x86-64 Linux. SetaScript drives the combatants and shaders. Pick a spell build, duel another wizard and turn a well-timed block into a shot at a new target. Destroy a watch house, freeze water into cover or tether loose objects to the scenery.

## Play

Run [build.sh](build.sh) from the project root to compile and start the game.

```sh
./build.sh run
```

**Enter** starts a duel against a bot. **H** hosts a two-player LAN match and **J** joins one. Use the arrows to choose a mode, **Tab** to change builds, and **V** for the two experimental modes. In a match, hold **Tab** for controls.

See the [player guide](PLAY.md) for abilities, pickups, LAN instructions and objectives. The main modes are Duel, Survival, Sandbox, Battle Royale and Zombie Escape. The experimental modes are a short three-encounter campaign and Nexus, a one-lane 5v5 game with bots, towers, creep waves, gold and spell upgrades.

## Build and package

The build needs Git, a Flexscript seed compiler on PATH (tested with 0.0.6), Python 3 with NumPy and Pillow, and Fontconfig with sans and serif fonts. Set `FLEXSCRIPT_COMPILER` to an alternate seed executable if needed. The game uses glibc, SDL2 2.26+ and OpenGL 4.5. Headless captures use EGL. The Linux host reads command-line arguments from `/proc/self/cmdline` because the SetaScript entry point takes no arguments.

The first build clones the revision in [flexscript.lock](flexscript.lock) into `flexscript/` if the local SDK checkout is missing. An existing checkout on another revision is left untouched and the build stops with a diagnostic. The compiler and converted assets live under `target/`. Once built, run `./target/wizardwars` from the repository root. The game runs without Python or a compiler.

The pinned SDK includes [native SetaScript actors and messages](https://github.com/J45k4/flexscript/blob/49eab3cfcc97ffc1733bb1671e98423676182f6b/docs/frontend-extensions.md#actors-and-messages). If you already have a clean SDK checkout at an older revision, update it from the project root with `git -C flexscript fetch origin` followed by `git -C flexscript checkout --detach "$(cat flexscript.lock)"`.

```sh
./build.sh package
tar -xzf target/WizardWars-linux-x86_64.tar.gz
./WizardWars/play
```

The archive includes the native executable with embedded shaders, baked models, a font atlas, a launcher and the player guide. Use the same build and mods on both LAN computers. The two peers exchange bounded input frames at 60 Hz and check the shared simulation state. This is a synchronous prototype for trusted, low-latency networks. The game does not provide public matchmaking, server authority, anti-cheat or reconnect.

## Options and checks

```sh
./build.sh run --mode duel --build tempest --seed 235
./target/wizardwars --mode survival --blade --mute
./target/wizardwars --mode escape --seed 235 --capture target/escape.png --ticks 150
./target/wizardwars --map --seed 235 --capture target/map.png
./target/wizardwars --help
./build.sh test
```

The mode names are `duel`, `survival`, `sandbox`, `royale`, `escape`, `campaign` and `moba`. The builds are `ember`, `tempest` and `weaver`. Interactive games pick a new seed at startup unless supplied. A capture defaults to seed 42, advances the specified number of ticks without input, then writes a 1280 × 720 PNG. Use `--menu` or `--map` instead of `--ticks` to capture those views.

The [tests](tests/) exercise input, movement, line of sight, timed reflection, inventories, material changes, collapse, the lasso, bot navigation, sound and complete matches. They test actor lifetimes and message delivery, compare 14,700 ticks from both viewpoints against seven reference runs, run independent TCP clients on loopback and inspect OpenGL frame readbacks. No desktop session is needed. Use `LIBGL_ALWAYS_SOFTWARE=1 ./build.sh test` on a machine with Mesa software rendering.

## SetaScript

[WizardWars](wizardwars.seta) links to the [Flexscript host](wizardwars.flex) through the pinned compiler's `--platform` option. Both compile into one native program. Each test links the same SetaScript modules to a different host.

- [`Fighter`](game/actors.seta) owns each combatant's health, mana, team, role, immunity, stuns, shields, parry and respawn timers. A `Handle<Fighter>` identifies one of 72 seats. Each spawn also gets a fresh generation number. Commands, projectiles and damage carry that generation, so a shot can outlive its caster but expires if a new fighter takes the seat.
- [`Brain`](game/brains.seta) owns bot decisions, monster windups and tower cooldowns. Bots send the same typed `input` message as human players.
- [`Strike` and the turn loop](game/turns.seta) keep instant attacks in a separate inbox. Each 60 Hz tick updates timers, delivers input in seat order, resolves committed strikes and advances other units. Both wizards can block in the same tick or knock one another out.

The SetaScript compiler checks `actor`, `message` and `on` declarations. `send` queues a message and returns false when the inbox is full. `deliver` processes the current batch in order. `ask` runs a handler immediately when the caller needs a result, such as the outcome of an impact. Each LAN peer runs this schedule locally from the same input frames. Flexscript provides physics, inventory, effects and networking.

### Shaders

Edit the vertex and fragment stages under [game/shaders](game/shaders/) and rerun `./build.sh`. [The shader build](tools/shaders.py) uses the SDK's `--target glsl` and `--target wgsl` for the arena, shadow depth, sky, models and HUD. Generated files live under `target/shaders/`. The desktop client uses OpenGL 4.5.

The optional WebGPU test uses Node.js, Dawn and a Vulkan adapter. It renders all five passes with the same game data as the OpenGL reference frame, compares the readbacks and writes `target/blade-gl.png` and `target/blade-wgpu.png`. The test adapts clip depth, shadow orientation and the packed vertex format to WebGPU. It exercises the shaders independently of the desktop window.

```sh
npm install --prefix target/verify-webgpu --no-save webgpu@0.6.2
./build.sh test-webgpu
```

## Modding

Edit [mods/rules.flex](mods/rules.flex) and rebuild. The hooks set starting abilities, material mass, mana recovery, duel length, wave size and custom scenery. For example, put the following inside `mod_arena()` before its return.

```text
put_cell(3,0,-8,ROCK);
put_cell(3,1,-8,WOOD);
place_loot(1500,-6500,POTION);
```

Block coordinates use one-metre cells, with horizontal coordinates from -49 to 49 and vertical levels from 0 to 6. Pickup coordinates use millimetres. Keep slot 1 populated and place spells in slots 1–5. Mods are trusted Flexscript source compiled into the executable. Rebuild and share the same package with both players.

## Implementation

- [wizardwars.flex](wizardwars.flex) starts the desktop host. [app.flex](game/app.flex) handles the window, menus and input.
- [match.flex](game/match.flex) connects the actor scheduler to the world simulation. [network.flex](game/network.flex) handles the LAN lobby and lockstep input.
- [combat.flex](game/combat.flex), [items.flex](game/items.flex), [motion.flex](game/motion.flex) and [tether.flex](game/tether.flex) implement the player actions.
- [arena.flex](game/arena.flex) uses the engine's fracture grid and collision controller. [survival.flex](game/survival.flex), [campaign.flex](game/campaign.flex) and [lane.flex](game/lane.flex) contain mode rules and AI.
- [wizard.flex](game/wizard.flex), [scene.flex](game/scene.flex), [render.flex](game/render.flex), [hud.flex](game/hud.flex) and the [shaders](game/shaders/) draw the animated characters, world and interface.
- [tools/bake.py](tools/bake.py) converts the original GLBs, samples the walk cycle and prepares the glyph atlas at build time.

The [Android project](android/) is a separate Kotlin and C++ OpenXR prototype. The desktop build uses the Flexscript and SetaScript modules in [game/](game/) and the rules in [mods/](mods/).
