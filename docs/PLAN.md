# WRONG WORLD: jam plan (OpenGame Game Jam #1, 2nd entry)

**Hard deadline: built, deployed and submitted by Mon Dec 15, 2026.** Target: deploy a release candidate Dec 13 and submit Dec 14, which leaves a day spare.
Branch: `jam/opengame`. Build on what's there (prototype + `src/evolve.js` genome/species registry). Do not rewrite from scratch.

---

## 1. The game in one paragraph
You are a god who cannot touch the world, only rewrite its laws. Every creature carries a genome, and the laws you set decide which traits survive. Over generations, life visibly evolves into new species with their own names, sprites and family trees. Each world asks for **specimens** ("a flying predator", "something that eats crystals"). You can't design them. You have to create the conditions that make evolution produce them, without wiping out the lineage you need.

**Judging criteria → what covers each**
| Criterion | Covered by |
|---|---|
| Originality | You only control laws, and evolution is the puzzle |
| Depth | Interacting laws, branching lineages, permanent extinctions, eras, Bestiary |
| Fun | The first law changes the world within 10 s; first new species within ~2 min; Daily World |
| Performance | WebGL2 instanced renderer, sim in a Worker, budgets in §6 |
| Visual fidelity | Hand-made pixel art (§4), lighting, weather, law-activation ripple |

---

## 1b. Modes (revised Dec 3: sandbox first)
- **PLAY (sandbox, the default)**: goes straight into the world. No lineage pick, no Influence, no slots, no game over. Free laws with the `-`/`+` strength dials.
  - Start with 6 laws (Eternal Night, Burning Birth, Fever Forest, Endless Hunger, Immortality, Accelerated Evolution; evolution has to be there from the start or no bounty can be solved). Codex discoveries and claimed bounties unlock the rest, plus new **world types** (Archipelago, Highlands, Frostland, Badlands). All unlocks are saved.
  - **Bounties** (the specimen requests) sit in a side panel as optional goals. Each claim unlocks a law and records the species. **Bestiary completion (50 species) and the Codex (22 discoveries)** are the long-term goals.
  - If everything dies there is no game over: the game offers to reseed from the ancestor blob, keeping the laws.
- **CHALLENGE**: the 4-era scored run (lineage pick, Influence, slots, disasters with warnings, specimen requests with hold times).
- **DAILY WORLD**: the Challenge on the date's seed, and the scored leaderboard (`daily`). `best_run` is the Challenge leaderboard.
- Jam track: Simulation & management.

