# Scrapyard Bay illustrated duel

Select **3** on the title screen for the preview. **1** and **2** still open training and the original duel. Use A and D to change commander, then 1, 2 or 3 for difficulty. Enter chooses Normal. Existing match controls and results apply.

At commander selection press R (gamepad X) to browse the 24 portraits. A/D or the bumpers turn pages. Q or B returns to selection. The gallery requires both extra roster sheets. In combat press Esc or Start for controls. The result page uses live match totals. Enter or A replays, R or X changes the match and Q or B returns to the title.

## Reading combat cues

The cyan tag identifies the enemy commander. It changes to AIMING or FIRING when that commander targets you. The Eagle scope hides the tag and shoulder art. The sight turns gold over cover and shows its remaining strength. A red dot marks a target and a ring marks a head. These cues follow the camera centre. Muzzle position, recoil and weapon spread still determine the shot.

The four bars at lower right show cover strength from left to right. Gold outlines the selected destination. A cross marks a destroyed barrier. Weapon changes lower the gun while the switch timer runs.

## What drives the scene

The preview extends Duel. The original Godot simulation owns the camera, movement, aim, projectile queries, cover rows, armour, difficulty, energy, clock and results. The 3D camera renders no meshes in this scene. The 2D canvas projects live world anchors and draws original vector plates with individual pivots. The near player uses a screen-space shoulder pose. Enemy heads follow the live head colliders. The near player's decorative gun follows the projected view while the original weapon determines where damage lands.

The private source preview uses six supplied sheets from `assets/private_scrapyard/` (01-green.png, 02-blue.png, 03-green.png, 04-blue.png, 05-barlow.png and 06-scrapyard.png). The title, portraits and battlefield use polygon cutouts from these sheets. Barlow has separate moving parts for the shoulder view. The sheets stay outside Git. A clean checkout uses the vector fallback. Keep the illustrated preview private pending art and distribution review.

The roster index keeps all 24 identities. The player has four choices and the AI has three. The remaining identities have no invented combat values or unlock requirements. The seven commanders use separate uniform and portrait layers with shared weapon and arm animations. It needs human art and motion review before wider production.

## Review checklist

- Compare Barlow and Grumble against the private reference drawings at gameplay scale. Check the pot handles, biscuit, scarf, moustache, cap, medals and silhouettes.
- Fire short and long bursts with Raptor and Rhino. Scope Eagle at the head, chest and exposed edge of each cover row. Compare hits, crosshair and recoil with the original.
- Move between all four positions in both directions while holding fire. Reload while zooming, then while cover breaks. Check hand contact, magazine removal, planted feet and falling poses.
- Deploy both units in each lane. Look for shield and cover overlap. Confirm defeated units leave the lane, defenders hold and infantry advance.
- Play all three difficulties. Check speech, sound timing, camera edges, keyboard, pointer, gamepad, pause, replay and training. Review actual frame times with the GL renderer on a display.
- Check the 16:9 layouts at 1280 × 720, 1600 × 900 and 1920 × 1080.

## Automated coverage

The standard test runner includes the original smoke, simulation and duel tests plus the illustrated scene checks and a second run of the duel contract using the new scene. The source-only motion tool uses fixed 24 fps simulation and produces normal and quarter-speed WebP proofs, plus a contact sheet. With the private sheets present, run the motion tool with a display and a rendering backend to capture the viewport. The headless fallback on a clean checkout captures the vector layer without the HUD or lettering. Neither proof tests audio or input feel.

No change to installation, packages, export presets, progression, LAN or saved data is needed to try the source preview.
