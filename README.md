# Don't Wake Him

A first-person incremental cleaning game: a cursed, sleeping stone giant and the moss that covers him.
What the game is and where it is going: [GAME_BIBLE.md](GAME_BIBLE.md). Progress: [OVERHAUL_CHECKLIST.md](OVERHAUL_CHECKLIST.md).

## Play
Open `godot/` in Godot 4.7 and press play.

| | |
|---|---|
| WASD, Space | walk, jump |
| Mouse, left click | look, use your tool |
| Walk into his stone | climb (once you have gloves). Space jumps off |
| Shift | run (once bought) |
| Tab | upgrades (after you have found the workshop) |
| E | use the workshop bench, speak to the wizard |
| Mouse wheel | switch between tools you own |
| C | portable cauldron (once bought) |
| Q | grappling hook (once bought) |
| Space in the air | glide or levitate (once bought) |
| 1 to 9 at a cauldron | rune travel (after three restored parts) |
| Right drag | look, if the mouse does not lock |
| R | return to the start |
| F5 | save now (it also saves by itself) |

## Develop
```bash
godot --headless --path godot --import
godot --headless --path godot --fixed-fps 60 -s res://tests/game_test.gd
godot --headless --path godot --fixed-fps 60 -s res://tests/climb_probe.gd     # climbing all round him
godot --headless --path godot --fixed-fps 60 -s res://tests/playthrough.gd -- 45  # a bot plays with no cheats
python3 godot/assets/import_items.py    # rebuild tool models and icons from source_assets/equipment_pack (pip install bpy, Python 3.13)
```
`godot/assets/prep_giant.py` rebuilds the giant's regions from `source_assets/` (needs numpy).
The previous version of the game is still in `godot/main.tscn`.
