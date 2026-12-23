# WrongWorld / Don't Wake Him — Equipment & Ability Asset Pack

43 original procedural Blender models inspired by your approved concept sheet.
The models use actual geometry, editable components, and shared PBR-style materials, rather than textured planes or traced 2D icons.

## Contents

- `WrongWorld_Equipment.blend`: editable source, with one named collection and root Empty per item. Open **WrongWorld | Asset Library** to edit models. Switch to **WrongWorld | Reference Sheet** for the arranged preview scene. The collections are marked as assets.
- `glb/`: 43 standalone binary glTF files, one per reference item. Each has a centered base origin and named root.
- `WrongWorld_Asset_Preview.png`: the actual Blender-rendered asset grid.
- `build_assets.py`: deterministic procedural source generator for Blender 4.3+.
- `manifest.json`: exact file names, mesh object counts, dimensions and evaluated triangle counts.
- `reference.webp`: the approved visual reference provided by the user.

## Godot integration

1. Copy the required GLB files into a folder inside your Godot project, e.g. `res://assets/equipment/`.
2. Allow Godot to import them as scenes; instantiate the relevant GLB in your tool or upgrade preview.
3. Adjust the root's transform and scale for the player's first-person camera or the world. Blender units are design scale, not calibrated to the existing giant.
4. Keep the current gameplay hit-detection and tool logic separate from the models.
5. The pieces are intentionally separate for editing and possible future animation (brush housing, nozzle, handles, hose, wings, crystal, etc.). For a static in-world prop, merge meshes or batch surfaces by material if profiling shows excessive draw calls.
6. Magic inlays have emission values; configure glow in the game if desired. The magic lenses are opaque stylized materials, not true refractive glass.

## Important limitations

These are a first pass at the three-dimensional asset family, not production-rigged character models or precisely reconstructed models from the 2D image. The materials are procedural solid colors; they are not texture-baked. No animations, UV texture atlas, collision bodies, custom LODs or first-person hand rigs are included. The reference has both physical equipment and symbolic ability icons; items such as Dexterity, Quick, Levitation and Sprint are sculptural representations rather than standalone gameplay systems. Winged items and pixie clusters use static geometry. No Meshy credits were used.

## Regenerate

From this directory:

```sh
blender -b -t 8 -P build_assets.py
```

The script rebuilds the blend file, GLBs, manifest, and preview. Preserve any hand-edited version before regenerating.
