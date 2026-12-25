# Changelog

## 0.0.7 - private Linux play-test

- Added Tin Ace branding, illustrated menus, the roster gallery and match reports.
- Updated all seven active commanders with distinct uniform layers, poses and face animation.
- Added weapon transitions, threat indicators, cover and troop effects in Scrapyard Bay.
- Improved flanking responses and target loss handling in both duels.
- Fixed redundant weapon creation and skipped scenery hidden by the illustrated arena.
- Private art stays outside Git. This version is for local play-testing only.

## 0.0.6 - private Linux play-test

- Added Scrapyard Bay as a separate illustrated duel with a new HUD and animated characters.
- Kept training and the original duel available for comparison.
- Added headless tests for selection, combat, results and replay.
- Human play-testing and graphics review are pending.

## 0.0.5 - unreleased

Character and comic-look experiment. Not yet play-tested.

- Soldiers are now a generated character (Sergeant Barlow, made from a
  picture with TripoSR), given a skeleton and animations: duck, aim, shoot,
  run, cheer, laugh, sulk, cower and two ways of falling over. For now every
  soldier on both sides is Barlow, dyed Green or Blue.
- Comic ink lines round everything on screen.
- Choose your commander with A / D before a duel (names and lines only for
  now; they all look like Barlow).
- Soldiers say short lines in speech bubbles and react: cheering a kill,
  taunting, sulking after a defeat.
- Tools to prepare and rig generated characters (tools/blender).

## 0.0.4 - unreleased

Art and sound pass. Not yet play-tested.

- Animated cartoon soldiers with tin hats in team colours, in place of the
  block figures: they duck, stand to fire, run between cover and fall.
- Real weapon models for the Raptor, Rhino and Eagle.
- Sandbag cover that shrinks as it is shot away and leaves rubble.
- A dressed battlefield: sky, haze, textured ground, buildings, containers,
  trees, hills, crates and a parked tank on each side.
- Muzzle flashes that light the scene, brighter tracers, dust and smoke
  puffs on impacts and deployments.
- Recorded sound effects in place of the synthesized placeholders, plus new
  sounds for deploying troops, the countdown, victory and defeat.
- Camera sits a little further back and lower.

## 0.0.3 - unreleased

Phase 2: a full match against the computer. Not yet play-tested.

- Commander Duel: knock out the Blue commander, or have more health when
  the three-minute clock runs out.
- Command Energy that refills over time, spent to deploy troops into one of
  three lanes (the lane you are aiming at).
- Two troop types: Infantry, which push past the centre line once their lane
  is clear, and shield-carrying Defenders, which hold the first cover.
- A computer-controlled Blue commander who fires from cover, punishes a
  player who stands in the open too long, changes cover, and deploys troops.
- Three opponents: Recruit, Normal and Veteran.
- Troops that push past the centre line get half their fire round a
  commander's sandbags, so an open lane matters.
- Results screen with play again and change opponent.
- Title screen lists both modes (1 training ground, 2 Commander Duel).
- Wider aiming arc, so near troops at the far side can be reached.
- Headless duel tests and a balance tool with a scripted stand-in player.

## 0.0.2 - unreleased

Phase 1 combat slice. Not yet play-tested.

- Training ground: one grey-box battlefield with four cover positions a side.
- Cover-based soldier: ducked by default, stands to fire or zoom, moves
  between cover positions.
- Three weapons: Raptor assault rifle, Rhino machine gun, Eagle sniper rifle
  with a scope view.
- Separate health and armour meters; destructible sandbag cover.
- Practice dummies (pop-up and moving), a far gong, supply crates and two
  scripted practice guns that fire back.
- Score, accuracy and a saved best score; pause and restart.
- Keyboard and mouse, and gamepad controls.
- Placeholder soldier built from primitives and synthesized placeholder sounds.
- Headless combat tests (`tests/sim_test.gd`) run by CI.

## 0.0.1 - unreleased

- Project setup: Godot 4.7 project, title screen, smoke test, Linux packaging
  scripts and CI workflow. No gameplay yet.
