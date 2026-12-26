# A Giant Mess: game bible

What the game is, what it should feel like, and where it goes next. When a new idea disagrees with this file, decide which is right and update this file.

*"A Giant Mess" is the working title. It was "Don't Wake Him", then for a day "Wake the Giant"; the save folder keeps that old name so nobody loses a game.*

## In one paragraph
A first-person incremental cleaning game. A giant who protected a town was cursed by an evil wizard, filled with a coat of evil moss and put to sleep. Nobody dares clean him: the last one who tried was stomped on while the giant slept. You are brave and have a plan. You strip the moss by hand, then with better and better tools, feed it to the town wizard's cauldrons, and use the gathered power to reach the giant in his dreams and ask him to turn over, part by part, until he is clean and can wake.

## Inspiration
Short, hands-on incremental games where you start a job by hand and end up with silly powerful tools: *Leaf it Alone*, *Quadrillion Carrots* and the like. What makes this one ours is that **the level is a character**.

## Pillars
1. **No way to lose.** He never wakes by accident, never throws you off, never takes progress away. Long cleaning must never be wasted.
2. **Every purchase makes you more capable.** You start ordinary and slow. Tools form one ladder; abilities, bags and pixies are bought beside it.
3. **A whole coat of moss.** Not scattered pickups. You see exactly where you have been.
4. **Tools behave like the real thing**, on curved stone: a scraper peels a strip toward you, a brush scrubs, a vacuum sucks a cone. Each kind cleans in its own way. Brushes work close up, a little further than bare hands (4.8 to 5.0 m against 4.5); working from a distance is for vacuums, sprayers and staffs. A tool takes what is already loose before it starts on anything new, so a wide head really is faster; every new tool, bare, must lift at least about as much as the last one with all its runes, measured in the game and not only in tools/balance.py.
5. **What you aim at is what you get.**
6. **The giant is really giant.** He is the whole world of the game and makes it long enough to be worth playing.
7. **One material.** It is all cursed moss. Variety comes from tools, places and the giant moving.
8. **He is the playground.** No ladders or scaffolds: you climb his own stone. No stamina, no fall damage.

## Story
| | |
|---|---|
| Before | The giant guarded the town. |
| The curse | An evil wizard filled him with cursed moss and he fell into a deep sleep. |
| The problem | No one dares clean him after the last attempt. |
| The plan | Clean him. The town wizard (the magician) provides cauldrons that turn moss into magic. |
| The middle | When a side is clean, the wizard reaches him in his sleep and asks him to try as hard as he can to turn a limb. |
| The end | The last of the curse comes off, the magic wakes him, and the town has its guardian back. |

### Characters
- **You:** small, brave, practical.
- **The giant:** gentle, stone-skinned, asleep. He cooperates from inside his dream.
- **The town wizard:** your ally, made in the same style as the townsfolk (`slice/wizard.gd`): strolls, waves, talks with his hands, and casts green light while a limb moves. Supplies the cauldrons and speaks to the giant.
- **Bodkin the hunchback** (`slice/keeper.gd`) keeps the workshop and sells the upgrades. He was handsome once. The magic you pay goes into the jar on his bench, which fills as you buy; when it is full he means to be beautiful again. **Still to come:** that spell (`bought_share()` reaches 1.0 and he says "It is full").
  - *Stands* (`slice/stands.gd`): eight round each guardian (`places().stands`), all empty. Within 14 m he and everything he sells appear in one, in a puff of sea-green smoke; past 24 m, or at the next stand, he is gone again. There is only one of him, one jar and one cat; `game.bench` is where he was last. Places were chosen clear of every limb as it turns.
  - *Idle:* he wipes the counter (arm poses `RUBS` keep the hand on the wood), sets the tools straight on their pegs, polishes a bottle or looks in the mirror. Look at him from close by and he attends to you for a few seconds, then goes on.
- **The townsfolk** (`slice/folk.gd`): 14 different people who walk, talk, sweep, hoe, sit, play and wave. Everyone, wizard and Bodkin included, is one jointed body cut and dressed by `slice/figure.gd`.
  - *Bodies:* joints are on springs; feet are planted by `_stand()` and step in time with the ground covered; each person has a height and gait (`WAYS`). Brows and smile are slid on the painted face by `shaders/person.gdshader` (run `assets/people/alive.py` after `make_people.py`); whoever appears twice wears dyed clothes.
  - *Days:* they greet you with a bubble (`slice/bubble.gd`, words in `slice/gossip.gd`, which follow how clean he is), stop to chat when they meet, step round you, rest on the broom, gape when he moves, cheer when a part is clean, and go home at night. Children run over to look at you.
