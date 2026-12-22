# Overhaul checklist

Branch `claude/overhaul-hand-slice`. Nothing here goes to `main` until approved.
Status: **done** = built, tested and looked at. **partial** = works, with gaps listed. **open** = not started.

## Vertical slice: the right hand

| Item | Status | Notes |
|---|---|---|
| Meshy giant imported, 150 m, cut into 10 regions | done | `godot/assets/prep_giant.py`, deterministic |
| Continuous moss coat with fibres and purple growth | partial | Whole giant wears it; only the right hand can be cleaned |
| Stone under the moss | partial | Recoloured from the model's texture; normal map not used |
| Walkable collision, scaffold up onto the hand | done | Input-driven test walks up |
| Bare hands, quick hands, gloves | done | |
| Wooden and iron rake, piles | partial | Piles do not roll off edges naturally |
| Cauldrons, workshop bench, buy with E / F | done | Bench and wizard are placeholder shapes |
| Wrist turn with forearm lift, both sides cleanable | partial | Forearm joint shows a gap while lifted |
| Save and load (autosave, F5, backup file) | done | Moss on both sides survives |
| Sound | open | Still the synthesised placeholders |
| Moss compressing / tearing animation | open | Scraps fly off; the coat itself does not bend |
| 15 to 20 minutes of play | open | Never timed by a person |

## Later phases (none started)

- [ ] Tool ladder tiers 7 to 14 (vacuum, collector, pixies, washers, staffs)
- [ ] Movement unlocks (boots, climbing, jump, grapple, glider, fast travel)
- [ ] Turning other regions; torso roll
- [ ] Village life, restoration milestones, discoveries
- [ ] Balancing script and pacing
- [ ] Fantasy HUD with giant diagram, settings, reduced shake
- [ ] Music and audio pass
- [ ] Awakening ending
- [ ] Performance profiling on real hardware

## Choices made

- **Turning is never a trap.** First turn needs 70% of the side clean and 600 power; turning back is free.
- **No hunting for scraps.** At 93% a side sheds the rest.
- **He is sunk into the earth** so that his hands rest on the ground.
- The stand-in hand built from code was dropped in favour of the Meshy giant.

## Known issues

- The moss is drawn in 8 layers over the whole giant: several million triangles. Frame rate on a real GPU is unknown.
- Moss coverage is stored per model vertex (about 0.6 m apart), so cleaned edges are soft at that size.
- `main.tscn` (the previous game) still runs and passes `tests/selftest.gd`; it is no longer the start scene.

## Tests

- `tests/slice_test.gd`: 26 checks driven by key and mouse events (some cleaning is done directly to save time). All pass.
- `tests/selftest.gd`: the previous game. All pass.
- Screenshots: `godot -s res://slice/shots.gd` with `OUT` set.
