# Changelog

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