- **The evil wizard** (`Wizard.EVIL`): tall, gaunt and grey, red-eyed, with an iron crown, horns, a spiked collar and a torn cloak. Seen in the opening film, face first, with his gargoyles round him.
- **The gargoyles** (`slice/gargoyle.gd`, `slice/raid.gd`) raid the town while the giant sleeps. A bell tolls, 2 to 6 fly in from the evil wizard's tower, tear at roofs, chase people indoors and take a hen, for about a minute. Water and staffs drive them off: 0.7 seconds of a sprayer's jet, or one gust of a staff for all in front of you; smaller tools do nothing. If you own one, each of them circles you once before it leaves. Driving some off earns honey cake from the town, 25% more magic for 1 minute (one) to 3 minutes (all), and a dropped hen runs home (`tests/scare_test.gd`). The first comes about 3 minutes after the first steps, then every 4 to 8 minutes: the more of him is clean, the fewer come and the longer they stay away. Awake, he ends it for good. They never touch magic, moss or progress, and nothing about them is saved. Roofs get boarded up, later mended; the hen is replaced.
- **Button** (`slice/cat.gd`): Bodkin's silver tabby.
- **The dragon** (built): the evil wizard's last creature comes as the giant is woken, and he deals with it. See "The dragon and the waking".
- **The town:** the reason it matters. Seen near his feet.

## The loop
Pull moss → fill your bag → pour it into a cauldron with `E` → get **magic** → buy something → reach and clean more → ask the wizard to turn a part → fresh coat → repeat.

- **Magic** buys everything in the workshop.
- **Power** is what the wizard uses. Tools never spend it, so shopping can never block the story.

## The giant
An ancient stone golem about 150 m long, asleep on his back and partly sunk into the earth. Modelled in Meshy (`source_assets/`), cut into regions by script: hands, forearms, upper arms, legs, torso, head.

- The coat of moss follows every stone, thinner in the joints so his shape still reads. Purple cursed growth sits in the hollows.
- **How he moves** (`perform` in `slice/giant.gd` and `slice/turtle.gd`, shapes in `slice/beat.gd`): he stirs and draws breath, winds up a little the wrong way, heaves, rolls, drops with a blow at 84% of the move, and settles. The rest of the limb, shoulder, chest and head follow, never at the same moment. Thud, dust and jolt come with the blow. Sitting up, he tries once, sinks back, then heaves himself up on his hands. The turtle pushes twice.
- Nothing cuts: the view glides to where you watch (`slice/glide.gd`), the boards on screen give way, and shaking is smooth waves, never random. A slow frame holds the picture; it never leaps ahead.
- His shoulders are one stone with his head, so his head only ever nods a little.
- A part rolls about the middle of its joint, so the joint never comes apart. Feet stay as they lie. Stones, earth and dust fall from him while he moves.
- The wizard asks him to turn a part. All of the side facing up has to be clean and its signs washed off; it costs nothing. A part that has turned before can turn again as often as you like. When there is a choice, he asks: a board shows the guardian as he lies, grey, with what can move in its own colours (`slice/chooser.gd`). Parts are named by the side that is up: "Left arm, face down".
- **What you can see you can clean**, whichever side it belongs to. Only moss lying against the ground waits for the turn.
- A side that is nearly clean sheds its last scraps by itself.

## Look and sound
- **Your arms** (`slice/arms.gd`): cut from the wizard's rig. Each click is one handful: reach, close, tear, bag.
- **Cauldrons** (`slice/brew.gd`): green brew. Nothing goes in on its own.
- **Look:** warm weathered sandstone, soft velvety moss, a peaceful face, storybook valley. Small houses, trees, cauldrons and the wizard keep his size in view.
- **Equipment** is fantasy invention: wood, brass, iron, leather, cloth, crystals. Models and menu icons come from the equipment pack in `source_assets/equipment_pack/`, converted by `godot/assets/import_items.py`.
- **Still placeholders:** some of the sound.
- **Sound:** matters as much as the look. Pulling, raking, piles, cauldrons, snoring, the groan of a turn, the waking.

## Technology
- **Godot 4.7**, aimed at PC (Steam). Project in [`godot/`](godot). See [README.md](README.md).
- The moss is the region's own surface redrawn in layers, hidden by a per-vertex mask, plus small leaf sprigs.
- Progress and what is left: [OVERHAUL_CHECKLIST.md](OVERHAUL_CHECKLIST.md).

## Progression

You begin able to walk, hop and pick one patch at a time into a 50 moss pouch. Running, fast picking, climbing and convenience are all bought. Everything is bought from Bodkin at his counter, never from a menu. Numbers live in `godot/slice/upgrades.gd`.

| Track | Steps |
|---|---|
| Items | bare hands, gardening gloves, hand scraper, wide scraper, stone brush, rotary brush, enchanted rotary brush, moss vacuum, cyclone vacuum, pressure sprayer, enchanted pressure sprayer, wind staff, ancient cleansing staff; on the mountain runed scraper, sun staff, star sprayer |
| Abilities | potions: Sprint I/II, Quick Hands I/II, Light Feet, High Jump, Nimble Fingers, Gliding, Wind Runner, Floating, Rhythm I to III, Thunderclap I to IV, Clover I/II, and the mountain ones. Magic Sticky Boots I/II/III (climbing, hands free), Spider Laces (hang anywhere), Lizard Soles. The boots hold up to sixty degrees past upright and stay stuck rather than drop you. The Grappling Hook hangs with the items. |
| Bags | pouch 50, cloth bag 200, leather 500, reinforced 1,200, enchanted 2,500, bottomless sack 6,000, compression 15,000, cauldron spice I to V, portable cauldron, magical connection |
| Pixies | first pixie, two companions, courier, swarm, greater pixies, swarm of ten; mitts I to V (bigger handfuls), wings I to III (faster) |

