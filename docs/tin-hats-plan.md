# Tin Hats — Development Plan

**Version:** 0.5 (phase 0 complete; phases 1 and 2 built, awaiting play test)
**Date:** 10 December 2026
**Companion to:** `tin-hats-blueprint.md` (feature catalogue v1.1)

## 1. What this plan does

The blueprint lists everything Tin Hats could become: 16 classes, 80 weapons, 18 support units, 14 modes. Built in that order it would never ship. This plan cuts a path through it:

1. Prove the game is fun with the smallest possible playable match.
2. Prove LAN play works on real laptops before adding content.
3. Ship a small, complete 1.0, then grow toward the blueprint in updates.

Each phase ends with a test you can run yourself. A phase is finished when the test passes, not when the features are written.

No dates are given. The phases are in order, and each one is sized so that it ends in something you can install and play.

## 2. Decisions taken before any code

The blueprint left 13 decisions open. Five of them shape everything else. All five were confirmed on 10 December 2026.

| # | Decision | Confirmed answer | Why |
|---|---|---|---|
| 1 | Movement model | Same as WarFriends. Cover-slot movement for 1.0: each player stays on their own side and moves between fixed cover positions, aiming freely | It is the WarFriends feel you started from, and it removes the hardest parts of a free-roaming 3D shooter (pathfinding for every bot, collision, movement netcode) |
| 2 | Camera and aiming | Same as WarFriends. Third-person camera behind your soldier, mouse or right stick to aim, pop out of cover to fire | Follows directly from decision 1 |
| 3 | Vehicles, aircraft, robots | Summoned by the player, controlled by AI; not driven by players | Driving and flying are each a separate game's worth of work |
| 4 | Network model | The host runs the match and decides all hits; other players send only their inputs | Simplest model that prevents cheating by a modified client |
| 5 | Progression in LAN matches | LAN matches use equal equipment by default; unlocks from offline play apply only when the host allows it | Local save files can be edited, so unlocks cannot be trusted in competitive play |

Free 3D movement can still come later as a separate mode.

Carried over from the blueprint: Godot with GDScript (version 4.7, which is what is installed on the development laptop, in place of the 4.5 first proposed), ENet over UDP, UDP broadcast for finding matches, local save files, Apache-2.0 licence, repo `quietbytehq/tin-hats`.

## 3. Phases

### Phase 0 — Setup

- [x] Record the five decisions above in the blueprint.
- [x] Create the Godot project in this folder with a fixed layout (`scenes/`, `scripts/`, `assets/`, `docs/`).
- [x] Add the licence, a NOTICE file for third-party assets, and a README.
- [x] Set up the GitHub Actions workflow used by Nudge (AppImage, .deb, snap). Linux only for now.
- [x] Create the `quietbytehq/tin-hats` repository and push. First CI run passed on 10 December 2026.
- [x] Register the `tin-hats` snap name.

**Done when:** an empty window titled Tin Hats builds through CI and installs on your laptop.

### Phase 1 — Combat slice (offline, no AI)

- [x] One grey-box battlefield with cover slots on both sides.
- [x] One soldier with placeholder model and animations: idle in cover, pop out, fire, hit, fall. Built from primitive shapes and posed in code; there is no reload animation yet.
- [x] Three weapon types: rifle (Raptor), machine gun (Rhino), sniper (Eagle).
- [x] Separate health and armour meters, destructible cover.
- [x] Static and moving practice targets.

Added beyond the list, to give ducking and armour a purpose: two scripted practice guns that warn and then fire at the player, supply crates that restore health, armour and cover, a far gong for the sniper rifle, scoring with a saved best, and placeholder sounds.

Built on 10 December 2026 as version 0.0.2. The combat rules pass 45 automated checks. The feel of the shooting has not been judged yet; that is the test below.

**Done when:** shooting targets from cover is enjoyable for five minutes with keyboard and mouse, and with a gamepad.

### Phase 2 — A full match against the computer

- [x] Command Energy that regenerates during the match.
- [x] Two deployable AI troop types (Assault Infantry, Defender) that advance, use cover and shoot.
- [x] An enemy commander who deploys troops and fires back.
- [x] Win and lose conditions, match timer, results screen.
- [x] Three AI difficulty levels (Recruit, Normal, Veteran).

Built on 10 December 2026 as version 0.0.3. Design choices made while building, all open to change:

- Troops are deployed into one of three lanes, chosen by where the player is aiming.
- Infantry hold their side's forward cover, then push past the centre line once no enemy troop is left in their lane. Defenders never push.
- Troops that have pushed get half of their fire round a commander's sandbags. This is what makes clearing a lane worth doing.
- Fire between computer-controlled soldiers is decided by rule (range, exposure, cover), not by simulated bullets. Only the player's shots are traced through the scene.
- Commanders have 900 health and 200 armour in a duel, against 100 and 60 in the training ground.

The numbers were tuned against a scripted stand-in player (`tools/balance.gd`), which is sharper than most people: about 70% accuracy and a 0.35 second reaction. Against it, Recruit barely scratched the stand-in, Normal took about 30% of its health, and Veteran took most of it and won one match in four. No person has played a duel yet.

**Done when:** you can play a complete Commander Duel against the computer, and Normal difficulty wins some matches against you.

### Phase 3 — LAN play

- Host and join screens, automatic discovery, direct IP entry.
- Host-run match for two players, with bots as the troops.
- Clean handling of a player dropping out.
- On-screen frame rate and latency readout.
- Tests on real hardware: two laptops over Wi-Fi, then over cable.

