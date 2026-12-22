# Don't Wake Him: plan for the real game

Draft for discussion. Numbers and items are proposals to change together.

## The game
A first-person incremental cleaning game. An evil wizard filled the town's guardian giant with cursed moss. You strip it off, feed it to the magician's cauldron, and the magician asks the sleeping giant to turn so you can reach more.

**Rules we keep**
1. There is no way to lose, and progress is never taken away.
2. One moss, everywhere. Variety comes from tools, places and the giant moving.
3. Cleaning is visible: a thick coat comes off and bare stone stays.
4. The giant is the level. Every unlock is him moving.

**Loop:** pull moss → feed the cauldron → buy a tool → clean faster → gather enough power → the giant turns → new area.

## Areas
| # | Area | What opens it | New idea |
|---|------|---------------|----------|
| 1 | Right hand | Start | Hands, then grip |
| 2 | Right arm | He turns it | Rake and heaps |
| 3 | Chest | He rolls | Big slopes: push heaps downhill |
| 4 | Left arm and hand | He shifts | Carts or pulleys to the cauldron |
| 5 | Legs and feet | He stretches | Larger tools and helpers |
| 6 | Head and beard | Last | Careful cleaning, then he wakes |

Later areas can be chosen in any order, with bigger parts needing more power.

## Progression
| Step | Upgrade | What changes |
|------|---------|--------------|
| 1 | Bare hands | One tuft per click |
| 2 | Grip I to III | More tufts per click |
| 3 | Hold to pull | No more clicking each time |
| 4 | Rake, wide rake | Drag heaps to the cauldron |
| 5 | Sack and cart | Carry more, fewer trips |
| 6 | Magic sickle | Cuts long strips |
| 7 | Sprites | Clean small leftovers on their own |
| 8 | Wind staff | Blows moss off edges to the ground |
| 9 | Cauldron upgrades | Pulls in nearby heaps, more magic per tuft |

The Godot version uses a single ladder, each step replacing the one before: hand, quick hands, handfuls, armfuls, rake, iron rake, pixies, bright pixies, power washer. It replaces the table above.

Two currencies, as in the prototype: **magic** is spent on tools, **power** only grows and moves the giant.

## The town
Seen from the giant, and visibly recovering as areas are cleaned: lights come on, people return, the magician's camp grows into the shop. It gives the cleaning a reason without adding a second game.

## Look and sound
Chunky low-poly. Sound matters most: pulling, raking, the heap growing, the cauldron, snoring, the groan of a turn.

## Tech
- **Godot 4**, released on PC (Steam). Free, no royalties, and its scene and script files are text.
- Moss drawn with MultiMesh, in chunks per body part.
- Giant built from rigid pieces, as in the prototype.
- Placeholder shapes first. A 3D artist or bought models for the giant's face, hands and the characters.
- The browser prototype stays as a reference and is not ported line by line.

## Milestones
Each one ends with something you play and judge.
1. **Feel:** pulling and raking on one patch in Godot, with sound.
2. **First area:** the right hand, shop, cauldron, save, one turn.
3. **Demo:** hand and arm, magician, a first look at the town, menus and settings.
4. **Full game:** all areas, ending, balance.
5. **Release:** Steam page early (with the demo), achievements, testing on other PCs.

## Risks
- **Raking may not feel good.** This is why milestone 1 is only about feel.
- **Too little variety** over several areas. Each area adds one new idea.
- **Hunting the last tufts** is tedious. Areas unlock on power, never on 100% clean.
- **Performance** with a very thick coat. Test the largest area early.
- **Art** is the part code alone won't solve, mainly the face.
- **Originality:** two quick web searches found no Steam game with this premise. Cleaning incrementals are a busy genre. Check the name and premise again before making a store page.

## Decided
Godot 4 for PC. The game replaces Wrong World in this repository.

## To decide
1. Length: a short game of a few hours, or longer?
2. Art: who makes the giant's face and the characters?
