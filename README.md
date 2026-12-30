# الخرطوم (Khartoum)

اول نسخة تجريبية من لعبة سودانية 3D عالم مفتوح (Godot 4.3، GDScript، بدون أي ملفات خارجية).

First playable slice of a Sudanese open-world 3D game for Android, built with Godot 4.3.
Everything (city, cars, people, sounds, UI) is generated in GDScript at runtime: no external assets.

## What is in this slice

- A small Sudanese city block: sandy ground, two crossing roads, 16 mud-brick houses, palm trees, 4 market stalls (souq).
- Third-person player: on-screen joystick to walk and turn, RUN button to run, third-person camera.
- An old yellow Taxi and a Rickshaw (raksha) parked near the crossroads: walk up to one, tap ENTER, then drive with LEFT / RIGHT / GAS / BRAKE buttons, tap EXIT to get out.
- Wandering NPCs walking along the sidewalks and two stall keepers at the souq.
- Sound generated at runtime: engine loop (pitch follows speed), desert wind ambience, footsteps.
- HUD: cash counter (top left) and a live minimap (top right) with roads, buildings, vehicles and the player.
- Khartoum theme: the Nile along the east side, the corniche road شارع النيل with a palm row, Tuti island (توتي) with a short bridge, the برج الفاتح landmark tower with blocks around it, and a walled جامعة الخرطوم campus block with a gate and a sign.

## Controls

- Walk mode: left side of the screen = joystick (push up to walk, left/right to turn), RUN button = run, ENTER button appears when near a vehicle.
- Drive mode: LEFT / RIGHT steer, GAS, BRAKE (reverse when stopped), EXIT leaves the vehicle.

## Build

GitHub Actions workflow `.github/workflows/build.yml` uses the `barichello/godot-ci:4.3` container
(which ships Godot 4.3, export templates, the Android SDK and a debug keystore) to export
`build/android/sudan-city-debug.apk` (arm64-v8a, debug signed) and uploads it as the artifact
`sudan-city-debug-apk`. The workflow also attaches the APK to the `latest` release when it can.

## Install on Android

1. Download `sudan-city-debug.apk`.
2. Open it; if asked, allow "Install unknown apps" for the browser / file manager.
3. Install and open "الخرطوم".

## Fonts

`fonts/DroidKufi-Arabic.ttf` is a subset of Droid Arabic Kufi (Apache License 2.0), holding only the letters used on the Arabic signs.
