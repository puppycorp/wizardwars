# WizardWars player guide

On x86-64 Linux, run `./play` in the extracted game folder. You need glibc, SDL2 and an OpenGL 4.5 driver. If you have the source tree, run `./build.sh run` instead.

Use **Up / Down** to choose a mode and **Tab** or **Left / Right** to choose a build. **Enter** starts a local game. You can also click the menu. **V** switches between the main and experimental modes.

## Your first duel

Start with Ember. The red wizard is your opponent. A fireball travels across the opening gap in about 0.7 seconds. Face the incoming spell and tap **Q** just before it arrives. The first ten ticks of a successful parry redirect a projectile along your aim. If you press too early, keep holding Q to absorb a frontal hit using mana. A gold ring marks the parry window. Blue marks a sustained guard.

Cast with the left mouse button, use **F** to dash sideways and **3** then left click to blink toward a visible position. Press **X** to drink a mana flask. To practice freely, choose Sandbox.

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
| Wheel | Cycle through occupied slots |
| Left / right / middle click | Use the selected ability's primary / secondary / third effect |
| E / G / L | Take nearby item / drop active item / toggle its lock |
| R / X | Reload / drink one flask for 45 mana |
| Tab | Hold for controls during a match |
| B | Open or close the Nexus shop |
| Esc | Pause solo, cancel a form, leave a LAN match or quit from a menu |
| M / Enter | From pause or the result screen, return to menu / resume or retry |

The game keeps moving under the controls overlay and shop. In a LAN game, losing focus releases your inputs. Esc during live LAN play disconnects both players. After a LAN match, Enter goes to the menu.

## Modes

| Mode | Objective | Second human |
| --- | --- | --- |
| Duel | First to three round wins. After 90 seconds the player with more health wins that round. A tie awards neither side a point. | Opponent |
| Survival | Clear ten spiders and trolls in wave one. Each following wave adds five enemies. Surviving players recover up to 25 health between waves. | Ally, revived between waves |
| Sandbox | Try spells with replenishing mana. Slot 0 places, removes and cycles materials. | Ally |
| Battle Royale | Outlast seven other wizards. Stay inside the shrinking safe zone. Gold marks the centre on the radar. | Rival among the eight |
| Zombie Escape | Charge the first rune, break the two marked ice seals, defeat five zombies near the third rune and hold the exit. Follow the gold marker. You have three minutes. | Ally |
| Campaign, experimental | Defend the southern gate, shatter the two marked ice locks and reach the beacon. Defeat the Ember Regent. The arena keeps any damage between encounters. | Ally |
| Nexus 5v5, experimental | Advance behind your creeps. Destroy the opposing tower to expose the core, then destroy the core. After three minutes the side with more combined structure health wins. | Rival, with eight bots |

In Nexus, nearby enemy defeats give gold and experience. A finishing blow earns a bonus. Each level gives 12 more maximum health and one spell point, up to level eight. Press **B** and use **1–5** to improve a spell, or **6–0** to buy an item. Fire gains damage, Shield pays less per impact, and the other spells cost less mana. Each spell has three upgrades. You keep your upgrades and gear through a six-second respawn.

## Builds and spells

| Slot | Ember | Tempest | Weaver |
| --- | --- | --- | --- |
| 1 | Fire | Fire | Fire |
| 2 | Shield | Shield | Shield |
| 3 | Blink | Blink | Blink |
| 4 | Frost | Flight | Lasso |
| 5 | Gravity | Veil | Gravity |
| 6 | Staff | Staff | Staff |
| 7 | Pulse | Arc | Replay |
| 8 | Katana | Katana | Methuselah |

Slots 9 and 0 start empty except for the bound Sandbox tool in slot 0. Spells stay bound. Items can be locked against dropping and disarming. A dropped item retains its ammunition and cooldowns. Wearables equip when collected. A second body garment leaves the old one on the ground.

| Spell | Left click | Right click | Middle click |
| --- | --- | --- | --- |
| Fire | Fireball, 14 mana | Hold for a short flame jet | |
| Shield | Hold for a frontal shield | Hold for all-around protection at higher cost | |
| Blink | Move up to 12.5 metres in sight | | |
| Frost | Freeze water or raise an ice block | Melt ice into water | |
| Flight | Fly toward your aim | Descend | |
| Veil | Hold to become invisible. Faster motion costs more. | | |
| Gravity | Hold to pull debris, pickups or a piece of cover | Throw what you hold | Reverse its gravity |
| Lasso | Hold to attach and reel in | Hold while attached to give slack | Bind the endpoint to a second target. Tap again while detached to cut the link. |

When using Gravity, wait for the object to reach you before throwing it past a nearby opponent. Cover can stop the pull. Changing the direction of a moving object costs more mana than pushing it along its current path.

For a persistent lasso link, aim at a loose object while reeling, then point at another loose object or a wall and press middle mouse. A destroyed or collected anchor breaks the link.

## Items and terrain

Most modes have two mirrored supply rows behind the starting duel positions. A nearby pickup shows its name and the **E** prompt. In Nexus you buy supplies from the shop.

| Item | Primary | Secondary | Third |
| --- | --- | --- | --- |
| Staff | Stun | Block | Disarm |
| Pulse | Hold for rapid fire | Explosive orb | |
| Replay | Fire and record a position | Fire at the recorded position | |
| Arc | Repeated hits build charge until detonation | | |
| Katana | Quick slash | Block | Heavy slash |
| Methuselah | Slash | Sea of flames, 30-second cooldown | |
| Gravity gun | Grab | Throw | Reverse gravity |
| Bow | Hold to draw and release to cast | | |
| Spear / Grenade | Thrust / throw | | |

Helmets reduce damage by 10% and armour by 22%. The Stillcloak conceals you while stationary. Mana tonics improve recovery for ten seconds. Ordinary flasks are stored until you press X.

Wood catches fire and can spread it to touching wood. Stone resists heat and needs more mana to move. Liquid pools slow movement and frozen pools become solid. Remove enough supports to collapse a bridge or watch house. Burning timber, falling debris and thrown fragments can hurt players. The outer wall and underlying floor bound the arena.

## Two-player LAN

Use the same game build and mods on a trusted network. The host chooses the game mode and each player chooses a build. Press **H** on the host, type that computer's LAN IPv4 address and press **Enter**. Press **J** on the other computer, enter the same address and press **Enter**. Hosting waits up to two minutes. Leaving both forms empty connects two copies on the same machine.

The menu uses TCP port 42420. To choose another port, pass matching options to the two launchers. Replace the example address with the host's address.

```sh
./play --host 192.168.1.40 --port 42421 --mode duel --build ember
./play --join 192.168.1.40 --port 42421 --build tempest
```

The connection exchanges inputs every tick. Latency affects both players. A disconnect ends the match. There is no public matchmaking, authentication, anti-cheat, reconnect or persistent account progression.
