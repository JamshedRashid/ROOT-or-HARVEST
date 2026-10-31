# Friends Valley building preview collection

Open **Open Building Catalog.html** in a browser to see both packs together. It works offline. Click any image for a full-size render; use the number to choose. Shortlist checkboxes are temporary for this page session.

For interactive 3D: import/open this folder's own `project.godot` in Godot 4.7.2, then run it (F5), or open `Gallery.tscn` and press F6. The parent game ignores this folder through `.gdignore`, so open the preview project separately. Previous/Next or arrow keys browse 35 models. Drag with the left mouse button to orbit, wheel to zoom, Auto rotate to spin. Individual reusable PackedScenes are in `Buildings/` and carry proposed purpose/source metadata. `collection.json` maps each number to a scene and purpose. Rebuild custom scenes with `--script res://build_collection.gd`. Capture actual renders by running Gallery.tscn with `-- --capture-gallery`.

## Contents

- 01–20: custom modular Quaternius assemblies: four profession buildings; bakery, tea house, creamery, feed granary, storehouse, pantry, pottery, timber workshop, candy shop, rice mill, oil press, fermentation hall, pickle shop, fish kitchen, fisherman home and dairy market.
- 21–35: curated KayKit building models given proposed Friends Valley roles. These use original prefab geometry. Other colors and terrain/props remain available under KayKit for later choices; they are not counted as extra distinct buildings.
- `Kit/`: Quaternius glTF models/textures. Preview glTF materials have nonmetallic/high-roughness overrides and reduced normal strength to avoid inappropriate shine; original ZIP remains unchanged.
- `KayKit/`: original glTF models and textures; blue versions displayed for comparison, with other colors retained.
- `Renders/`: actual Windows/Godot Compatibility renderer captures; excluded from Godot import through .gdignore.
- Both original license files included; original archives in Downloads untouched.

## Scope and limitations

Nothing is registered in the game catalog, stores, placement system, production recipes or saves. Main scene, gameplay scripts and export settings are unchanged. Do not replace existing gameplay scenes with these visuals directly: selected models still need fitting to current grid footprints, collision hulls, interaction points and platform performance budgets. This pass assembles real reusable visual scenes and a gallery, not completed gameplay integration. The four profession mappings preserve their existing role intentions. KayKit mine, bank hall, meeting hall and watchtower are proposed future functions; they do not add mining, banking access, social systems or combat by themselves. Buildings with existing targets can be chosen as visual replacements later.

Interiors are not furnished, doorways are visual rather than walkable interactions, and windows/doors are static. Final assembly seams and close-up detail can be refined after selection. The kits have noticeably different art styles and scales; the viewer automatically frames each, while final in-game scales must be chosen. No physical Android/iPhone/Mac performance claim is made. The 35-scene load/render check runs on Windows.

The standalone preview project has no game autoloads and never reads or writes village saves. Its `.gdignore` keeps the collection out of the parent game import/export scan. Generated preview cache and import sidecars need not be distributed.

## Validation

All 35 scenes were loaded and captured with the Windows Godot 4.7.2 Compatibility renderer. All 397 glTF source files were checked for missing buffers/textures (none missing). The standalone verification script checks scene count, visible meshes, purpose metadata, corresponding renders and the parent ignore marker. Raw source packs were inspected; no game catalog/scene/script references to this preview folder were added.