| Runes | for every tool Power, Power II (+12% each) and Mastery, a trick of its own; the next one shows once you have the one before |

**What opens when** (`opens` in `upgrades.gd`): Bodkin holds things back until enough whole parts are clean, in any order, and says how many are missing.

| Parts clean | Valley |
|---|---|
| 0 | gloves, hand scraper, sprinting, sticky boots, small bags, first pixie |
| 1 | wide scraper, stone brush |
| 2 | rotary, enchanted rotary, Rhythm II, Thunderclap II |
| 3 | moss vacuum, Nimble Fingers, spice II |
| 4 | cyclone, courier, swarm, Gliding, bottomless sack |
| 5 | pressure sprayer, Wind Runner, compression, mitts III |
| 6 | enchanted sprayer, wind staff, magical connection, greater pixies, Floating |
| 7 | ancient staff, for the head |

On the mountain: runed scraper 1, sun staff 3, star sprayer 5, the last potions 6. A tool's first rune opens with it, the other two one clean side later. What is owned stays owned, and all of the valley's things are open on the mountain.

**Masteries** (`slice/mastery.gd`): hands and gloves, every fifth grab twice as big; scrapers, the strip runs on; brushes, foam that goes on cleaning; vacuums, one gulp for every 3.5 seconds of running; sprayers, soaked moss slides off; staffs, the spell leaps to a second patch.

Rules that keep it fair:
- Climbing never gates the money for climbing: far more moss lies within reach of the ground than it costs.
- Moss that does not fit in the bag falls in a heap at your feet. Nothing is lost.
- Pixies only clean moss they can see, and stay much weaker than the player.
- Restoring a part pays a bonus; after the first, cauldrons can carry you across the valley.

## Where it stands
The whole loop runs on the giant: eight areas, surface climbing, four upgrade tracks, turning hands, forearms and legs, and the awakening. The early game is paced by a bot that plays without cheats (`godot/tests/playthrough.gd`). Sound and late-game length are the weak parts. The earlier nine-tool game is kept in `godot/main.tscn`.

## Future development
Order matters: each step should be played and judged before the next.

1. **Make it feel good.** Climbing, aim and each tool, with real sound.
2. **A human playtest** of the first half hour.
3. **Balance the length.** Time a real playthrough and set prices and costs.
4. **Tell the story.** Opening scene, wizard dialogue, the town's reaction.
5. **Real art.** Models for the giant's face and hands, the wizard, houses and tools.
6. **A living town** that recovers as he gets cleaner: lights, people, a shop.
7. **Release.** Menus, settings, controller support, achievements, demo, Steam page.

### Ideas to try (not decided)
- More upgrades: a magic sickle, cauldron upgrades.
- A new wrinkle per part: deep crevices in the joints, ledges in the face.
- The evil wizard returning as the reason for a sequel or a final act.

## Open questions
1. How long should a full playthrough be?
2. Who makes the art?
3. Keep the title?
4. Should the head and face be a final area?

## Before a store page
Two quick web searches in December 2026 found no Steam game with this premise. That is not proof, and cleaning incrementals are a busy genre. Check the name and premise again.

## Phase 3: the campaign (as built)
No prestige reset, no respawning moss, one currency.

- **Guardian I, the Forest Guardian:** hands, arms, legs, chest and back, head.
  The back is reached by sitting him up once both hands and arms are restored.
- **Guardian II, the Mountain Guardian:** stone turtle cut from the Meshy model by `assets/prep_turtle.py`
  (`slice/turtle.gd`): four legs, two shell slopes, head. The wizard coaxes the
  legs and head out from under the shell, uncovering hidden growth.
- **Growth:** soft, rooted, hardened crust, ancient corruption, deep-rooted
  curse. Grip rises through the job (`hardness()`), far higher on the mountain.
- **Secrets and mechanisms** (`slice/features.gd`, data in each guardian):
  keeper's signs (finds), root signs (hearts), binding signs (chains), joint,
  flame, breathing and face signs, and the evil wizard's seals. All are carved in
  his stone (`slice/sign.gd`, pictures from `assets/make_signs.py`). Clear the moss
  and scrub them clean with the moon sponge: E steps right up to the sign and the sponge
  follows the mouse (`slice/scrub.gd`). Rubbing makes lather, root signs and seals creep back where there is
  none, and a rinse shows the bare carving, which stays dark for good. The curse's
  own signs glow through the moss. Binding and root signs hold a limb until clean.
