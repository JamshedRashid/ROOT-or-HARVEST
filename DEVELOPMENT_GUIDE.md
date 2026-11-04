# Harvest development guide

The game separates content definitions, gameplay behavior, scene assembly, and assets. Ordinary new crops, goods, recipes, and buildings using an existing behavior can be added through resources and assets. A new mechanic or profession still needs its own implementation; there is no need to rewrite unrelated systems.

## Where things live

| Folder | Purpose |
| --- | --- |
| `Content/Crops` | Crop prices, growth, yield, and output item |
| `Content/Items` | Goods, selling/import prices, storage category |
| `Content/Buildings` | Construction cost, footprint, materials, menu category, recipes, storage |
| `Content/Recipes` | Production inputs, outputs, and duration |
| `Content/Visuals/Crops` | Crop colors, shape, or four custom growth-stage scenes |
| `Content/game_catalog.tres` | Explicit registry of available buildings and goods |
| `Scripts/Data` | Resource definitions and catalog validation |
| `Scripts/Crops` | Shared growth, appearance, and environmental influence |
| `Scripts/Buildings` | Building, production, storage, tree, pond, and livestock behavior |
| `Scripts/Buildings/Placement` | Placement, preview, selection, and confirmed removal |
| `Scripts/Characters` | Worker jobs, movement, player controls, and character appearance |
| `Scripts/Economy` | Inventory, delivery services, boat trading, and pricing |
| `Scripts/World` | Grid, camera, and landscape |
| `Scripts/Persistence` | Save/load and compatibility |
| `Scripts/UI` | Town interface, menus, layout, and inspector |
| `Scripts/Multiplayer` | Authoritative economy and network scene node |
| `Scripts/Multiplayer/Requests` | Room, job, and sandbox requests |
| `Scripts/Multiplayer/Client` | Client interface, action board, and world replica |
| `Scripts/Multiplayer/LocalTest` | Isolated one-person test server |
| `Scenes` | Game, interface, multiplayer, crop, building, and audio scenes |
| `Assets` and `Assests` | Existing artwork; the legacy spelling remains to preserve imports |
| `Tools/Previews` | Development rendering tools, separate from gameplay |
| `Tools/Server` | Dedicated server entry point |
| `Tests` | Integration checks and test runners |

## Add a crop

1. Duplicate an `ItemData` resource in `Content/Items`. Give it a unique stable `item_id`, display name, prices, icon, and storage category.
2. Duplicate a `CropData` resource in `Content/Crops`. Set a unique `building_type`, name, cost, footprint, growth time, harvest amount, and the new `produced_item`. Keep the shared Crop scene. Use menu category `Fields`.
3. Duplicate a profile in `Content/Visuals/Crops` and adjust colors and shape. Alternatively supply exactly four nonempty `PackedScene` entries in growth-stage order. Assign this profile to the crop. All current catalog crop models have ground-level origins and use `ground_rooted = true`: the shared visual alignment compensates for preview height and legacy saved root heights without moving the building. Keep that setting for new ground-origin models. Use `stage_offset` with `ground_rooted = false` only for models deliberately authored around a different origin.
4. Add the item to the catalog's `produce` array and the crop to `buildings`. Registration makes the crop available to the menus, inventory, farmer, market, and saves.
5. Run the checks below, then playtest placement, growth, delivery, trading, and reloading.

`Tests/content_extension_integration.gd` exercises a previously unknown crop through the shared farmer and save systems. It also verifies menu/storage metadata and duplicate-ID validation.

## Add a recipe or production building

Duplicate a `RecipeData` resource, choose a stable recipe ID, and configure positive quantities for known input and output item IDs and a positive duration. Add it to an existing building's `recipes` array.

For a new production building, duplicate production `BuildingData`, set a new stable ID, costs, footprint, and category, and keep an existing scene using `ProductionBuilding`. Supply an optional `visual_scene` for your own model and register the building in the catalog. Existing batch scheduling, ingredient accounting, storage reservations, save/load, and production controls are shared.

For new storage, reuse the StorageBuilding scene. Choose `storage_category` and `storage_slots`; construction adds capacity only to that category. The shared starter capacity remains 50 per category. A new category is a new mechanic requiring coordinated inventory and interface changes.

## Characters and new mechanics

Worker behavior is in `Scripts/Characters/farmer.gd`; job discovery and reservations are in `farm_work.gd`; appearance is in `voxel_farmer.gd`. The current six professions have explicit responsibilities and multiplayer validation. A new profession requires adding its behavior, authority checks, UI choice, and tests. Changing appearance alone does not require changing the economy.

## Keep compatibility and responsibilities clear

- Keep existing content IDs stable. Saved villages refer to IDs, not display names. Change names freely; renaming IDs requires a save migration.
- Keep `.gd.uid` sidecars with scripts and preserve scene/resource UIDs when moving files.
- Register new goods before recipes or crops reference them. `GameCatalog.validate()` reports invalid IDs, references, prices, storage definitions, recipes, and growth-stage sets.
- Scene nodes retain state and their public API. Focused helper modules receive their owner as `ctx` and implement one responsibility. They do not own independent game state.
- The network node retains RPC declarations and signatures; request helpers execute validation and authoritative actions. Client display code must not award money or mutate authoritative saves.
- Complete jobs award labor pay once; exports enter the shared vault. Personal upgrades use personal earnings; village works use shared funds. Loans and player transfers remain disabled.
- Update tests when behavior intentionally changes. Do not change expectations merely to hide a regression.

## Verification

Open the project in Godot and allow its import scan to finish after moving files. The main scene is `Scenes/UI/MainMenu.tscn`; solo gameplay is `Scenes/Game/main.tscn`; Friends' Valley is `Scenes/Multiplayer/FriendsValley.tscn`.

Run a single check with Godot's headless mode and `--script res://Tests/content_extension_integration.gd`. The regression runner is `Tests/run_regression_tests.py`; the dedicated-server connection runner is `Tests/run_valley_network_tests.py`. Both currently configure the local Godot executable in the runner, so update that path on another machine. A successful check must contain its zero-failure result and no script errors, even if Godot exits successfully.

Automated local checks do not replace a real-device playtest. Public always-online hosting and the Windows/iOS device builds remain separate work.

## iPhone builds with Godot 4.7.2

After installing the matching Godot export templates, run
`python3 Tools/Build/patch_ios_template.py` from the repository root. The iOS
preset uses the generated ZIP for both debug and release. Keep the generated
ZIP in the ignored `build-staging/` directory.

Export into a fresh directory, open `FriendsValley.xcodeproj` in Xcode, and
select the development team and connected iPhone. The custom template supplies
two SDL device helpers missing from the Godot 4.7.2 iOS archives
([Godot issue #122549](https://github.com/godotengine/godot/issues/122549)).
When updating Godot, test the matching stock iOS template and clear both custom
template settings once the stock build links.
