# Tin Hats

Tin Hats is a cover-based tactical shooter by QuietByte for offline and
local network play, built with Godot 4.7. Green Force against Blue Force.
No accounts, no subscriptions, no internet required.

**0.0.7 private play-test.** Choose 1 for training, 2 for Commander Duel or
3 for the illustrated Scrapyard Bay preview. Choose your commander with A/D,
then press Enter for Normal or 1/2/3 for Recruit, Normal or Veteran.
Press R at Scrapyard selection to browse the roster. A/D turns pages and Q returns.
Both duel modes use the same offline gameplay. LAN play is still in development.

## Documents

- [Development plan](docs/tin-hats-plan.md) - phases, scope and decisions
- [Feature blueprint](docs/tin-hats-blueprint.md) - the full feature catalogue

## Controls

| Action | Keyboard and mouse | Gamepad |
|---|---|---|
| Aim | Mouse | Right stick |
| Stand up and fire | Left button | RT |
| Stand up and zoom | Right button | LT |
| Change cover | A / D or arrow keys | LB / RB or D-pad |
| Reload | R | X |
| Change weapon | 1, 2, 3, E or mouse wheel | Y |
| Deploy Infantry / Defender (duel) | F / G | D-pad up / down |
| Pause | Esc | Start |

Your soldier stays ducked behind cover until you fire or zoom. While standing
or moving between cover the soldier can be hit.

In a Commander Duel, troops are deployed into the lane you are aiming at
(left, centre or right) and cost Command Energy, which refills over time.

## Running from source

    godot --path .                                           # run
    sh tests/run_all.sh                                      # headless tests
    godot --headless --path . --export-release "Linux" build/linux/tin-hats.x86_64
    packaging/build_linux.sh 0.0.7                           # tar.gz, .deb, AppImage

## Layout

| Folder | Contents |
|---|---|
| `scenes/` | Godot scenes |
| `scripts/` | GDScript code |
| `assets/` | Models, textures, audio, logo |
| `tests/` | Headless tests run by CI |
| `tools/` | Development helpers (test stills, balance runs) |
| `packaging/`, `snap/` | Linux packaging |
| `docs/` | Plan and blueprint |

## Licence

Apache-2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE).