- **Look of the land:** storybook, and nothing flat-shaded. Trees (`slice/trees.gd`) are six
  kinds (spruce, oak, birch, poplar, apple, blossom), each in three finenesses by distance.
  Houses (`slice/houses.gd`, `SHAPES`) are eight designs with curved, sagging roofs, thatch or
  round tiles, gables, dormers and stair towers. The mountains (`scenery.upland`) are one
  worn-down range with woods, rock and snow (`shaders/mountain.gdshader`).
- **Town** (`slice/village.gd`): six stages, each with a perk.
- **Maps** (corner and `M`): a second camera looks straight down (`slice/map.gd`);
  growth is painted red and clean stone green, live. **Saves** (version 4) hold both guardians; older saves load
  and a copy is kept as `.before-phase3`.

### Balance
- Every tool is at least as strong new as the one before it with all its runes.
- How hard the moss grips (`GRIP`) follows how many parts are clean, not which part it is,
  so any order works. Pixies are helped along (`pixie_ease`) to keep pace beside you.
- Pixies: count x mittens (load) x wings (pace), all in `slice/pixies.gd`.
- Model (`python3 tools/balance.py`): Guardian I about 3.4 h, Guardian II about 3 h.
  **Not verified by a person.**

- `--fit` shares what each part pays over the things that open for it (`PLAN`), then sets
  the grip so the part takes its `MINUTES`, and writes both into the game. The report
  proves that everything can be bought without catching a single surprise.
- The runes are not counted for Bodkin's jar.

### Keeping it lively (as built)
- **Rhythm** (`cleaning.gd`): steady work speeds you up, 20% at first and 80% with
  the last potion. The ring round the aim shows it. A rest or a walk lets it fade.
- **Thunderclap:** every few seconds of work ends in a clap that clears a ring.
- **Tenths:** every tenth of a side pays a little.
- **The Rain Potion** (`make_rain` in `slice/surprise.gd`; 950 magic, opens after 2 clean sides): F throws it up, it rains for 40 seconds and every tool bites twice as hard, and the bottle fills again in 4 minutes. It does not add to a natural rain.
- **Surprises** (`slice/surprise.gd`): golden moss, a mossling, warm rain,
  a lost hen, a falling star, one every 80 to 130 seconds of work (sooner with
  clover). All good; missing one costs nothing.
- **Loose moss** (`slice/pat.gd`, `pat.gdshader`): moss off the stone is ragged pads of tiny
  curled fronds with brown root under them, never spikes or bristles, and held by the hand from above. The same few shapes are
  the handful in your hand, the roll on a scraper, the top of the sack, what flies, heaps and
  the mossling. The coat on the guardian himself is the approved one (`shell.gdshader`).
- **Signs lie under the moss** (`slice/features.gd`): made on the stone when you come within
  45 m, below the lowest layer of the coat, so clearing it brings them to light bit by bit.
  At 75% bare a sign can be washed.
- **The mage walks** (`slice/wizard.gd` `go_to`, `slice/path.gd`): to a limb that is ready and
  home again, round whatever stands in between. Out of your sight he hurries.
- **Joints of the arm** (`slice/giant.gd` `_round_ends`, `_coat_knuckle`): both ends of wrist and
  elbow are worn round, down to a mossed boulder between them, so nothing juts out whichever
  way up they lie. The inside of the forearm used to be cut off with the torso; it belongs to
  the arm since save cut "3", and older saves are carried over (`moss_points2.json`).
- **The moss you see is the moss you get** (`slice/pieces.gd`): one flying piece for each unit that goes in the bag (bigger pieces for huge bites). Over bare stone nothing flies.
- **Vacuums pull a whirlwind** (`slice/whirl.gd`): it runs from the moss into the barrel, and the moss rides round it on the way in. Over bare stone it is only a thin draught.
- **Sprayers wash like a power washer** (`slice/jet.gd`): the nozzle points exactly at the crosshair. The first throws a tight pencil jet, the great one a wide flat fan; the water sheets out where it lands, and moss is knocked outward before it comes to you.
- **Moss answers the tool** (`slice/stir.gd`, `slice/stir.gdshaderinc`): the coat itself shakes, lifts, flattens, stretches or turns round the spot being worked, a little under hands, scrapers and brushes, a lot under the great tools.
- **Torn sheets** (`slice/sheets.gd`): from the vacuum up, moss comes away in pieces of the coat, starting exactly where it was cleaned at that moment. Water peels them back and blows them off; the vacuum stretches and swallows them; the Cyclone spins them in a tornado that thickens and flashes; the wind staff rolls them home on a gust; the Ancient and Sun staffs lift them whole and draw them down a stream into the tip (`slice/spell.gd` is the field round them). At most 48 at once, 18 on slow computers.
- Sheets and tufts together always show what was cleaned; loose crumbs are only dust. Speeds and prices do not depend on any of this. `tests/touch_test.gd` checks it for every tool.
- **Signs lie whole** (`slice/anchors.gd`): each was placed once by a script that checks all of its round lies on open stone.
- **Loading** (`assets/make_loading.py`, `tools_web.py`): the valley, the title, a bar and tips; the same picture opens the Windows build; the icon (`assets/make_icon.py`) is his own face from the game, half dug out of the moss.
- **What Osric left** (`slice/trinkets.gd`): one thing in each part (8 on the forest guardian, 7 on the mountain) and 8 more out in the valley round the first: behind the shop, in the town, down the lane, deep in the woods. A found thing opens in a window (`slice/reading.gd`) you close yourself; Bodkin takes it at his counter, says himself what he thinks, and hints at the next. 23 in all,
  telling what became of the last cleaner. It is wedged between his fingers or in a crease, on the
  side that comes up last, so the first is found after the first turn (`Trinkets.PLACES`). You see
  its shape under a coat of moss (`slice/relic.gd`): clean that off, press E to take it, and bring it
  to Bodkin, who pays about 75 seconds of work for it. Each one he has makes moss worth 2% more.
