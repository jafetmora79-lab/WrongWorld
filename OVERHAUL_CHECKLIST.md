# Phase 2 checklist (climbing and progression)

Branch `claude/phase2-climbing`. The phase 1 build is tagged `phase1-complete`.

| Item | Status | Notes |
|---|---|---|
| Ladders removed | done | The scaffold and its progression are gone |
| Surface climbing | done | On his real geometry, all areas. `tests/climb_probe.gd`. Two spots in 40 can wedge briefly; Space or S gets out |
| Starting abilities | done | Walk, hop, pick, 30 pouch |
| Equipment, 13 tiers | done | Blender models and icons; grab, scraper, brush, rotary, vacuum, sprayer and staff patterns. Sounds are synthesised |
| Abilities, 15 | partial | All work. Only sprint, quick hands, climbing and grapple are tested by input; glide, levitation, spider gloves, wind boots are untested |
| Collection, 9 | done | Overflow drops as heaps |
| Pixies, 6 | done | Visible flight and scrubbing, line of sight |
| Upgrade menu | done | Four tabs, previews, remote after the workshop |
| Early pacing | done | Bot: climbing 5.3 min, scraper 8.0 min. No human timing yet |
| Late pacing | open | Not tuned; whole game is likely well under 3 to 5 hours |
| Save migration | done | Old tools refunded, movement kept, moss untouched |

Known limitations: wizard, village and bench are still placeholder shapes; no settings menu; frame rate on a real GPU unmeasured; nobody has played it by hand.

---

# Overhaul checklist

Branch `claude/overhaul-hand-slice`. Nothing here goes to `main` until approved.
**done** = built and covered by the tests. **partial** = works, with gaps listed. **open** = not started.
The hand slice and its moss were approved, and the rest followed.

## Phases of the brief

| Phase | Status | Notes |
|---|---|---|
| 1 Giant anatomy and scale | done | Meshy model, 150 m, cut into regions (`godot/assets/prep_giant.py`). No separate finger, knee or neck joints |
| 2 Moss | partial | Layered coat, fibres, purple growth, per-point persistence. It does not compress or tear; scraps fly off |
| 3 Hand slice | done | Approved |
| 4 Tools | partial | All 14 tiers work. Models are simple shapes; vacuum, washers and staffs share one particle style |
| 5 Collection and economy | partial | Sack, piles, tank, then automatic. Workshop, cauldrons and wizard are placeholder shapes. No wizard animation |
| 6 Movement | partial | Speed, grapple, climbing, high jump, glider, cauldron travel. No landing feedback; grapple has no marked anchors |
| 7 Giant movement | partial | Hands, forearms and legs turn, turning back is free. No finger, torso or shoulder movement. Joints open a little while lifted |
| 8 Full giant | partial | Eight areas, head last. Areas differ in shape and size, not in moss rules |
| 9 Village and discoveries | partial | Eight finds, villagers appear. No lighting change, no paths or new buildings |
| 10 Pacing | partial | Estimate was 0.5 to 1.5 hours, **short of the 3 to 5 hour target** |
| 11 Interface | partial | Panels, body map, next tool. No settings menu or shake option |
| 12 Sound and feel | open | Synthesised placeholders only, no music or ambience |
| 13 Saving | done | Autosave, F5, backup; an unreadable save is never overwritten |
| 14 Awakening | partial | Eyes open, camera, completion card, free roam. He does not sit up |
| 15 Testing and delivery | partial | See below. Nobody has played it through by hand |

## Choices made (change any of these)

- Turning is never a trap: the first turn needs 70% of the side clean and costs power; turning back is free.
- At 93% a side sheds its last scraps, and a column of light marks them from 70%.
- The grappling rune comes after the first restored part, not after a leg, because without it much of him cannot be reached.
- The head can only be cleaned once everything else is.
- Tool prices total about 64% of all the moss, so the game cannot soft-lock.

## Known issues

- Frame rate on a real GPU is unmeasured, and the moss is heavy to draw.
- Cleaned edges are soft: coverage is stored per model vertex, about 0.6 m apart.
- `main.tscn` (the previous game) still runs; it is no longer the start scene.

## Tests

- `godot/tests/game_test.gd`: the whole game, with real key and mouse input for the actions; much of the cleaning is done directly to save time.
- `godot/tests/selftest.gd`: the previous game.
- Screenshots: `godot -s res://slice/shots.gd` with `OUT` set.