**Done when:** two laptops complete ten matches in a row over Wi-Fi with no freeze, no disagreement about who won, and a steady frame rate on the weaker machine.

**Milestone: Prototype 0.1.** This matches the prototype scope in the blueprint (2 soldiers, 1 battlefield, 3 weapons, 2 AI troop types, 2 LAN players). Publish it as a pre-release and collect feedback before going further. If the game is not fun here, more content will not fix it; change the design first.

### Phase 4 — The loop that keeps people playing

- Battle Points earned from matches; a first pass at prices.
- Armoury screen: preview, compare, buy, equip.
- Local save file with automatic backup.
- First five ranks and what they unlock.
- A simple headquarters menu (static scene, not yet animated).
- Equal-equipment toggle for LAN hosts.

**Done when:** after an evening of play you have earned and bought at least two weapons, and the save survives a restart and a forced crash.

### Phase 5 — Content for 1.0

- Classes: grow from 2 to 6 (add Heavy Gunner, Sniper, Combat Medic, Grenadier).
- Weapons: 3 per class, 18 in total.
- Maps: 3 finished battlefields (Desert Storm, Urban Conflict, Frozen Fortress).
- Support units: 3 summoned units (combat drone, battle tank, attack helicopter).
- Command Abilities: 4 (Field Recovery, Rapid Reload, Radar Sweep, Air Support).
- Modes: Commander Duel, 2v2 Team Deathmatch with bots filling empty seats, Survival, Training Ground.
- Final soldier models: one modular body, swappable helmets and uniforms, Green and Blue colour sets.

**Done when:** four players on a LAN finish a 2v2 on every map, and every class has a clear reason to be picked.

### Phase 6 — Polish and release 1.0

- Sound: weapons, impacts, voices, announcer, one music track per map.
- Graphics presets for low-end laptops; colour-blind option for Green and Blue.
- Gamepad support throughout the menus.
- Text chat, password-protected rooms, spectator seat.
- Store listing, screenshots, page on the QuietByte site.
- Release through CI: AppImage, .deb, snap.

**Done when:** a stranger can install the snap, start a match against the computer, and host a LAN game without reading instructions.

### After 1.0 — Updates toward the full blueprint

Suggested order, one theme per update:

1. More classes and weapons (toward 16 and 80).
2. More maps and the Domination and Capture the Flag modes.
3. Larger teams (4v4, then 8v8) once performance is measured.
4. Remaining support units and Command Abilities.
5. Optional dedicated server, rejoin after disconnect, local leaderboard.
6. Animated headquarters, campaign missions, assignments.
7. Player-driven vehicles and free 3D movement, if still wanted.
8. Map editor, mod support, replays, tournament brackets.

## 4. Scope at a glance

| | Prototype 0.1 | Release 1.0 | Full blueprint |
|---|---:|---:|---:|
| Soldier classes | 2 | 6 | 16 |
| Weapons | 3 | 18 | 80+ |
| Battlefields | 1 | 3 | 8+ |
| Support units | 0 | 3 | 18+ |
| Command Abilities | 0 | 4 | 12+ |
| Game modes | 1 | 4 | 14 |
| LAN players | 2 | 4 | to be measured |
| Ranks | 0 | 5 | 14 |

## 5. Art and audio

**Models.** Phases 1 to 4 use free placeholder models under a CC0 licence (packs such as Kenney or Quaternius). Final soldiers arrive in phase 5 as one modular body with shared animations, as the blueprint advises. Helmets carry the faction colour and are the game's visual signature.

**Audio.** Placeholder sounds until phase 6. Then, generated with ElevenLabs and used sparingly:

| Asset | Rough quantity for 1.0 |
|---|---|
| Announcer lines | about 30 |
| Soldier voice lines | about 10 per class, 6 classes |
| Sound effects (weapons, impacts, vehicles, interface) | about 60 |
| Music | menu theme plus one track per map |

Voice lines are written and approved as text first, then generated once, so no credits are spent on lines that get cut.

**Brought forward (10 December 2026, version 0.0.4).** At Faisal's request the first art and sound pass was done straight after phase 2, ahead of LAN play. The soldiers, weapons and scenery now come from the Quaternius Toon Shooter Game Kit (CC0), and 22 sound effects were generated with ElevenLabs on the Starter account (about 200 credits).

**Music is on hold.** The Starter plan's Eleven Music terms do not allow use in games; the Pro plan's do. Music waits for the Pro account's credits, or uses CC0 tracks.

**Still to check:** whether the ElevenLabs sound-effects licence covers shipping the files inside an open-source repository that others may redistribute. The paid plans include a commercial licence, but that specific point has not been confirmed.

## 6. Main risks

| Risk | What reduces it |
|---|---|
| Scope grows back toward the full blueprint before anything ships | The table in section 4 is the contract for each milestone; new ideas go to the post-1.0 list |
| LAN play feels laggy or disagrees between machines | Phase 3 comes before content, and is tested on real laptops over Wi-Fi |
| Bots are expensive to run on ordinary laptops | Cover-slot movement keeps bot logic simple; bot counts are raised only after measuring |
| Volume of art and animation | One modular soldier, shared animations, colour swaps for factions |
| The name is taken somewhere unchecked | Register the snap name and create the repo in phase 0 |
| The core loop is not fun | Prototype 0.1 exists to find this out early |

## 7. Next steps

1. Play-test phases 1 and 2 with keyboard and mouse, and with a gamepad; adjust until each passes its test.
2. Before the first tagged release, add the `SNAPCRAFT_STORE_CREDENTIALS` secret to the repository.