- **Oddities:** the wizard loses patience, there is a duck, Button
  can be petted, and moss grows on whoever stands still.
- **Less walking:** bigger bags, the wizard comes when a side is ready to turn,
  rune travel after the first part, and the last tenth of a side drops off by itself.

### How the tools look (as built)
- The three scrapers are our own (`assets/make_scrapers.py`): a blade a few
  millimetres thick, brass socket, turned handle. The rest is the equipment pack,
  its round parts shaded round (`assets/smooth.py`).
- `slice/finish.gd` gives every tool and bag its surface by material name: wood grain,
  brushed metal, leather, crystal with a slow swirl (`assets/make_finishes.py`).

### Known limitations
- The "partial roll" is a sit-up, not a roll.
- The head has a quiet-tool bonus, not a noise meter.
- Scale stays at 150 m; 250 to 350 m was not adopted.
- Frame rate on real hardware is unmeasured here; Settings > Show frame rate tells it.
- **Sixty a second** (`slice/pace.gd`): judges every 40 pictures and, when slow, draws fewer shadows and shells first and only then a little less sharply (never under 72%); comes back when there is time to spare. Boards stay sharp. `Always smooth` turns it off.
- **The mouse** (`slice/climber.gd`, `_watch_mouse` in `slice/main.gd`): slow pictures add movements up, so a big one is honest unless no hand could make it. If the browser refuses to lock the mouse, moving it (or resting it at the edge) looks around all the same.
- The eyes glide between physics steps (`climber.gd _process`); nothing else may set the player camera's position.

## Opening and first steps

A new game opens on the title. One click (browsers allow no sound before it)
plays the opening film, 104 seconds in the real valley with the real giant and people.
`Space` skips it at any moment, nothing is saved until it is over, and it ends behind your own eyes.

- **The script** is `slice/tale.gd`: the scenes, when each shot begins, the storyteller's words and
  when, music and air. Change timings and words there and nowhere else. `slice/film.gd` stages it,
  `slice/intro.gd` shows words, bars, black and title, and handles skipping.
- **Scenes**: guardian (the village before the moss; he turns gargoyles back with one hand), tea (he waves with his palm to the people; a
  flower, and the biggest cup they had), map (the evil wizard picks a spot for his tower), curse, nap
  (years pass over him; the tower and its gargoyles), hero (you, the noticeboard and your empty hands), title.
- **Voice**: 23 lines in `assets/narration`, spoken by ElevenLabs through `assets/make_narration.py` (words from
  `tale.gd`; the key only ever in `ELEVENLABS_API_KEY`, never in the game). Music and air step back while he talks
  (`music.under`, `film.hush`). `takes/` keeps each line as spoken; `fit` paces them again for nothing.
- **Music**: `scheme`, `curse`, `years` and `reveal` are written to the second for their scenes and never loop.
- **The curse**: he stands with his heels where they lie when you clean him (`Film._topple`), catches the beam in
  both palms, and goes over backwards into that very place while the moss closes over him. No cut, no swap.
- **His size is never changed.** He stands or sits at the size he is played at; the cup is a real cup.
- Before the curse the town is clean, whole and lit (`Film._before`, `Mossy.show_bare`); both are only a look.
- **To see it again**: `FILM=1` or `FILM=curse` in the environment, or `F9` in the test build, where 1 to 7
  jump to a scene. `tests/film_test.gd` plays it all and leaves it in the middle of every shot.
- The noticeboard (`slice/board.gd`) stands by the road in the game too. "Cleaner wanted" hangs there only in the film: you took it.

**The plan** (`slice/plan.gd`): the film shows no cauldron and no stand at all (`Film._gear`), because nobody
had thought of them yet. Once you stand in the valley the town wizard greets you and tells you his plan in 40 seconds: he
found magic in the moss, so it will be cooked, not thrown away; the first cauldron appears out of nothing, then
all the others; magic buys tools at Bodkin's; the giant wakes when he is clean; then there is that tower. `Space`
skips it. It comes once, for a new game; an older save simply has its cauldrons.

