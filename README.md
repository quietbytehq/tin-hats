# Tin Hats

Tin Hats is a cover-based tactical shooter by QuietByte for offline and
local network play, built with Godot 4.7. Green Force against Blue Force.
No accounts, no subscriptions, no internet required.

**Status:** project setup (phase 0). There is no gameplay yet.

## Documents

- [Development plan](docs/tin-hats-plan.md) - phases, scope and decisions
- [Feature blueprint](docs/tin-hats-blueprint.md) - the full feature catalogue

## Running from source

    godot --path .                                           # run
    godot --headless --path . -s tests/smoke_test.gd         # smoke test
    godot --headless --path . --export-release "Linux" build/linux/tin-hats.x86_64
    packaging/build_linux.sh 0.0.1                           # tar.gz, .deb, AppImage

## Layout

| Folder | Contents |
|---|---|
| `scenes/` | Godot scenes |
| `scripts/` | GDScript code |
| `assets/` | Models, textures, audio, logo |
| `tests/` | Headless tests run by CI |
| `packaging/`, `snap/` | Linux packaging |
| `docs/` | Plan and blueprint |

## Licence

Apache-2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE).
