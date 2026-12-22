# Don't Wake Him: game bible

What the game is, what it should feel like, and where it goes next. When a new idea disagrees with this file, decide which is right and update this file.

*"Don't Wake Him" is the working title. Since the story ends with waking him, the title is worth revisiting.*

## In one paragraph
A first-person incremental cleaning game. A giant who protected a town was cursed by an evil wizard, filled with a coat of evil moss and put to sleep. Nobody dares clean him: the last one who tried was stomped on while the giant slept. You are brave and have a plan. You strip the moss by hand, then with better and better tools, feed it to the town wizard's cauldrons, and use the gathered power to reach the giant in his dreams and ask him to turn over, part by part, until he is clean and can wake.

## Inspiration
Short, hands-on incremental games where you start a job by hand and end up with silly powerful tools: *Leaf it Alone*, *Quadrillion Carrots* and the like. What makes this one ours is that **the level is a character**.

## Pillars
1. **No way to lose.** He never wakes by accident, never throws you off, never takes progress away. Long cleaning must never be wasted.
2. **Every upgrade is better than the last.** One ladder, one next goal. A new tool replaces the old one; it is not a side option.
3. **A whole coat of moss.** Not scattered pickups. You see exactly where you have been.
4. **Tools behave like the real thing.** A rake reaches out, drags back and leaves a pile at your feet.
5. **What you aim at is what you get.**
6. **The giant is really giant.** He is the whole world of the game and makes it long enough to be worth playing.
7. **One material.** It is all cursed moss. Variety comes from tools, places and the giant moving.

## Story
| | |
|---|---|
| Before | The giant guarded the town. |
| The curse | An evil wizard filled him with cursed moss and he fell into a deep sleep. |
| The problem | No one dares clean him after the last attempt. |
| The plan | Clean him. The town wizard (the magician) provides cauldrons that turn moss into magic. |
| The middle | With enough power, the wizard reaches him in his sleep and asks him to try as hard as he can to turn a limb. |
| The end | The last of the curse comes off, the magic wakes him, and the town has its guardian back. |

### Characters
- **You:** small, brave, practical.
- **The giant:** gentle, stone-skinned, asleep. He cooperates from inside his dream.
- **The town wizard:** your ally. Supplies the cauldrons and speaks to the giant.
- **The evil wizard:** caused the curse. Not seen in the game yet.
- **The town:** the reason it matters. Seen near his feet.

## The loop
Pull moss → feed a cauldron → get **magic** and **power** → buy the next tool → clean faster → ask the wizard to turn a part → fresh coat → repeat.

- **Magic** buys tools.
- **Power** is what the wizard uses. Tools never spend it, so shopping can never block the story.

## Tool ladder
| Step | Tool | What it does | Price (current) |
|------|------|--------------|-------|
| 1 | Bare hand | Click for one tuft | start |
| 2 | Quick hands | Hold to keep picking | 25 |
| 3 | Handfuls | 4 per grab | 70 |
| 4 | Armfuls | 9 per grab | 160 |
| 5 | Wooden rake | Reaches out, drags moss back into a pile | 320 |
| 6 | Iron rake | Longer and wider | 700 |
| 7 | Pixies | Three helpers clean beside you | 1,300 |
| 8 | Bright pixies | Eight faster helpers | 2,200 |
| 9 | Power washer | Blasts moss off from far away | 3,400 |

Prices are first guesses and have not been balanced by play.

**Carrying:** by hand you carry an armload to a cauldron. With a rake you walk the pile there, raking as you go.

## The giant
He lies on his back, about 150 m from feet to head. Seven parts can turn: each hand, each arm, each leg, and the chest and belly. His head does not turn.

- A part must be **75% clean** before he can turn it.
- Bigger parts need more power.
- The player chooses the order.
- Turning shows a fresh coat on the other side.
- When all seven are turned and cleaned, the wizard can wake him.

## Look and sound
- **Look:** bright, soft, storybook valley. Thick velvety moss (green, with purple cursed patches), warm rocky skin, a face that reads as peacefully asleep, village, forests, mountains, a moving sky.
- **Scale:** small houses and trees next to him should always remind you how big he is.
- **Target quality:** clearly better than the current build. Shapes made in code are near their limit; the giant, wizard, houses and tools want real 3D models from an artist or an asset store.
- **Sound:** matters as much as the look. Pulling, raking, the pile growing, cauldrons, snoring, the groan of a turn, the waking. Today's sounds are synthesised placeholders.

## Technology
- **Godot 4.7**, aimed at PC (Steam). Project in [`godot/`](godot). See [README.md](README.md) to run and test it.
- `index.html` is the earlier browser prototype, kept as a reference for feel and story beats. It is not developed further.
- The giant is a set of height fields, one per part, so everything is walkable and a part can roll over. The moss is drawn with MultiMesh.
- The renderer is set to Compatibility so the same build also runs in a browser.

## Where it stands
**Working:** walking the giant, the nine tools, cauldrons, choosing and turning parts, waking him.

**Missing:** saving, title screen, menus and settings, proper sound and music, the story told in the game, balance.

`T` skips to the next tool. It is for testing and must be removed before release.

## Future development
Order matters: each step should be played and judged before the next.

1. **Make it feel good.** Aim, pulling, raking and piles, with real sound.
2. **Never lose progress.** Saving.
3. **Balance the length.** Time a real playthrough and set prices and costs.
4. **Tell the story.** Opening scene, wizard dialogue, the town's reaction.
5. **Real art.** Models for the giant's face and hands, the wizard, houses and tools.
6. **A living town** that recovers as he gets cleaner: lights, people, a shop.
7. **Release.** Menus, settings, controller support, achievements, demo, Steam page.

### Ideas to try (not decided)
- More ladder steps: a cart for piles, a magic sickle, a wind staff, cauldron upgrades.
- A new wrinkle per part: slopes on the chest to push piles down, ledges in the face.
- Little finds under the moss: things the town lost over the years.
- The evil wizard returning as the reason for a sequel or a final act.

## Open questions
1. How long should a full playthrough be?
2. Who makes the art?
3. Keep the title?
4. Should the head and face be a final area?

## Before a store page
Two quick web searches in December 2026 found no Steam game with this premise. That is not proof, and cleaning incrementals are a busy genre. Check the name and premise again.
