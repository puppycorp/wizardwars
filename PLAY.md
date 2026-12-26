# WizardWars player guide

Have an invite link? Open it in your browser and you’ll join automatically. See [Browser rooms](#browser-rooms) for controls and hosting.

On x86-64 Linux, run `./play` in the extracted game folder or `./run.sh` in the source tree. The graphical client needs glibc, SDL2 and an OpenGL 4.5 driver.

Use **Up / Down** to choose a mode and **Tab** or **Left / Right** to choose a build. **Enter** starts a local game. Press **H** to [host a multiplayer match](#multiplayer) or **J** to join one. You can also click the menu. **V** switches between the main and experimental modes.

## The Vault

Choose **The Vault** or **The Ministry** in the browser or press **M** in the desktop menu. Duel, Survival, Sandbox, Battle Royale and Capture the Flag support all three maps. The host chooses the map for everyone. Replays remember the map and every hole you make.

In Duel, move left or right from your starting point and walk up either carpeted staircase. Four stairs lead to galleries four metres above the hall. The wooden bridge is the quickest way across the central opening. Take the balconies around the outside to stay in cover. The minimap shows stairs in cyan and the bridge in gold. Triangles point up or down toward players on the other floor.

Listen for footsteps overhead, or crouch to cross quietly. From below, aim **Fire** at the underside of a walkway to punch a hole. To bring down a whole section, aim at a pillar with a row of glowing diamonds. Each direct tap puts out one light. A one-second charge puts out two.

- **Timber posts** take four taps each. Break one to drop the nearest part of the bridge. Break the second to drop the rest of the nine-metre span.
- **Stone pillars** take six taps each. Find one in each corner of the hall. A single pillar carries up to 30 m² of gallery and the wall on top.

When the last light goes out, the support creaks and glowing cracks trace the floor that will give way. You have just under half a second on timber and just over half a second on stone. Dash onto solid ground or get out from underneath. Falling sections can hurt you.

Tap **Fire** at a pale wall to punch a firing port. Aim at the edge to widen it on that side. A narrow opening can let a small shot through while still blocking a bigger one. Press **C** for a first-person view, or charge Fire for a second and release to open a doorway.

Watch the smoke under a burning bridge. It collects below the deck until a hole opens, then rises through the gap. A hole all the way through a wall also lets hot air reach the far side. A shallow dent keeps the room sealed.

You can chip away one side of a staircase and still climb the other. Aim down to break the paving and the gold floor inlay. The foundation limits craters to 45 cm in the Vault. The outer walls and ceiling keep the fight inside. Each new duel round restores the arena.

## Your first duel

Start with Ember. The red wizard is your opponent. A fireball travels across the opening gap in about 0.7 seconds. Face the incoming spell and tap **Q** just before it arrives. A gold ring marks the ten ticks when you can parry a projectile. If you press too early, keep holding **Q** to absorb a frontal hit. The shield turns blue.

Catch a bolt in the **gold centre strip** to send it along your aim. To deflect a head-on shot, keep looking at the caster and sidestep just enough for the bolt to catch a blue wing. The closer it hits to the left or right edge, the farther it swings out that way and the less mana and recoil it costs. The bolt keeps its power and can hit another fighter.

Watch your footing near a ledge. A shield protects your health, but a heavy shot or a bouncing stone can still push you back. Sending a projectile straight back at the same speed gives you twice the kick of stopping it. Aim the return to your left and you also slide to your right.

Opening a parry costs **4.5 mana**. You pay extra on contact based on how much momentum you redirect. A straight return costs another **11.6 mana** for a quick Firebolt or **29 mana** for a full charge. Angled returns cost less. The pale flash on your mana bar shows what the hit cost. Keep holding **Q** and the guard can still absorb an expensive shot if you have enough mana to stop it. Otherwise the shield breaks.

Select **1** and tap the left mouse button for a quick Firebolt. Hold it to grow the orb on your staff, aim and release to cast. At **FULL** the spell waits for you to release. Use **F** while moving sideways to dodge, or **3** then left click to blink toward a visible position. Press **X** to drink a mana flask. To practice freely, choose Sandbox.

## Listening for threats

Stereo headphones make it easier to follow a caster behind you. Footsteps follow the wizard's stride. Crouch to move quietly. A dull shield impact means a block, while a ringing strike signals a parry. Each successive Arc hit sounds more urgent as the target approaches detonation.

Inside the Vault or Ministry, a wall or intact floor muffles sound. Shooting a hole through it can give away someone on the other side. The sound follows your selected player or free camera during a replay. Use the speaker button to mute the browser game or pass `--mute` when launching on Linux.

## Taking a hit

The red edge and arrow point toward the incoming blow. The gold section of the health bar shows how much you just lost after armor. A turquoise reticle confirms a hit and a gold one confirms a knockout. Recoil affects the wizard’s pose. Your aim and controls stay yours.

A finishing Firebolt launches a burning wizard across the room. Listen for a wall slam, the rebound and the landing. Pulse makes them buckle and Arc sends sparks across their robes.

**Any one of these finishers can kill a wizard at full health, even through armor.**

- Hit a fully frozen enemy with another direct Frost bolt before the ice melts.
- Throw a large, fast piece of stone into their head. Duck or guard to survive the throw.
- Lead with the sharp edge of a sword and follow through across the neck. Hold **V** and drag with **left mouse** to guide the edge. A slash to the face or a flat strike deals ordinary damage.

A blade can also sever an arm at the point it crosses. A surviving wizard keeps control of weapons and spells through a magical grip until respawn. A loose arm or head can be grabbed by either side, including the wizard who just lost it.

In team modes the camera stays with the fall briefly before switching to a teammate. Flags drop immediately and the respawn timer keeps running. VR keeps the view under head tracking.

## Magic wand

Select **6** (or launch with `--wand`) to wield a 27 cm rowan wand. **Left-click** (or VR trigger / index pinch) fires a fast cyan-white arcane bolt from the wand tip along its pointing axis at 1100 mm/tick. It costs **4.5 mana**, deals **15 damage** before armour, and can fire again every ~0.23 seconds (14 ticks). Narrow bolts can be dodged by sidestepping, dashing (**F**) or crouching (**Ctrl**) under eye-level shots.

**Right-click** (or flick your wrist briskly in VR) opens a timed wand flick window. A fast flick in the early window reflects incoming projectiles — including rapid `Pulse`, `Arc`, and `Replay` laser bolts — back along your aim or wand axis (up to 5 bounces) and cuts the flick cooldown so skilled timing can chain-deflect consecutive volleys. A softer or late flick blocks and destroys the bolt instead. Holding **RMB** after the flick transitions into a guard. You can also **hold V** on desktop to guide the wand tip independently of the camera, or block and reflect bolts with the **Shield** (slot **2** / **Q**).

**Middle-click** fires a violet stun bolt (11 mana, ~1.17 s cooldown). A surviving target goes limp, flies back along the shot and gets up after about 0.77 seconds. On level ground a wizard travels about 5.7 metres. Walls stop the throw, and heavy orcs travel less far. A falling opponent can knock loose weapons and rubble aside. Stone moves less than wood, and objects held by a gravity gun stay in its grip. Hit an orc during its windup to interrupt the attack. Aim low for a follow-up on a fallen opponent.

**Press R** to disarm instead (11 mana). A stun leaves the target's gear in their inventory.

**Press T** (or push the **Right Thumbstick Up** on VR controllers, or **right pinky pinch** on bare hands) to cast **Levitation** (6 mana upfront, 5 damage, ~0.92 s cooldown). It sends an emerald-gold spiral bolt that lifts a wizard or monster off the ground for 2.5 seconds, catches rubble, pickups, severed parts or ice shards in midair or nearby, or rips a wood/ice/stone block right off cover — all using the same unified telekinesis system as Gravity (slot **5**). Pulls steer toward your aim or VR wand tip so you can swing them around, and pressing **T** (or **Right Thumbstick Up** / **right pinky pinch**) again releases early and flings them along their current swing momentum (fast throws deal impact damage). Capturing and holding a target drains additional force-based mana scaled by mass, gravity, and an extra penalty when fighting its current direction of motion. While channeling, the caster is visibly linked, slowed (cannot sprint), and drops the hold if they raise a shield, get stunned, toppled, killed, exceed 16.5 m range, or run out of mana. Non-stunned levitated targets can still aim and fire back, so pair it with a mid-air stun bolt (**MMB**, or **Right Thumbstick Down** / **left pinky pinch** in VR) to launch the target flying. Levitation bolts can be blocked or reflected with a wand flick or shield.

## Close combat

Select **8** with Ember or Tempest. Hold **left mouse** for a diagonal katana cut followed by a rising return. The wizard finishes the first cut with the blade low on the left. Attack again from that stance to chain the two cuts, or wait for the sword to come back up to start a fresh combo.

To draw your own cut with the katana or Methuselah, **hold V**. Move the gold crosshair just outside the arm. **Hold left mouse and drag** briskly through it. The crosshair follows the edge and turns cyan. The first movement sets the blade angle for the stroke. Release left mouse to reposition for a backhand, or release **V** to return to regular attacks. Press **C** for a closer view.

Watch the arm as the orc winds up. Aim the arc across the exposed forearm to take the hand and bracer, or higher between the elbow and shoulder to take more of the arm. Follow through past the far side. A glancing hit or a cut that stops partway leaves a wound. Listen for a metallic scrape if the edge catches on the bracer.

After a forearm cut, swing higher on the same side to take the section between the two cuts. Swing through the old hand position and you'll miss. A rising return can catch the other arm. An orc with one hand hits less hard and one with neither hand can no longer slam or sweep.

For a neck cut, sweep through the gap between the jaw and shoulder. **Middle mouse** delivers a heavy overhead strike. Hitting the skull from above can kill without taking the head. **R** thrusts with the point. Thrusts and spear strikes can pierce an enemy but cannot sever a limb.

Against a spider, aim low across an individual leg to clip the foot. A higher stroke closer to the body takes more of that leg. Each swing can hit several enemies once each. The coloured trail shows where the blade has already travelled. A solid wall stops the swing and throws sparks at the point of contact.

Use **right mouse** with the katana or **Q** to guard. Starting a guard cancels your swing. Parry just before contact to stagger the attacker, then counter while they recover.

In Survival, orcs plant their feet and commit to the orange warning. For **SLAM**, sidestep the circle or jump before the blow lands after 0.75 seconds. For **SWEEP**, dash backwards with **S + F** or go prone with **Z** during the 0.58-second windup. Both attacks leave the orc open after impact.

## Controls

| Key | Action |
| --- | --- |
| Mouse | Aim over the shoulder |
| W A S D | Move relative to your facing direction |
| Shift / Space | Sprint / jump |
| Ctrl / Z | Hold to crouch / toggle prone |
| F | Dash in the direction of movement, or forward from rest |
| Q | Time a parry or hold a forward guard |
| 1 to 9, then 0 | Choose one of ten slots |
| [ / \ / ] | Draw Left Hip / Back / Right Hip holster (hold **Shift** to stow active item there) |
| Wheel | Cycle through occupied slots |
| Left / right / middle click | Use the selected ability's primary / secondary / third effect |
| E / G / L | Take nearby item (or hold **E** to pull distant item) / drop / toggle lock |
| R / X | Reload / drink one flask for 45 mana |
| Tab | Hold for controls and the multiplayer roster |
| B | Open or close the Nexus shop or Dungeon Shrine |
| C | Toggle first-person and third-person view |
| Esc | Pause solo, cancel a form, leave a multiplayer match or quit from a menu |
| M / Enter | From pause or the result screen, return to menu / resume or retry |

The game keeps moving under the controls overlay and shop. In multiplayer, losing focus releases your inputs and **Esc** returns you to the menu. If the host leaves, the room closes for everyone.

## Modes

| Mode | Objective | Multiplayer |
| --- | --- | --- |
| Duel | First to three round wins. After 90 seconds the player with more health wins that round. A tie awards neither side a point. | 2 players |
| Survival | Clear ten spiders and orcs in wave one. Each following wave adds five enemies. Surviving players recover up to 25 health between waves. | 2–8 allies, revived between waves |
| Sandbox | Try spells with replenishing mana. Slot 0 places, removes and cycles materials. | 2–8 allies |
| Battle Royale | Outlast seven other wizards. Stay inside the shrinking safe zone. Gold marks the centre on the radar. | 2–8 humans, with bots filling empty slots |
| Zombie Escape | Charge the first rune, break the two marked ice seals, defeat five zombies near the third rune and hold the exit. Follow the gold marker. You have three minutes. | 2–8 allies |
| Campaign, experimental | Defend the southern gate, shatter the two marked ice locks and reach the beacon. Defeat the Ember Regent. The arena keeps any damage between encounters. | 2–8 allies |
| Nexus 5v5, experimental | Advance behind your creeps. Destroy the opposing tower to expose the core, then destroy the core. After three minutes the side with more combined structure health wins. | 2–10 humans, alternating sides. Bots fill both teams to five. |
| Boss Hunt, experimental | Bring down the Hollow King before the last wizard falls. | 2–8 allies |
| Dungeon, experimental | Fight through procedural underground chambers, upgrade at the Shrine and descend through the northern gate for harder foes and deeper bosses. | 2–8 allies, revived on floor clear |
| Capture the Flag, experimental | Steal the enemy flag and return it to your base while your own flag is home. First to three captures wins (5 min + 1 min sudden-death OT). | 2–10 humans, alternating teams. Bots fill to 3v3, 4v4 or 5v5. |

In Nexus, nearby enemy defeats give gold and experience. A finishing blow earns a bonus. Each level gives 12 more maximum health and one spell point, up to level eight. Press **B** and use **1–5** to improve a spell, or **6–0** to buy an item. Fire gains damage, Shield pays less per impact, and the other spells cost less mana. Each spell has three upgrades. You keep your upgrades and gear through a six-second respawn.

### Boss Hunt

From the main menu, press **V**, then **3**. Press **Enter** to fight solo or **H** to host a team. The Hollow King has more health for each wizard in the party. You start with three mana flasks and 30 seconds of faster mana recovery.

Watch the King's hands and the gold bar under his health. Each attack gives you time to react.

- **Earthshatter** takes 2.6 seconds to wind up. Jump as the expanding wave reaches your feet or guard facing the King. Watch for stone falling off the pillars behind you.
- **Cinder Volley** targets each visible wizard in turn. Aim at the King and tap **Q** just before your fireball lands. At half health he can send a second volley.
- **Basalt Spires** marks the ground under your team. Dash clear of every marked circle before the stone erupts.
- **Reaping Claws** sweeps the space in front of him. Back away beyond ten metres and be ready to parry the stun bolts.

### Dungeon

From the main menu, press **V**, then **4**. Press **Enter** to delve solo or **H** to host a co-op party of 2–8 wizards.

- Each floor generates a distinct multi-elevation dungeon layout (**The Sunken Nave**, **The Shadow Gorge**, **The Spiral Pit**, **The Broken Catacombs**, **The Twin Aqueducts** and **The Shattered Keep**) with sunken halls, bridges, staircases and destructible obstacles. Deeper floors cycle through the **Sunken Crypt**, **Frozen Catacombs** (crystal frost hollows) and **Abyssal Keep** (deadly molten magma chasms) with larger enemy waves, tougher monsters, Dark Wizards and Arcane Obelisks.
- Every third floor leads to a boss chamber: **The Crypt Regent** on floors 3, 9, ... and **The Hollow Throne** (the Hollow King) on floors 6, 12, ...
- Defeating enemies shares experience and gold across living allies with a finishing-blow bonus. Press **B** to open the **Dungeon Shrine**: spend skill points (`1–5`) to upgrade spells, or spend gold (`6–0`) on flasks, armour, **Mend (+40 HP)** or Methuselah.
- Clearing all enemies on a floor revives fallen connected allies and unseals the glowing northern **Descent Gate**. Stand inside the circle to descend to the next floor with your gear, gold and upgrades intact.

### Capture the Flag

From the main menu, press **V**, then **5** (and **M** to switch between **Courtyard**, **The Vault** and **The Ministry**). Or open `?mode=ctf&arena=ministry` (or `vault`) in the browser, or launch with `--mode ctf --arena ministry`.

- Teams alternate seats across Blue and Red. Bots fill smaller rooms to at least **3v3** (4v4 for 7–8 humans, 5v5 for 9–10). Fallen wizards respawn at their base after 4.5 seconds while arena destruction persists for the entire match.
- Touch the opposing flag with clear line of sight to pick it up, and bring it back to your own pedestal while your flag is **HOME** to score. First to **3 captures** wins. Ties after 5 minutes enter 1 minute of sudden-death overtime.
- Press **G** while carrying to toss the flag forward (for example, to a teammate). **Blink** and **Flight** drop the flag. **Veil** cannot conceal a carrier. You can keep carrying through partial frost. A full freeze, **Wand Stun**, **Wand Disarm** or elimination knocks it loose. Teammates return a dropped flag on touch. Untouched flags return after 15 seconds. If a flag drops on a Vault or Ministry bridge or gallery that collapses, it falls into the hall below.

### The Ministry

A **95 m × 95 m × 16 m** sculpted, non-rectangular **9-wing** two-storey wizard palace. Choose **Ministry** in the browser (`?arena=ministry`), press **M** in the desktop menu, or launch with `--arena ministry`.

- **Ground floor:** Central **Octagonal Rotunda** with a 9 m golden Fountain and diagonal archways, **West Wizengamot Courtroom** (accused's duel pit, tiered benches, judge's rostrum), **East Department of Mysteries** (circular Time-Room with spinning celestial astrolabe and prophecy rack corridors), **NW Ministerial Office Labyrinth** (enclosed Audit Chamber and filing maze), **SW Auror Detention Vaults** (fortified holding cellblock), **NE Grand Arcane Library** (herringbone wooden bookshelf maze), **SE Crystal Conservatory** (winding turquoise canal, ice crystal sculptures and open cloisters), and **Twin Sanctum Gatehouses** flanked by guard rooms and **16 towering emerald Floo fireplaces**.
- **Upper floor:** **Eight** staircases (4 inner, 4 outer) climb to an octagonal ring, **two windowed Sky-Viaducts**, curved Courtroom & Mysteries galleries with Judge's and Observatory balconies, an enclosed NW Executive Suite, crenellated SW Warden's Bastion, NE Restricted Library Loft, and SE Hanging Garden Terrace — carried by **16 independently collapsible load-bearing pillars**.

## Builds and spells

| Slot | Ember | Tempest | Weaver |
| --- | --- | --- | --- |
| 1 | Fire | Fire | Fire |
| 2 | Shield | Shield | Shield |
| 3 | Blink | Blink | Blink |
| 4 | Frost | Flight | Lasso |
| 5 | Gravity | Veil | Gravity |
| 6 | Wand | Wand | Wand |
| 7 | Pulse | Arc | Replay |
| 8 | Katana | Katana | Methuselah |

Slots 9 and 0 start empty except for the bound Sandbox tool in slot 0. Spells stay bound. Items can be locked against dropping and disarming. A dropped item retains its ammunition and cooldowns. Wearables equip when collected. A second body garment leaves the old one on the ground.

| Spell | Left click | Right click | Middle click |
| --- | --- | --- | --- |
| Fire | Tap or hold and release Firebolt, 14–32 mana | Hold for a short flame jet | |
| Shield | Hold for a frontal shield | Hold for all-around protection at higher cost | |
| Blink | Move up to 12.5 metres in sight | | |
| Frost | Tap for a 14-mana ice bolt. Hold for a freezing jet. | Melt frost or ice on terrain for 5 mana | |
| Flight | Fly toward your aim | Descend | |
| Veil | Hold to become invisible. Faster motion costs more. | | |
| Gravity | Hold to pull debris, equipment, body parts, ice shards or cover | Throw what you hold | Reverse its gravity |
| Lasso | Hold to attach and reel in | Hold while attached to give slack | Bind the endpoint to a second target. Tap again while detached to cut the link. |

Firebolt reaches full charge in 1.5 seconds. Direct damage rises from 35 to 85 before armour and upgrades. The blast radius grows from 2 to almost 6 metres. Charge is limited by available mana, which you spend on release. Guarding, changing slots or switching to the flame jet cancels the charge. A reflected bolt keeps its power.

**Ember’s Frost** builds up with each hit. Tap **left mouse** for a bolt, or keep holding to follow it with a jet out to 12 metres. Bolts recharge in about 0.37 seconds. Each bolt adds 36% frost. Three quick hits freeze a target. You can dodge, block or reflect the shots.

With Frost equipped, **SHATTER** appears above a frozen enemy wizard. Release the jet and tap again to land the killing bolt. The spray alone can freeze a target. It cannot deliver the finishing hit. If a different non-fire attack kills a frozen wizard, the body breaks on the first wall or floor it hits.

Watch the blue bar under a target’s health or the frost meter below your mana. Movement slows at 25%, and at 50% spells take longer to charge and recover. At 100% you freeze in place for up to two seconds. You can look around, but you can’t move, cast or guard. Frost fades between attacks. After thawing you have about one second of protection from refreezing.

Fire clears frost and breaks a full freeze immediately. Shoot an iced teammate with Firebolt or the flame jet to rescue them safely. Enemy fire still deals damage.

Keep spraying a pool to spread and thicken a walkable sheet of ice. On paving, a slippery patch grows into a breakable ridge. Repeated hits make timber brittle and crack stone. Use **right mouse** with Frost to melt an icy surface, or let it thaw over time.

Aim at exposed paving to blast out an uneven crater. A full charge can dig 90 cm deep. You can walk down the scorched steps, fight in the hollow and climb back out. Grenades also chip the ground. Only newly broken paving throws up fresh stones. The ground resets with the arena.

When using Gravity, wait for the object to reach you before throwing it past a nearby opponent, or whip it sideways and release left click to fling it with its current momentum (fast releases deal impact damage too). Cover can stop the pull. Changing the direction of a moving object costs more mana than pushing it along its current path.

**Catch and throw.** With Gravity equipped (slot **5** for Ember and Weaver), aim at a loose part or a big ice shard until **GRAB** appears. Hold **left mouse** to catch it, aim at a rival, then tap **right mouse** while still holding left. You can also catch a moving piece with **T** on the wand, swing it and press **T** again to release. Block a throw with **Q**.

Fresh pieces bounce harmlessly. A deliberate throw or fast release can hurt one enemy. The heavier and faster the piece, the more damage it does. A held piece stays with you through its former owner’s respawn. Switching spells drops it. Each round starts with a clear arena.

For a persistent lasso link, aim at a loose object while reeling, then point at another loose object or a wall and press middle mouse. A destroyed or collected anchor breaks the link.

## Items and terrain

Most modes have two mirrored supply rows behind the starting duel positions. A nearby pickup shows its name and the **E** prompt. In Nexus you buy supplies from the shop.

| Item | Primary | Secondary | Third |
| --- | --- | --- | --- |
| Wand | Fast arcane bolt (`--wand`) | Flick block/reflect (hold to guard) | Stun bolt (`R` disarm, `T` levitate) |
| Pulse | Hold for rapid fire | Explosive orb | |
| Replay | Fire and record a position | Fire at the recorded position | |
| Arc | Repeated hits build charge until detonation | | |
| Katana | Alternating cuts | Block or parry | Overhead cut (`R` to thrust) |
| Methuselah | Wide cut | Sea of flames, 30-second cooldown | Thrust (`R` / MMB) |
| Bow | Hold to draw and release to cast | | |
| Crossbow | Fire wound bolt (`--crossbow`) | Hold to wind the crank to full tension | |
| Spear / Grenade | Thrust / throw | | |

Helmets reduce damage by 10% and armour by 22%. The Stillcloak conceals you while stationary. Mana tonics improve recovery for ten seconds. Ordinary flasks are stored until you press X.

Fire spreads along touching wood. A flame jet or a blast can also drive hot air across a gap and set wood alight downwind. Aim Frost at the burning wood to cool nearby air and put out exposed flames. The chilled wood resists ignition for about two seconds. A solid wall shields the fire from Frost.

Stone resists heat and needs more mana to move. Liquid pools slow movement and frozen pools become solid. Remove enough supports to collapse a bridge or watch house. Fast chunks of stone can smash through another support. The outer wall and underlying floor bound the arena.

Flying rubble can hurt anyone, including the caster and nearby allies. Large, fast pieces hit harder and can knock you back. Face an incoming chunk and hold **Q**, or select **2** and hold **right mouse** for a dome if the building is falling around you. Hits cost mana. Once the dust settles, use Gravity to grab a loose piece and throw it back.

## Multiplayer

### Browser rooms

1. Open the WizardWars page on your network. If you have an invite link, open it directly and skip the other steps.
2. Choose a mode and set **Max players**, including yourself. **Player settings** lets you choose a wizard name and loadout.
3. For a solo game, set **Max players** to **1** and select **Play solo**. All modes support solo play. In Duel you face a bot.
4. To invite friends, choose a larger maximum, select **Create Server**, then **Copy Link**. Share the link and keep the room open. You can select **Start solo** while alone or **Start match** once everyone in the room has loaded. A full room starts automatically.

You can move with **WASD** as soon as you enter the arena. Click the arena to aim with the mouse. **Left click** casts, **right click** uses the alternate ability, **1–0** selects a slot and **Q** guards or parries. Hold **Tab** for the roster. **Esc** releases the mouse so you can open the match menu. If mouse capture is unavailable, drag to aim or use the arrow keys to turn. On a phone, turn it sideways and use the stick, swipe to aim, then tap **Cast** or a spell slot.

Friends can join before a match starts or between matches. Starting early keeps the same link and maximum for the next match. Leaving a duel forfeits it. Use **Play again** for a rematch. If the lobby stays empty for one minute, the link expires.

The [private hosting instructions](readme.md#run-a-private-room-service) explain how to start a room service.

### Native multiplayer

Use the same game version and mods on a trusted LAN or private network. You need a direct TCP connection to the host. The default port is **42420**. These rooms have no password, encryption, public matchmaking or automatic reconnect.

### Start a room

1. Choose a mode and spell build. Press **H** or click **Host**.
2. Press **L** to fill in a LAN address. Press it again to cycle through interfaces. Pick an IPv4 address the other players can reach. Leave the address blank for two copies on the same computer.
3. Set the total number of humans, including yourself, with **Left / Right** or the minus and plus buttons. **Tab** cycles through address, port and your optional wizard name. **Delete** clears a field.
4. Press **Enter** and share the displayed address and port. The game starts when the room fills. With at least two people, press **Enter** to start early. Everyone must join before the match starts.

### Join a room

Choose your spell build and press **J** or click **Join**. Enter the host's address, press **Tab** to change the port or add your name, then press **Enter**. Leave the address and port blank for a local room on the default port. The host chooses the map, game mode and starting slot. **Esc** cancels the connection. A waiting room times out after two minutes.

Wizard names can contain up to eight letters A–Z or digits. Your name appears in the lobby, on the roster and above your wizard when visible. Your player number distinguishes you even if someone picks the same name.

Your player number appears under the radar. The time next to it measures how long the host takes to acknowledge your controls. Hold **Tab** for player numbers, names, builds, status and kills. Allies are cyan and rivals are red. In Nexus, odd player numbers form one team and even numbers form the other.

A disconnect forfeits a duel. In Battle Royale and Nexus a bot takes over the missing wizard. Other modes continue with the remaining players. A fallen ally can still revive at the next checkpoint if they stay connected. A disconnected player must wait for a new match.

### Command line

These examples use the packaged launcher. Substitute `./run.sh` in a source checkout. Replace the sample address with the host's address.

```sh
# Play as one of four humans in Battle Royale
./play --host 192.168.1.40 --mode royale --players 4 --build ember --name Solar

# Host a six-wizard Boss Hunt
./play --host 192.168.1.40 --mode boss --players 6

# Host a four-wizard Dungeon crawl
./play --host 192.168.1.40 --mode dungeon --players 4

# Play in first-person view, or stereo VR (auto OpenXR with side-by-side fallback)
./play --mode dungeon --fps
./play --mode survival --crossbow
./play --mode duel --wand
./play --mode dungeon --vr --ipd 64
./play --mode survival --vr-sbs
./play --mode duel --vr-openxr

# Run on each other computer, choosing any build
./play --join 192.168.1.40 --build tempest --name Lumen7
```

In OpenXR VR, 6DoF controllers aim your spells and weapons directly (triggers fire/alt-cast, left grip blocks, hold right grip while aiming at a dropped item to pull it to your hand or sprint when clear, sticks move and snap/smooth turn). If your headset supports `XR_EXT_hand_tracking`, bare hands render with articulated fingers and use pinch gestures: index pinch casts/alt-casts, middle pinch jumps (left) or cycles slots (right), ring pinch dashes (left) or drinks a flask (right), left closed fist holds your shield guard, and right closed fist while aiming at a dropped item telekinetically pulls it into your hand. You can also reach over your shoulder (Back holster, **B**) or down to your **Left Hip** (**L**) and **Right Hip** (**R**) — squeeze or release inside a glowing holster zone to draw, stow, or rearrange your gear on your body. With both hands tracked, **Crossbow** requires reaching your left hand to the brass side crank, squeezing/pinching and physically cranking until **WOUND** before firing with the right trigger (and holding the foregrip for two-handed aim), while **Bow** lets you pinch/grip near the riser and physically pull your hands apart to draw and release an arrow.

In OpenXR, **Katana**, **Methuselah** and **Spear** follow your right hand in solo and multiplayer games. Start just outside the arm, turn the glowing edge into the stroke and follow through across the forearm. Stop short and you can leave a groove in the bracer. Roll your wrist for the return so the edge leads again. The flat and spine give a dull hit. Holding the blade sideways across your chest guards and can parry. Jab forward to impale, then pull the sword back to rip it free. Blades can also carve wood, ice and stone.

In multiplayer the host checks the tracked poses and resolves contact for everyone. Losing tracking breaks the stroke. When your hand reappears, start a new swing. Use the same game build on the host and all clients.

For a dedicated server, all seats belong to clients. The server runs without a window or sound and opens a fresh room after each match. The default room size is two. A dedicated room starts only when all requested seats fill.

```sh
./play --server 192.168.1.40 --mode survival --players 3 --port 42421
./play --join 192.168.1.40 --port 42421 --build weaver
```

Add `--once` to exit after one match. Press **Ctrl+C** in the server terminal to stop it.

## Gameplay recording and replay

WizardWars uses the Flexscript engine's portable `FXRP` v1 replay format to record matches in solo, VR, and multiplayer (host, guest, or dedicated server). Every tick captures player commands, optional tracked hand poses, disconnects, and periodic checksums to detect any desync.

```sh
# Record a match to a replay file
./play --mode duel --wand --record match.wwr

# Play back a recorded match (optionally jump to tick N or start in god/overhead camera)
./play --replay match.wwr
./play --replay match.wwr --replay-cam god --ticks 180
./play --replay match.wwr --replay-cam overhead
```

### Replay controls

| Key / Input | Action |
| --- | --- |
| Space | Play / pause (restarts from tick 0 if at the end) |
| `,` / `.` | Step backward / forward one simulation tick (auto-pauses) |
| `[` / `]` | Decrease / increase speed (`0.1x`, `0.25x`, `0.5x`, `1x`, `2x`, `4x`, `8x`) |
| Left / Right | Seek backward / forward 5 s (hold **Shift** for 15 s) |
| Home / End | Jump to start / end of replay |
| Timeline bar | Click or drag to scrub; click buttons to play, step, change speed, or switch camera |
| G | God view (detached 6DoF free-fly camera, works even while paused) |
| O | Overhead tactical view. Scroll to zoom. In The Vault, automatically follow the fight between floors. |
| L in overhead view | Switch between the hall and the upper gallery in The Vault. Press **O** to resume automatic switching. |
| `1`–`0` / Tab / N | Follow wizard seat (player perspective) |
| C | Toggle 1st/3rd person while in player view, or return from God/Overhead |
| W A S D, E / Q (or Ctrl), Shift | Fly in God view (or pan Overhead view); hold **RMB** and drag to look in God view |
| F | Re-center God view on watched wizard / reset Overhead pan |
| H | Show / hide replay HUD bar |
| Esc | Exit replay |