**Grunts**: nobody speaks aloud in the game. Whoever you speak to utters a little noise first, once: a hum, an "ohh", a
chuckle (`Sfx.grunt`, `assets/make_grunts.py`): five for the wizard and for Bodkin, and men, women and children of the town
in slightly different pitches each. **The scrapers** sound of a thin steel blade on grainy rock, kept soft between 2 and 5 kHz.

**The tower** (`slice/tower.gd`) stands on a far peak north of the valley, black at any hour, with one eye for a
window. Gargoyles fly out of it and home to it (`mouth()`), and the eye flares when they leave. Its light goes out when the giant wakes.

Then the wizard is your guide: he walks ahead to where the job is and says what comes next (`Tutorial.GUIDE`).
With moss in your bag, E pours when the cauldron is nearer than he is.
`slice/tutorial.gd` gives ten first steps on a small note under the bag, which folds
to its title after 14 seconds (`H` opens it and points the way). A step ends when the
thing is done, `T` skips the rest, and the save remembers the step.
The order is: go, pull, fill, pour, buy, **clean**, **ask**, wash, turn. Nobody mentions signs
until you have uncovered one yourself. It is only a strange mark then; the wizard
tells what it is (that washing them off may let him speak to the giant) and gives you
the moon sponge. Without the sponge a sign cannot be washed.

## Screen and prices
- `slice/look.gd` holds every font, colour and shape; `hud.gd` is the play screen, `shop.gd` the workshop. Change the look there, never in the screens.
- The play screen is one system: one dark leather board, three sizes of words (`BIG`, `WORD`, `SMALL`; nothing smaller than 16), one size of tile. Gold means "this one" or "you can have it now". Parchment is only for what people say and what you find. What is no use now is hidden: what to do fades after nine seconds (H brings it back), the next upgrade waits until the first steps are over.
- Fonts: Fredoka (titles, buttons, the logo) and Nunito (everything else), under the Open Font License (`assets/fonts/`).
- Prices live in `tools/balance.py` and are written into `upgrades.gd` with `--fit`. A price never falls along the list, so every shop list runs from cheap to dear.
- The cauldron is the Meshy model made ready by `assets/prep_cauldron.py`; the brew is made in `slice/brew.gd`.

## The town, the valley and the tools in hand
- **Time has passed.** The curse fell some years ago. Nobody has mended or cut back anything since: moss on the roofs, ivy on the walls, grass between the cobbles, brambles over a cart someone left.
- **The road** (`slice/town.gd`) runs from the workshop past the square, down a crooked street of timbered houses and out of the valley, with a lane off it. It is painted into the ground, so grass keeps off it.
- **The square** (`slice/village.gd`): six ruins until the town's six stages rebuild them as a bakery, well, smithy, market, windmill and hall. New work is clean of moss; that is how you see it is new.
- **People** (`slice/folk.gd`): fourteen kinds. They walk, stop to look at him, talk in pairs and wave when you come near.
- **The valley** (`slice/thicket.gd`): bushes, ferns, brambles, saplings, tall grass, mossy rocks and low rises. Only low plants grow against him, so he can always be seen and reached.
- **Mossy houses** (`slice/mossy.gd`): the moss has got to every house in the street, a few more square metres on some than on others. It is his moss: same tools, same hardness, same magic. **Nobody ever says so**: no hint, goal or map mark. Once you begin on a house the board shows how it is coming on; the last 4% comes off by itself, as on him.
  A coat is worked out once per design by looking at it from above and four sides, and grown differently on every house. Sticky boots hold on houses too (layer `HOUSE`, which nothing aimed can hit), so roofs can be reached.
- **Thanks:** each family gives a pouch of magic and a present (`slice/presents.gd`), its windows light up, its chimney smokes and a wreath hangs on the door. From the third on there is a plum pie on a doorstep every morning (25% more magic for two minutes). For the whole street, the **Golden Broom** (`slice/broom.gd`, B): fly where you look.
- **Osric's cottage** (`slice/cottage.gd`) stands empty by the road. Clean it and it is yours: tools bought from Bodkin hang on the racks (E takes one down), potions, boots, bags, spices and pixie jars stand on the shelves, presents find their places, and at night you can sleep until morning.
- **Whose house it is** (`slice/owners.gd`): when a house is clean its owner comes out of the front door with a parcel and waits there, saved with the game, a pink parcel on the map. Talk to them (E): thanks in their own words, then the gift and its magic. At Osric's cottage his old neighbour has the key; it opens only once you have it. The Golden Broom leans by the door of the last owner of all, who puts it in your hands while the neighbours cheer. Nothing is given out of thin air.
- **Found and given things** come on a small parchment card at the foot of the screen (`slice/reading.gd`), the thing turning in a round brass window. They are built with `slice/craft.gd`: worn edges, and real glaze, brass, wood, leather, wool and straw. The portrait is made by `assets/make_portrait.py`.
- **The grappling hook** (`slice/hook.gd`): Q whirls it round on its rope (held, for as long as you like, so you can aim), then it is thrown, the rope snaking after it (`shaders/rope.gdshader`), bites with chips and dust, snaps taut, and you haul yourself in hand over hand until your boots hold. Q or Space on the way lets go and you fly on. Aimed at nothing, it falls short and comes back. The same hook hangs in the shop and in your cottage.
- **Clean at last** (`slice/golden.gd`): when a whole piece of a guardian (both sides) or a house is done, gold runs over it for a second, bursts into shards and the curse goes up in dark wisps.
- **Pip** (`slice/helper.gd`): once six families have thanked you, a child with a broom runs up to you and asks to help. Say yes and Pip sweeps house after house, walking round them, as high as a broom reaches (1.35 m); the moss is yours. Pip never finishes a house: the high parts and the last 14% stay for you. Still nobody tells you to clean one.
- **Making it:** everything is built in code from small painted pieces (`slice/kit.gd`, `slice/houses.gd`). Far houses use a plain copy.
- **Tools** (`slice/handling.gd`): each has a motion of its own. A stroke or a spell takes exactly as long as before, so the balance is unchanged; a scraper cuts only on the way home, and a staff looses a third of the way in.

