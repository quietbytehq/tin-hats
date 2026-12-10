# Tin Hats — Linux LAN Tactical Shooter: Game Master Blueprint

**Version:** 1.2 — Feature catalogue / pre-production  
**Project:** Tin Hats (QuietByte)  
**Target platform:** Linux  
**Connectivity:** Offline single-player and local-area-network multiplayer  
**Status:** Proposed features; workflows and implementation architecture to be decided later.

## Project vision

An original WarFriends-inspired game combining third-person tactical shooting, army management, military progression and real-time strategy. Two visually distinct but mechanically balanced factions compete using customizable soldiers, AI squads, ground vehicles, aircraft, drones, robots and command abilities. Everything is obtainable through gameplay; no mandatory accounts, subscriptions or internet servers.

The original WarFriends inspiration includes four fundamental troop categories: Defenders, Rushers, Shooters and Explosives. The following design expands those concepts into an original military universe. This document is a feature catalogue, not a commitment to implement every feature in the first release.

### Contents

1. [Two military factions](#1-two-military-factions)
2. [Soldier classes and roles](#2-soldier-classes-and-roles)
3. [Weapon inventory](#3-weapon-inventory--80-weapons-minimum)
4. [Armour and protection](#4-armour-and-protection-system)
5. [Uniforms and customization](#5-uniforms-and-character-customization)
6. [Military support units](#6-military-support-units)
7. [Game economy](#7-game-economy)
8. [Military rank and progression](#8-military-rank-and-progression)
9. [Battlefields and maps](#9-battlefields-and-maps)
10. [Battlefield layout](#10-battlefield-layout)
11. [Game modes](#11-game-modes)
12. [Special abilities and tactical cards](#12-special-abilities-and-tactical-cards)
13. [Artificial intelligence](#13-artificial-intelligence)
14. [Military headquarters and main menu](#14-military-headquarters-and-main-menu)
15. [LAN multiplayer](#15-lan-multiplayer-features)
16. [Additional features](#16-additional-features)
17. [Proposed complete game size](#17-proposed-complete-game-size)
18. [Original game identity](#18-original-game-identity)
19. [Open decisions](#19-important-decisions-for-later)

---

## 1. Two military factions

| Attribute | GREEN FORCE | BLUE FORCE |
|---|---|---|
| Primary colour | Olive green | Royal blue |
| Secondary colours | Black, forest camouflage | Grey, urban camouflage |
| Uniforms | Green faction variants | Blue faction variants |
| Vehicles | Green faction liveries | Blue faction liveries |
| Identification | Green flags, insignias and base design | Blue flags, insignias and base design |

Both factions have identical capabilities, roles, equipment availability, purchase prices and progression rules. Neither side should have an inherent gameplay advantage. Player skill, equipment choices, army composition and strategy determine the outcome.

**Visual direction:** Stylized, cartoon-like 3D military characters and equipment, with strong silhouettes and clearly identifiable faction markings.

## 2. Soldier classes and roles

Expand the four original WarFriends troop categories into 16 specialized roles. Every role should be available to both factions and should be playable by humans or deployable as an AI-controlled soldier.

| ID | Soldier class | Specialization |
|---|---|---|
| 01 | Assault Infantry | Standard combat soldier; balanced speed, health and firepower. |
| 02 | Heavy Gunner | High firepower, large ammunition capacity and heavy protection. |
| 03 | Sniper | Long-range precision specialist with camouflage equipment. |
| 04 | Rusher | Fast-moving, close-range combat specialist. |
| 05 | Defender | Shield-carrying soldier who protects teammates and commanders. |
| 06 | Grenadier | Area-damage specialist with explosive game equipment. |
| 07 | Combat Medic | Heals injured soldiers and revives fallen teammates. |
| 08 | Engineer | Repairs vehicles, robots, shields and defensive structures. |
| 09 | Special Forces | Elite soldier with temporary concealment and advanced equipment. |
| 10 | Anti-Tank Specialist | Specialized in defeating heavily armoured game units. |
| 11 | Recon Scout | Reveals hidden enemies. |
| 12 | Drone Operator | Controls aerial robotic units. |
| 13 | Flame Trooper | Short-range area damage. |
| 14 | Electronic Warfare | Disrupts enemy electronics. |
| 15 | Paratrooper | Airborne reinforcement. |
| 16 | Field Commander | Coordinates troops and support. |

These are proposed original roles, including an expansion beyond WarFriends. Each class should have distinctive abilities, animations, visual silhouettes, uniforms and equipment.

## 3. Weapon inventory — 80 weapons minimum

Each soldier class should have at least five purchasable weapon options, using fictional names and distinct game statistics. Both factions share the same functional weapon catalogue.

| Soldier role | Weapon 1 | Weapon 2 | Weapon 3 | Weapon 4 | Weapon 5 |
|---|---|---|---|---|---|
| Assault Infantry | Raptor | Viper | Falcon | Striker | Titan |
| Heavy Gunner | Rhino | Hammer | Mammoth | Cyclone | Havoc |
| Sniper | Eagle | Phantom | Spectre | Longshot | Reaper |
| Rusher | Blitz | Cobra | Sting | Fury | Thunder |
| Defender | Guardian | Sentinel | Bulldog | Bastion | Protector |
| Grenadier | Bomber | Blast | Meteor | Volcano | Inferno |
| Combat Medic | Pulse | Swift | Rescue | Lifeline | Phoenix |
| Engineer | Torque | Bolt | Wrench | Forge | Mechanic |
| Special Forces | Shadow | Ghost | Ninja | Eclipse | Nightfall |
| Anti-Tank Specialist | Crusher | Javelin-X | Colossus | Goliath | Destroyer |
| Recon Scout | Sparrow | Hawk | Lynx | Raven | Tracker |
| Drone Operator | Circuit | Vector | Pixel | Nano | Matrix |
| Flame Trooper | Ember | Scorch | Blaze | Magma | Firestorm |
| Electronic Warfare | Glitch | Static | Surge | Overload | Blackout |
| Paratrooper | Comet | Skyfall | Talon | Storm | Tempest |
| Field Commander | Baron | Marshal | Legend | Sovereign | Ace |

### Weapon attributes

- Damage
- Accuracy
- Range
- Firing rate
- Reload speed
- Ammunition capacity
- Weight
- Upgrade potential

### Example weapon purchase system: Assault Infantry

| Weapon | Price (BP) | Damage | Accuracy | Fire rate |
|---|---:|---:|---:|---:|
| Raptor | 0 (starter) | 40 | 65 | 70 |
| Viper | 1,500 | 45 | 75 | 80 |
| Falcon | 3,500 | 55 | 85 | 60 |
| Striker | 7,000 | 65 | 70 | 85 |
| Titan | 12,000 | 90 | 65 | 45 |

The prices and statistics above are illustrative game-balance values, not finalized specifications. Advanced weapons should involve meaningful trade-offs instead of automatically outperforming every cheaper weapon.

The armoury should provide a weapon preview, price, stat comparison, ownership status and purchase or equip options.

### Weapon upgrades and attachments

- Scopes
- Suppressors
- Magazines
- Grips
- Stocks
- Skins
- Other class-specific, fictional game attachments

## 4. Armour and protection system

### Equipment categories

| Equipment | Purpose |
|---|---|
| Light armour | Mobility-focused body protection |
| Medium armour | Balanced protection and movement |
| Heavy armour | High protection at the cost of mobility |
| Helmets | Head protection |
| Combat shields | Defensive equipment |
| Power armour | Advanced exoskeleton-style protection |

### Armour tiers

| Armour tier | Protection | Movement |
|---|---:|---|
| Basic | 10% | Very fast |
| Light | 20% | Fast |
| Tactical | 35% | Normal |
| Heavy | 50% | Slow |
| Elite | 65% | Very slow |

Soldiers should have separate health and armour meters. Armour can break during battle and can be repaired or replenished through support units. Exact protection percentages, costs, restrictions and movement penalties are provisional and require playtesting.

## 5. Uniforms and character customization

### Uniform themes

| Theme | Visual direction |
|---|---|
| Jungle | Forest camouflage |
| Desert | Sand and tan camouflage |
| Arctic | White and snow camouflage |
| Urban | Grey and urban camouflage |
| Night Ops | Dark tactical clothing |
| Elite Force | Advanced stylized commando uniform |

### Customizable elements

- Faces, hairstyles and beards
- Helmets and masks
- Boots and gloves
- Backpacks
- Rank badges and faction insignias
- Character voices
- Victory animations and emotes

Both male and female soldiers should be available. All uniforms must retain recognizable Green or Blue markings, including when camouflage changes. Uniforms and accessories may be unlocked or purchased using game progression and Battle Points.

## 6. Military support units

### Ground vehicles

| Unit | Proposed gameplay role |
|---|---|
| Combat buggy | Light, mobile support |
| Armoured personnel carrier | Protected troop support |
| Battle tank | Heavy ground support |
| Rocket truck | Area-damage support |
| Air defence vehicle | Counter aerial game units |
| Supply truck | Resupply and repair support |

### Air support

| Unit | Proposed gameplay role |
|---|---|
| Attack helicopter | Aerial combat support |
| Transport helicopter | Troop transport |
| Fighter jet | Fast aerial support |
| Bomber aircraft | Area support ability |
| Supply aircraft | Resource delivery |
| Recon aircraft | Battlefield visibility |

### Robots and drones

| Unit | Proposed gameplay role |
|---|---|
| Combat drone | Aerial robotic support |
| Scout drone | Reconnaissance |
| Medical drone | Health recovery support |
| Robot dog | Mobile robotic companion |
| Battle mech | Heavy robotic support |
| Ground robot | Tracked ground support |

### Additional battlefield equipment

| Equipment | Purpose |
|---|---|
| Automated turret | Area defence |
| Portable shield | Temporary cover |
| Radar station | Enemy detection |
| Medical station | Health recovery |
| Repair station | Equipment recovery |
| Ammunition crate | Ammunition replenishment |
| Energy barrier | Temporary protection |
| Signal jammer | Interrupt enemy abilities |
| Smoke generator | Temporary concealment |
| Decoy soldier | Distract AI opponents |
| Reinforcement beacon | Deploy additional troops |
| Command station | Team support bonuses |

## 7. Game economy

Avoid the intrusive monetization systems of many mobile games. Everything should be obtainable through gameplay, without real-money purchases.

### Currencies and progression resources

| Resource | Abbreviation | Purpose |
|---|---|---|
| Battle Points | BP | Purchase weapons, armour, uniforms and units permanently. |
| Command Energy | CE | Deploy soldiers and military support during a match. |
| Experience | XP | Increase military rank and unlock new content. |

### Proposed battle rewards

| Achievement | Battle Points |
|---|---:|
| Eliminate enemy soldier | 50 |
| Assist teammate | 25 |
| Heal or revive teammate | 75 |
| Destroy enemy vehicle | 150 |
| Capture objective | 200 |
| Complete a match | 200 |
| Win a match | 500 |
| Mission completion | 1,000 |
| Special achievement | 2,000 |

### Proposed support deployment costs

| Unit | Command Energy |
|---|---:|
| Infantry | 50 |
| Medic | 75 |
| Sniper | 100 |
| Combat drone | 150 |
| Armoured buggy | 200 |
| Battle robot | 250 |
| Battle tank | 350 |
| Helicopter | 400 |
| Fighter jet | 500 |
| Battle mech | 600 |

Purchased units remain permanently unlocked, but deploying them during battle consumes Command Energy. This prevents unlimited deployment of powerful support units.

All reward amounts, prices and deployment costs are illustrative and subject to playtesting. The precise earning rate, energy regeneration, maximum energy, deployment limits and progression rules will be determined later.

## 8. Military rank and progression

| Rank level | Title |
|---:|---|
| 1 | Recruit |
| 2 | Private |
| 3 | Corporal |
| 4 | Sergeant |
| 5 | Staff Sergeant |
| 6 | Lieutenant |
| 7 | Captain |
| 8 | Major |
| 9 | Colonel |
| 10 | Brigadier |
| 11 | Major General |
| 12 | Lieutenant General |
| 13 | General |
| 14 | Field Marshal |

Higher ranks unlock equipment, squad slots, special abilities, uniforms and military support. Offer an equal-equipment multiplayer mode where all players have access to the same equipment regardless of their personal rank. XP thresholds and rank-specific unlocks are to be decided.

## 9. Battlefields and maps

| Map | Environment |
|---|---|
| Desert Storm | Abandoned desert town, sandbags and sandy terrain |
| Jungle Outpost | Forest and military outpost |
| Urban Conflict | Damaged urban city environment |
| Frozen Fortress | Snowy mountain base |
| Airfield Assault | Aircraft hangars and airfield |
| Cargo Harbour | Industrial shipping container dockyard |
| Underground Bunker | Underground military facility |
| Sector Zero | Futuristic research laboratory |

### Environmental features

- Destructible cover
- Elevated platforms and watchtowers
- Tunnels
- Capture points
- Supply stations
- Day and night variations
- Weather effects
- Faction-specific deployment zones

The visual target is a stylized 3D battlefield with readable cover, objects and faction areas, suitable for ordinary Linux laptops where feasible.

## 10. Battlefield layout

Conceptual layout combining WarFriends-style cover combat with additional tactical areas. This is a game-level schematic, not a final map or a decision about movement controls.

```text
+--------------------------------------------------+
|                 BLUE FORCE BASE                  |
|                    COMMANDER                     |
|    B1         B2           B3         B4         |
+--------------------------------------------------+
|    [COVER]        [COVER]        [COVER]         |
|       :              :              :            |
|      (A)            (B)            (C)           |
|             CONTESTED BATTLEFIELD                |
|       :              :              :            |
|    [COVER]        [COVER]        [COVER]         |
+--------------------------------------------------+
|    G1         G2           G3         G4         |
|                    COMMANDER                     |
|                GREEN FORCE BASE                  |
+--------------------------------------------------+
```

**Legend:** B = Blue team soldier; G = Green team soldier; A/B/C = capture objectives; COVER = cover objects; dotted lanes = conceptual movement areas.

## 11. Game modes

| Mode | Description |
|---|---|
| Commander Duel | Classic WarFriends-style 1v1. |
| Team Deathmatch | 2v2, 4v4 or 8v8. |
| Domination | Capture and hold objectives. |
| Capture the Flag | Recover the opposing team's flag. |
| Base Assault | Defeat the opposing headquarters. |
| VIP Protection | Protect your commander. |
| Survival | Fight increasingly difficult AI waves. |
| Last Man Standing | Elimination without normal respawning. |
| Tank Warfare | Vehicle-focused battles. |
| Air Superiority | Aircraft-focused battles. |
| Co-op Campaign | Friends complete missions together. |
| Training Ground | Test weapons and support units. |
| Sandbox | Unlimited equipment for experimentation. |
| LAN Tournament | Brackets and local competitions. |

The proposed team sizes and mode rules are provisional, not confirmed performance targets.

## 12. Special abilities and tactical cards

Create original **Command Abilities** rather than copying WarFriends' WarCards directly.

| Ability | Gameplay effect |
|---|---|
| Emergency Reinforcement | Deploy bonus infantry. |
| Field Recovery | Restore nearby team health. |
| Adrenaline Boost | Temporary movement bonus. |
| Rapid Reload | Temporary reload bonus. |
| Air Support | Summon aircraft support. |
| Armour Boost | Temporary protection. |
| EMP Pulse | Disable robotic game units briefly. |
| Reinforced Cover | Restore defensive barriers. |
| Supply Drop | Deliver battlefield resources. |
| Radar Sweep | Reveal opponents temporarily. |
| Second Chance | Limited emergency revival. |
| Elite Deployment | Summon a specialized AI squad. |

Each player can select a limited number before battle. Abilities should use cooldowns, energy or limited charges. Exact loadout sizes, durations, costs and counterplay are to be decided.

## 13. Artificial intelligence

Bots should not simply stand and shoot. They should behave according to their class and difficulty.

| AI difficulty | Behaviour |
|---|---|
| Recruit | Slow reactions and basic movement. |
| Normal | Uses cover and class abilities. |
| Veteran | Coordinates with other units. |
| Elite | Adapts to player equipment and behaviour. |
| Legendary | Advanced coordination and resource management. |

### AI capabilities

- Automatic reinforcement
- Retreating
- Healing allies
- Repairing vehicles
- Defending objectives
- Following player commands
- Filling empty LAN player slots

Both teams should have access to the same AI capabilities.

## 14. Military headquarters and main menu

Create an animated military headquarters rather than a static, generic menu. The headquarters can visually contain soldiers, armoury equipment, tanks, helicopters and other unlocked assets.

| Headquarters section | Function |
|---|---|
| Command Centre | Start battles. |
| Barracks | Manage soldiers. |
| Armoury | Purchase and upgrade weapons. |
| Wardrobe | Uniform customization. |
| Garage | Manage ground vehicles. |
| Hangar | Manage aircraft. |
| Robotics Lab | Manage drones and robots. |
| Research Lab | Unlock advanced equipment. |
| Training Ground | Practice combat. |
| Operations Centre | Campaign missions. |
| Military Records | Statistics and achievements. |
| LAN Lobby | Host and join games. |

Exact navigation, screen designs and purchase workflows are deferred to the next design stage.

## 15. LAN multiplayer features

The game should work even when the internet is completely disconnected.

| Feature | Proposed support |
|---|---|
| Automatic LAN discovery | Yes |
| Direct IP connection | Yes |
| Player-hosted server | Yes |
| Optional local dedicated server | Yes |
| Private password-protected rooms | Yes |
| Team selection | Green or Blue |
| Automatic team balancing | Yes |
| Bot-filled teams | Yes |
| LAN text chat | Yes |
| Team voice chat | Optional |
| Spectator mode | Yes |
| Rejoin disconnected match | Yes |
| Custom match rules | Yes |
| Local leaderboard | Yes |
| Internet account required | No |
| Monthly external server expense | $0 (no rented internet server required) |

The optional dedicated server could run on another Linux computer on the same network, allowing players to join without one person having to host and play simultaneously. A player-hosted match normally depends on the host remaining connected. Local hardware, networking and electricity costs are separate from external hosting costs.

### Preliminary technical direction from the earlier discussion

| Component | Proposed technology |
|---|---|
| Game engine | Godot 4.7 (4.7.2 is installed on the development laptop and used in CI) |
| Programming | GDScript |
| Character models | Stylized low-poly 3D |
| Multiplayer | ENet / UDP |
| LAN discovery | UDP broadcast |
| AI navigation | Godot NavigationAgent3D |
| Progress saving | Local files |
| Linux distribution | AppImage, DEB, Snap |

```text
Player 1 / local dedicated host
              |
       LAN / Wi-Fi router
         /       |       \
    Player 2  Player 3  Player 4 ...
```

These technology choices are preliminary; the final architecture, network protocol details, host migration, reconnection behaviour and supported player counts require separate design and testing.

## 16. Additional features

The following systems provide reasons to keep playing and support long-term community growth.

| Feature | Purpose |
|---|---|
| Story campaign | Single-player content. |
| Assignments | Repeatable challenges. |
| Achievements | Long-term goals. |
| Weapon mastery | Individual weapon progression. |
| Soldier mastery | Class-specific progression. |
| Squad presets | Save favourite army combinations. |
| Kill feed | Live battle information. |
| Kill cam | Review eliminations. |
| Match replay | Watch completed matches. |
| MVP awards | Reward outstanding players. |
| Military medals | Collectible achievements. |
| Friendly fire settings | Configurable match difficulty. |
| Respawn tickets | Strategic team resources. |
| Ping system | Communicate without voice. |
| Minimap | Battlefield awareness. |
| Map editor | Community-created maps. |
| Mod support | Community-created content. |
| Gamepad support | Alternative controls. |
| Graphics presets | Support low-end Linux PCs. |
| Colour-blind mode | Distinguish Green and Blue teams. |
| Original soundtracks | Map-specific atmosphere. |
| Military announcer | Battle commentary. |
| Local save backup | Preserve unlocked equipment. |
| Photo mode | Capture battlefield screenshots. |
| Performance statistics | FPS, latency and network status. |

## 17. Proposed complete game size

| Metric | Target |
|---|---:|
| Military factions | 2 |
| Soldier classes | 16 |
| Primary weapons | 80+ |
| Faction-role combinations | 32 |
| Armour tiers | 5 |
| Uniform themes | 6+ |
| Military support units | 18+ |
| Additional battlefield equipment types | 12 |
| Military ranks | 14 |
| Battlefields | 8+ |
| Game modes | 14 |
| Command abilities | 12+ |
| External internet hosting cost | $0 |

The 32 faction-role combinations represent the same 16 roles with two faction identities, not 32 mechanically distinct classes. These are proposed full-game targets, not initial-release requirements.

## 18. Original game identity

The strongest differentiating features are:

- **Dual gameplay:** Personally fight as a soldier or command an AI army.
- **Army customization:** Assemble an infantry, vehicle and air support lineup.
- **Combined warfare:** Soldiers, drones, robots, tanks and aircraft fighting together.
- **Completely offline progression:** Earn everything through playing.
- **Linux-first multiplayer:** No mandatory cloud services or subscriptions.
- **Community expansion:** Custom maps, missions, soldiers and modifications.

Suggested positioning: *An open-source tactical multiplayer shooter for Linux. No accounts. No subscriptions. No internet required. Just connect and battle.*

The open-source positioning is a proposal; the licensing model has not yet been finalized. The game should use original characters, names, environments, art, audio and mechanics rather than copying WarFriends' assets or branding.

## 19. Important decisions for later

The feature catalogue is intentionally separate from the gameplay workflows. The following decisions remain open:

- [x] Choose the game's official name: **Tin Hats** (chosen December 2026).
- [ ] Design the logo and choose the faction names.
- [ ] Confirm the name is free on the Snap Store, GitHub, Steam and itch.io, and check trademarks.
- [x] Movement: restricted cover-position movement, as in WarFriends, for release 1.0. Free 3D movement may follow later as a separate mode.
- [x] Camera and aiming: third-person camera behind the soldier, as in WarFriends; pop out of cover to fire. Detailed control bindings still to be defined.
- [ ] Decide how human players control individual soldiers and switch characters.
- [x] Vehicles, aircraft and robots: summoned by the player, controlled by AI.
- [ ] Define army composition, squad sizes, loadouts and deployment workflows.
- [ ] Determine respawn rules, tickets and victory conditions for each mode.
- [ ] Define the BP, CE and XP economy, progression synchronization and purchase workflows.
- [x] Offline progression in LAN games: equal equipment by default; unlocks apply only when the host allows it.
- [ ] Determine maximum LAN player counts and bot counts through performance testing.
- [x] Network model: host-authoritative. The host runs the match and decides all hits; clients send inputs only. Detailed fair-play rules still to be defined.
- [ ] Define local save format, backups, reconnection and persistence behaviour.
- [ ] Finalize the art pipeline, game architecture and development roadmap.

### Technical considerations

Locally saved progression can be modified by players. A separate fair-play LAN mode with standardized equipment and host-authoritative combat should be considered. Local saves alone cannot guarantee tamper-proof progression.

This is a significantly larger 3D project than DANGAL. Modular soldier models, shared animations, interchangeable uniforms and reusable vehicle components will be essential to keeping development manageable. Test performance and networking before committing to large matches, complex AI or many simultaneous support units.

### Earlier proposed prototype scope (not the full game)

| Component | Initial prototype |
|---|---:|
| Playable soldiers | 2 |
| Battlefield | 1 |
| Weapon types | 3 |
| AI troop types | 2 |
| LAN players | 2 |
| External hosting cost | $0 |

Earlier suggested development order: core combat; artificial intelligence; LAN multiplayer; content expansion; Linux optimization and release. This is a starting point, not an approved workflow.

### Game name

The game is named **Tin Hats**, after the old soldier slang for helmets. Helmets are intended as the visual signature: olive for Green Force, royal blue for Blue Force.

A web search in December 2026 found no existing game called Tin Hats. The Snap Store, GitHub and trademark registers have not been checked. The similarly named puzzle game Tin Hearts features wind-up tin soldiers, so the art direction should avoid a toy-soldier look.

Earlier proposals, not taken forward: WarBuddies, BattleBros, FireSquad, Pocket Warfare, Frontline Rivals, WarCircuit, TriggerTroops, Combat Crew.

---

## Document notes

- This Markdown document preserves the preceding master feature catalogue and includes a short appendix-style summary of the earlier technical discussion and prototype proposal.
- Visual inspiration images and interactive previews have been converted into textual descriptions, tables and a conceptual ASCII map for portability. No external artwork is embedded, and no game assets are represented as finalized.
- Version 1.1 records the chosen name, Tin Hats; no other content changed from version 1.0.
- Version 1.2 records five design decisions confirmed on 10 December 2026 (section 19) and the engine version in use, Godot 4.7.
- Weapon names, costs, statistics, rank progression, mode rules and content targets are proposals. No implementation, build, game balance testing or repository changes have been performed.
- The original WarFriends comparison is retained as design context from the discussion; it is not an exhaustive independently verified inventory of every original WarFriends troop.
