# WRONG WORLD palette (34 colours)

**Status: LOCKED (approved by Jafet, 2026-12-03). Changing a colour needs his OK.** Amended 2026-12-03 with his explicit OK: two ice colours added (`32 ice light`, `33 ice`) for snow, ice and frozen water. Derived by hand from the two style references (`island.png`, `creatures.png`) and tested by remapping both: every creature and the whole island keep their identity.

Rules: every sprite uses only these colours; light from the upper-left; 1px outline in `00`; no anti-aliasing. Recolouring creature parts is a swap between ramps below, never tinting.

![swatch](palette_swatch.png)

| # | name | hex |
|---|------|-----|
| 00 | outline | `#151728` |
| 01 | deep sea | `#222648` |
| 02 | rock dark | `#483f61` |
| 03 | rock mid | `#6e6485` |
| 04 | rock light | `#a89cb0` |
| 05 | snow/fur | `#f1efe0` |
| 06 | sea | `#1a517c` |
| 07 | teal | `#1d8495` |
| 08 | shallow | `#38a8b4` |
| 09 | foam teal | `#6fd0c0` |
| 10 | conifer dark | `#18514f` |
| 11 | conifer | `#2f6558` |
| 12 | grey green | `#4f7468` |
| 13 | olive | `#65883c` |
| 14 | grass | `#82a936` |
| 15 | grass light | `#aac847` |
| 16 | lime glow | `#d5f966` |
| 17 | sand | `#c29150` |
| 18 | sand light | `#dccb92` |
| 19 | earth dark | `#5b4333` |
| 20 | earth | `#8f5a3c` |
| 21 | earth light | `#b8763f` |
| 22 | fire | `#e76824` |
| 23 | flame core | `#ffd86b` |
| 24 | rose | `#a5435b` |
| 25 | rose dark | `#803846` |
| 26 | rose light | `#e8949a` |
| 27 | crystal deep | `#392160` |
| 28 | crystal | `#7a4a9c` |
| 29 | crystal mid | `#b866b0` |
| 30 | crystal light | `#e4bdea` |
| 31 | cream skin | `#f6d8a9` |

## Ramps (dark to light)
- Outline/sea: 00 01
- Rock: 02 03 04, snow/fur 05
- Water: 06 07 08 09
- Forest/grass: 10 11 12 13 14 15, glow 16
- Sand/earth: 19 20 21 / 17 18
- Fire: 22 23, burnt/rose: 25 24 26
- Crystal: 27 28 29 30
- Skin: 31

Test remap of the references: `palette_test.png`.
| 32 | ice light | `#cfe3ee` |
| 33 | ice | `#93bcd6` |