## Title, days and nights, music, and what you carry (as built)
- **Title:** opens over a slow view of the valley. Continue or Play, Saved games (three places), Settings (music, sounds, mouse, view, picture quality, always day, full screen). Esc pauses and saves. "Remove" only sets a save aside under another name; it is never erased.
- **What you carry:** the top left shows the cauldron with your magic, and under it the very sack or backpack you own. Moss wells up in it in five steps from empty to full, and pushes up the flap of a backpack. Once moss turns to magic by itself there is no bag to show. No bottles or jars: moss goes in sacks and packs, magic in the cauldron.
- **Pictures:** `assets/make_pictures.py` renders every item, the cauldron and the filling bags from the 3D models. The bare hands are the player's own (`assets/make_hands_picture.py`).
- **Days:** a full day takes 15 minutes. The night is bright blue moonlight with a lamp of your own, town lamps, lit windows, fireflies and faintly glowing moss, never too dark to clean by. "Always day" turns nights off. He always wakes at sunrise.
- **Music:** one lullaby in four settings (title, day, night, raid), written for the game by `assets/make_music.py`, one piece flowing into the next: there is never a silence.

## How the tools sound (as built)
Every tool has a voice of its own, made by `assets/make_voices.py` (noise and a few tones; no recordings), soft at the top and set equally loud to the ear.
- **Strokes** (`scripts/sfx.gd`, several of each, never the same twice running): gloves creak and tear, the brush goes shh one way and shuh the other in time with your hand, scrapers drag, catch and ring, and the curl of moss flops off the blade. A runed scraper hums with its runes. The sponge squelches and squeaks.
- **Runs** (`scripts/hum.gd`): rotary brushes, vacuums and sprayers start up, run as long as you hold and die away, with a second sound over it for what they do: grit under the brush, moss up the pipe and swallowed, water on the stone.
- **Staffs** draw breath, then let go: a gust, low voices from the ground, a warm chord.
- On bare stone everything is lighter and thinner, so you can hear where moss is left.
- **Browser:** the Music and Sound buses are in `default_bus_layout.tres`. Never add a bus while the game runs: in the browser it lands before the main one and everything falls silent (this was so until now). Nothing relies on a looping sample either; copies overlap.
`tests/voices_test.gd` listens to all sixteen. A new tool needs a voice too.

## Bodkin's counter (as built)
E at the stand locks the view on his counter (`slice/counter.gd`). On his left are five kinds: **Items** he takes off the rack behind him (`slice/rack.gd`; what you buy leaves its place empty), **Abilities** are potions he sets down, **Bags** and **Pixies** (in jars) come up from under the counter, and **Runes** turn round the tool they are for. The chosen thing turns in the air while he rubs his hands and looks from it to you. Every ware is made in `slice/wares.gd`. There is no other way to buy: he is the shop.

## Keys, controller and deeds (as built)
- **One layer** (`slice/controls.gd`) turns controller buttons and changed keys into the key the rest of the game knows, so nothing else asks where a press came from. Texts write `{E}`, `{Space}`, `{B}`; what is printed is the key or button of the player's own. Caps on the screen change the moment you touch the other device.
- **Controller:** sticks walk and look, RT clean, A jump and yes, B back (Golden Broom outside), X use and talk, Y portable cauldron, LB RB tools, LT hook, L3 run, R3 what is left, View map, Menu pause. In menus the cross or stick moves the bright frame.
- **Settings, Keys and controller:** every key and button may be changed; a taken one changes places. Stick speed, up and down swapped, rumble.
- **Deeds** (`slice/deeds.gd`): 24, looked up from what is so, so older saves get theirs at once. Kept beside the saves (`..._deeds.json`), never taken away. Icons for Steam in `store/steam` (`assets/make_deeds.gd`). With the GodotSteam addon in the build they are reported to Steam under the same ids; without it nothing changes.