## 2. Core loop (Challenge mode)
1. **Read requests.** A world opens with 3 specimen requests and the current era.
2. **Set laws.** Toggle laws into limited slots (3 at start, +1 per era). Each law has a strength dial. Laws cost **Influence** per minute.
3. **Watch and adapt.** Populations drift, branch, compete and go extinct. Inspect any creature to see its genome and lineage.
4. **Claim specimens.** When a living species matches a request, click Claim to earn Influence and new laws. The species is recorded in the Bestiary.
5. **Era change** (about every 3 min): a disaster arrives (comet / ice age / plague / rival god's law), along with new requests. A run lasts 4 eras (about 12 min). Final score = specimens + surviving biodiversity + speed.

**First minute (scripted on world 1 only):** The camera opens on a herd. The hint is "It's cold up north. Make it warmer?" The player toggles Frozen Sun off or inverts it, the law-activation ripple plays, snow melts, and the herd spreads out. By about 90 s the first fur variant branches off and gets named ("*Herbula lanata* has emerged!") with a Bestiary toast. That shows the evolution hook in the first two minutes.

## 3. Systems (what to build or extend)
- **Genome** (`evolve.js`): size, diet (plant/meat/crystal/ash), speed, heat tol, cold tol, skin (smooth/fur/scales/shell/crystal), eyes (normal/large/glow), glow, wings, fins, legs (stub/long/none). Mutation on birth. Selection comes only from the existing sim rules plus laws, never scripted.
- **Speciation:** cluster by genome distance. Above a threshold, branch into a new species with a generated Latin binomial (genus from body plan, epithet from the dominant trait). Track the parent, so the lineage tree is free.
- **Phenotype → sprite:** the genome maps to a *combination of part sprites* (§4). The sprite is cached per species, so it costs nothing per creature.
- **Specimen requests:** predicates over species traits (e.g. `wings && diet==meat`, `diet==crystal`, `heatTol>0.7 && coldTol>0.7`). There's a pool of ~30, each world draws 3 per era, and they're tuned so every request is reachable.
- **Laws:** keep the existing 12. Add strength dials and slots, plus ~6 new laws aimed at evolution: Rapid Mutation, Long Night (season), Rising Seas, Crystal Bloom, Predator Plague, Gravity Halved (lets wings evolve faster).
- **Eras and disasters:** 4 scripted disaster types, plus a randomized order per seed.
- **Bestiary and Codex:** every species ever produced, with its sprite, genome bars, discovery time and family tree (simple left-to-right tree drawing). Codex = named law-combo phenomena (keep the existing 12, add ~10).
- **Daily World:** seed = date, same requests for everyone, with an OpenGame leaderboard (score + time).
- **Save:** localStorage for Bestiary/Codex unlocks and settings. Wrap it in try/catch.

## 4. Art (made on Jafet's PC with Claude; style refs in `docs/ref/`)
Rules: 16px terrain tiles, one locked palette (keep it ≤ 32 colours, define it in `docs/PALETTE.md`), light from the upper-left, a 1px dark outline on creatures and props, no anti-aliasing, and every PNG at its native pixel size (the renderer scales with integer nearest-neighbour). Camera: top-down with a slight 3/4 tilt (props and creatures have height and are Y-sorted).

**Terrain** (seamless tiles; 47-tile blob or 16-tile Wang autotile for edges)
- Deep water, shallow water, foam edge, sand, grass, dark grass, rock ground, crystal ground, scorched ground, snow, ash
- South-facing cliff band (brown, 4 variants), water animation (3 frames), river tiles

**Props:** conifer (3 variants + burnt + snowy), bush with berries, boulders (3 sizes), mountain chunks (2–3 large sprites), crystal clusters (S/M/L), flames (4-frame loop), ash/ember particles, rain/snow/blood-rain drops.

**Creatures (modular, so evolution can mix parts).** Two body plans with a 32×24 canvas and shared anchor points:
- **Grazer:** base bodies smooth / fur / spotted-glow / ash-shell / scales; heads (2); antennae (optional); legs stub ×2 frames
- **Stalker:** base bodies smooth / crystal-back / scales; heads fox / drake / fish; legs long ×4 walk frames; tails bushy / curl / fin
- **Add-ons:** wings (folded + 2 flap frames), dorsal fins, glow-eye overlay, glow-spot overlay
- **Colour:** parts are drawn in a neutral 4-shade ramp and recoloured at load time to the species ramp (green, white, teal-night, ash, rust, dusk, rose, aqua…). Recolouring is a palette swap, not tinting.
- **Animations per creature:** idle (2), walk (2–4), eat (2), death (3), plus emote bubbles (!, ♥, zZ, ?).

**UI:** law cards (icon + frame, on/locked/active states), request cards, Bestiary page, era banner, Pixel Operator font (already in the repo).

**Asset checkpoint:** show Jafet the creature sheet next to the in-game render at actual zoom before drawing everything. Visual feedback goes in rounds.

## 5. Visuals and feel (in the renderer, cheap)
- Day/night colour grade (a LUT or a few uniforms)
- Light map at 1/4 resolution: fire, crystals and glowing creatures add coloured light, quantized to 3 steps so it stays pixel-crisp
- Law activation: a palette ripple expanding from the screen centre (0.6 s), a soft chime and a small screen nudge
- Weather particles (pooled), smoke above fires, and footstep dust only on screen
- New-species moment: a short zoom/highlight on the first individual, a name card and a Bestiary toast
- Audio (small): ambient bed per biome, law-on/off sounds, new-species jingle, era-change sting. Use WebAudio and unlock it on the first click.

## 6. Performance budgets (non-negotiable)
- **60 fps** on an integrated-GPU laptop at 1080p (the OpenGame check is a 45 fps median). Track p95 frame time, not just average fps.
- Sim in a **Web Worker** on a fixed tick, transferring typed arrays. It must not stall the frame at 10x speed.
- **WebGL2 renderer:** terrain in static chunk meshes (rebuilt only when tiles change), creatures/props as one instanced draw per atlas, ≤ 30 draw calls per frame.
- Hard cap of 2,000 organisms (graceful culling of the oldest/weakest).
- Download < 10 MB (the platform limit is 50 MiB), playable < 3 s on a cold load, first frame immediate with a loading screen, peak memory < 300 MB.
- Use the `opengame-performance` skill and measure before each deploy.

## 7. OpenGame
- `npm i -g @opengamehq/cli` → `opengame setup` → read the CLI's AGENTS.md, https://opengame.io/for-agents.md, https://docs.opengame.io/llms.txt, https://docs.opengame.io/reference/limits
- Skills: `opengame skills add .`, then use opengame-sdk, -performance, -depth, -jam, -deploy, -quality-bar.
- SDK: `og.init()` within 4 s, player name in the HUD, leaderboard `daily` (score) and `best_run`, achievements (first species, 10/25/50 species, each Codex phenomenon, each disaster survived; ≤ 100 total), events (`level`, `result`, `fps`, `duration_ms`).
- `opengame.json`: title "Wrong World" (3–40 chars), tagline (≤ 140), description (40–500).
- Check the jam's tracks and rules with `opengame jam` before choosing a track.
- **Never deploy or publish without showing Jafet the build and title and getting an explicit yes.** Only 5 deploys per 24 h, so batch the fixes.

## 8. Schedule
| Day | Deliverable |
|---|---|
| Dec 3 | Branch audit, PLAN in repo, WebGL2 renderer skeleton + Worker sim, palette locked |
| Dec 4 | Genome → phenotype → part-sprite composer with placeholder parts; speciation visible on screen |
| Dec 5 | **Vertical slice:** 1 world, 6 laws with slots, 3 specimen requests, claim flow, first-minute script. Screenshot to Jafet |
| Dec 6 | Final terrain tiles + props in, autotiling, lighting map, law ripple |
| Dec 7 | Final creature parts in, recolour ramps, walk/eat/death animations |
| Dec 8 | Eras + 4 disasters, Influence economy, request pool (~30) |
| Dec 9 | Bestiary + family tree, Codex, 6 new laws |
| Dec 10 | Daily World, SDK: leaderboards, achievements, events; save/load |
| Dec 11 | Audio, weather, juice pass, UI polish, title screen |
| Dec 12 | Balance (seeded bot runs: every request reachable, runs ~12 min), perf pass on a low-end profile |
| Dec 13 | Bug bash, accessibility basics (rebindable keys, colour-blind-safe request icons) → **deploy RC to private preview** with Jafet's OK |
| Dec 14 | Fix the preview findings → **submit to the jam** with Jafet's OK |
| Dec 15 | Spare day for an emergency fix only |

**Cut list if behind (in this order):** new laws → disasters 3–4 → family tree view → audio beyond the core 4 sounds → Daily World leaderboard (keep the run leaderboard).

## 9. Working agreement
- Show screenshots at every checkpoint. Jafet gives visual feedback in rounds.
- Commit small, on `jam/opengame`. Keep `tools/sim_test.js` passing and add tests for speciation and the request predicates.
- Don't hand-generate art procedurally in code. Art comes from the PC pixel-art sessions into `assets/`.
