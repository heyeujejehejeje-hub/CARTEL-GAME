# CARTEL-GAME resources

XcodeGen includes everything placed under this folder in the iOS app bundle.

## Local radio audio

Add the original audio files here using these exact names:

- `el_makabelico_two_six.m4a`
- `el_makabelico_anthony_lopez_v1.mp3`
- `el_makabelico_el_alex_v6.m4a`

The radio player already looks for these bundle resources. The audio files themselves are not currently present in this repository; they must be supplied and added before the radio can play them.

## 3D models

SceneKit can load USDZ models directly. Add these files here:

- `player_character.usdz` — player character
- `npc_character.usdz` — neighborhood NPC character
- `armored_pickup.usdz` — armored pickup truck

The game has a procedural fallback character and vehicle until the original models are supplied. For best results, export characters with materials/textures embedded, a consistent forward axis, and feet at ground level.

## Suggested organization

You may also keep files in subfolders (for example `Characters/`, `Vehicles/`, `Audio/`) if the bundle lookup code is updated to use those subpaths. The current code looks for the filenames above at the top level of this Resources folder.