## What the signs hold (as built)
`slice/keepsakes.gd` has a real object for each of the thirteen keepers' things: washed free, it rises out of the sign and then comes on the parchment card. A washed flame sign carries a stone bowl with a fire that stays lit, a breathing sign a stone lip with the wind to be seen in it, and thorns stand round a root sign until it is clean. Old gold shows in every washed carving, so what is done can be seen from afar.

## Solid things
What a building is made of also makes it solid: `Kit.block`, `round_block` and `hull`, gathered while it is drawn and made real by `Kit.harden`. `tests/solid_test.gd` walks and jumps into the stand, houses, ruins and rebuilt town from sixteen sides and fails if the eye ever comes inside anything.

## Bodkin's spell (as built)
- When you own everything he sells (the last things are sold at the Mountain Guardian) his jar is full. Buy the last one at his bench and it starts as the shop closes; buy it anywhere else and he waits for you to come. Older saves that already own everything get it on their next visit. Never during a raid.
- `slice/beauty.gd` is the scene, 32 seconds, Space skips: he hugs the jar, carries it outside, draws a ring of runes, the day goes dark, the magic streams up round him, he rises and turns, and at 18 seconds he comes down handsome in a new morning. Neighbours cheer, Button the cat stares, he bows to you. It has its own setting of the lullaby (`spell` in `make_music.py`), which lands on the change.
- Afterwards he stays that way (saved the moment he changes): straight back, long chestnut hair, a cape, the wart now a beauty mark, new lines, a bow instead of a hop. The jar is empty and the cracked mirror is mended.
- Light swells once and slowly at the change; it never flickers.

## The dragon and the waking (as built)
- Ask the wizard to wake the clean giant and `slice/rescue.gd` plays, 50 seconds, Space skips. The wizard says the words in the dark before dawn; the evil wizard's dragon, which felt the curse break, comes over the mountains, sets four roofs alight and hangs over the crowd. His eyes open. His right hand comes down between the flames and the people. "NO." It goes for his face and his left hand knocks it over the mountains. He leans down and blows the fires out, the sun comes up, and his first words to the town are "Good morning." Then the pull-back over the valley and the last panel, as before.
- It is the pay-off for the gargoyle raids: all game long nobody could stop them, and now somebody can.
- `slice/dragon.gd` is one skinned mesh grown in code, 28 bones (jaw, neck, tail, wings, legs). `giant.gd` gained `reach()` (shoulder, elbow, hand to a place) and `_lean`; only awake does he use them.
- Its own music, `dragon` in `make_music.py`, lands on the eyes, the hand, the blow and the sunrise, and ends on the lullaby played wide awake.
- Awake he now holds his head up and keeps his open eyes when you come back to a saved game.
- Saved only when it is over: close the game in the middle and it is still to come. The Mountain Guardian wakes without a dragon.

## How it is drawn, and signs of life (as built)
- **Graphics: Low, Medium, High** (`slice/quality.gd`, in the settings; Medium in a browser and High on a computer until you choose). It sets how far shadows reach, how many of the eight moss layers are drawn near, at mid distance and far off, edge smoothing, how far plants show and how many real fronds stand near you. It never changes the game or the save.
- **Far things are simple.** The forest is in blocks with plain crowns and no shadows outside the clearing; grass, plants and people each have a plain far version or stop at a distance. The opening view went from 5.4 to 2.4 million triangles.
- **Sounds are baked** into `assets/sounds.res` by `assets/make_sounds.gd`: run it again after changing a sound. Loading is about 4 seconds shorter.
- **Fronds** (`slice/fringe.gd`): real tufts stand in the moss within 7 to 10 metres of you and go when that spot is cleaned.
- **Stone** shows grain, chips and hairline cracks close up, and what water has touched (sprayers, the moon sponge) is wet for 13 seconds; hands and dry tools never change its colour. Crust has broken edges.
- **Ground**: turf, bare earth, small stones, clover; grass and bushes bend away from you.
- **Air** (`slice/air.gd`): mist at dawn, shafts of light, pollen.
- **Signs of life** (`slice/alive.gd`, `slice/bird.gd`): his chest rises while nobody stands on it, the fingers of a mostly clean hand curl in a dream while you are far off, and up to nine birds come to bare stone and leave when you come near.
- **Never change the import settings of `assets/giant` or `assets/turtle`.** A save names each clean point by its number, and other settings renumber them. `tests/fun_test.gd` watches this.

## The wizard's box, and never being stuck

- Everything the wizard says stands on his own parchment (`slice/speech.gd`, `slice/speech_box.gd`). Speaking to him
  is line by line with E; what he calls out hangs under the job at the top of the screen.
- You only stand up where there is room (`climber.gd`, `fits`), the eyes never pass through his stone, and whoever is
  shut in, or tries three ways in vain, is put back where they last moved freely. `tests/trap_test.gd` climbs all
  over one piece of him to prove it.
