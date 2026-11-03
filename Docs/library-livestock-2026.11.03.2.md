# Purchased livestock and sparse forest wildlife — 2026.11.03.2

Both Solo Village and Friends’ Valley use the updated buildings and store.

## Changes
- Separate adult purchases: Holstein cow, brown cow, goat, sheep, bighorn sheep, native 3D rooster, pigeon and turkey. Existing hen/Rocky/rooster/pigeon choices remain.
- Empty fenced cow/goat/sheep barns, level capacities 2/4/6. All animals are purchased. Goat and sheep barns reuse the supplied barn meshes with distinct colours.
- One feed and one water per housed animal per cycle; cows/goats produce milk, both sheep breeds produce wool. Timers remain 45/50/2160 seconds respectively. Turkey home holds eight separately purchased turkeys and retains its 3240-second cycle.
- Barn animals stay in separate grazing lanes, enter shelter before sunset and reappear in the morning. Turkeys stay in a fenced yard. Only chickens have village roaming routes; pigeons remain close to their loft.
- Duckling, Pekin duck and wild duck remain disabled Coming Soon cards. No frog spawns.
- Forest visits: red/arctic/kit fox, rabbit, deer and grey/arctic wolf; squirrel spends most of its visit climbing into tree foliage. Up to three insects and three ambient birds at a time, including existing robin/crow visits. Fifteen native flying bird species rotate through flights and perches.
- Native movement uses lightweight vertex deformation, not authored skeletal walking/eating/running clips. Forest visitors are cosmetic, derived from shared environment time rather than frequent network messages.

## Saves and multiplayer
- Host validates species/home, role, proximity, capacity, resources and coins. Existing nonce handling prevents duplicate purchases. Failed saves restore the entire purchase.
- Purchased breed choices persist in barn/flock save records and replicas.
- Old automatic cow/goat/sheep/turkey shelters migrate to empty barns/homes. Ready products and unfinished production are retained, and waiting sheep supplies return to their contributor (or shared inventory when unknown). A `.animal-barns-backup` copy is made before converting an existing on-disk save.
- Larger barns are placed in nearby free 4×4 space if the old footprint is too small. If no space exists, the old record stays in the save as unplaced; free space and reopen to restore it. Existing purchased cow-barn animals are retained.

## Validation
- Godot editor/headless import and real Windows OpenGL rendering.
- `library_livestock_integration.gd`: breeds, empty homes, exact charges/inputs/products, duplicate collection, save/reload, day/night visibility, native bird purchases, old-production migration, sparse/safe forest visits, duplicate remote goat purchase and guest breed replication — zero failures.
- `cow_barn_levels_integration.gd`: capacities, upgrades, persistence, rollback, ownership and remote transactions — zero failures.
- `yard_flock_integration.gd`: existing hens, roosters, chicks, pigeons, hatching and purchases — zero failures.
- `store_profession_layout_integration.gd`: profession separation, styles and desktop/narrow phone-sized layouts — zero failures in rendered Windows test.
- Windows host/client validation used local loopback. macOS/Android/iPhone hardware testing was not performed.

## Manual check
1. Open Store as Dairy Farmer; place an empty cow, goat or sheep barn from Livestock. Approach it and buy the matching adult breed in Cow barns/Livestock.
2. Deliver one feed and water per animal, wait for the fixed product, collect twice to verify no second transfer, then save/reopen.
3. Buy 3D rooster for a Chicken Coop, 3D pigeon for a Pigeon Loft, and turkey for a Turkey Home. Confirm empty homes contain no automatic animals and ducks cannot be bought.
4. Watch barn/turkey animals return indoors before sunset and resume yard activity after sunrise. Chickens roam near home; pigeons stay near their loft.
5. Explore outer forest for changing, sparse animal/bird/insect visits; watch a squirrel approach a trunk and climb into foliage.
6. Join with another same-version device, buy/supply/collect simultaneously and verify both inventories and the shared herd agree.

## Changed files
- `Scripts/Visuals/library_animal.gd`
- `Assets/Shaders/library_animal_motion.gdshader`
- `Scripts/World/library_fauna.gd`
- `Scripts/World/world_atmosphere.gd`
- `Scripts/Buildings/cow_barn.gd`
- `Scripts/Buildings/yard_coop.gd`
- `Scripts/Buildings/pigeon_loft.gd`
- `Scripts/Buildings/turkey_home.gd`
- `Scripts/Economy/cow_barn_rules.gd`
- `Scripts/Economy/yard_flock_rules.gd`
- `Scripts/Economy/inventory.gd`
- `Scripts/UI/cow_barn_shop.gd`
- `Scripts/UI/yard_flock_shop.gd`
- `Scripts/UI/livestock_water_marker.gd`
- `Scripts/UI/village_menu.gd`
- `Scripts/Multiplayer/Client/valley_store.gd`
- `Scripts/Multiplayer/valley_livestock.gd`
- `Scripts/Multiplayer/valley_personal_rules.gd`
- `Scripts/Multiplayer/valley_network.gd`
- `Scripts/Persistence/save_manager.gd`
- `Scripts/Persistence/livestock_barn_migration.gd`
- `Scripts/Characters/farmer.gd`
- `Scripts/Characters/farm_work.gd`
- `Scripts/Buildings/Placement/building_removal.gd`
- `Scripts/Buildings/Placement/building_placement.gd`
- `Content/game_catalog.tres`
- `Content/Buildings/cow_barn_data.tres`
- `Content/Buildings/goat_barn_data.tres`
- `Content/Buildings/sheep_barn_data.tres`
- `Content/Buildings/turkey_home_data.tres`
- `Scenes/Buildings/TurkeyHome.tscn`
- `Tests/library_livestock_integration.gd`
- `Tools/Previews/preview_library_motion.gd`
- `Tools/Previews/preview_library_icons.gd`
- `Tools/Previews/preview_library_barns.gd`
- `Docs/library-barns-preview.png`
- `Docs/library-animal-animation-test.png`
- `Docs/library-livestock-2026.11.03.2.md`
- `Assets/Models/EverythingAnimals/SOURCE.txt`
- `Assets/Models/EverythingAnimals/ArcticFox.res`
- `Assets/Models/EverythingAnimals/ArcticTern.res`
- `Assets/Models/EverythingAnimals/ArcticWolf.res`
- `Assets/Models/EverythingAnimals/Bee.res`
- `Assets/Models/EverythingAnimals/BighornSheep.res`
- `Assets/Models/EverythingAnimals/BrownCow.res`
- `Assets/Models/EverythingAnimals/Chicken.res`
- `Assets/Models/EverythingAnimals/Condor.res`
- `Assets/Models/EverythingAnimals/Crane.res`
- `Assets/Models/EverythingAnimals/Crow.res`
- `Assets/Models/EverythingAnimals/Deer.res`
- `Assets/Models/EverythingAnimals/Dove.res`
- `Assets/Models/EverythingAnimals/Eagle.res`
- `Assets/Models/EverythingAnimals/Falcon.res`
- `Assets/Models/EverythingAnimals/Goat.res`
- `Assets/Models/EverythingAnimals/Goose.res`
- `Assets/Models/EverythingAnimals/Grackle.res`
- `Assets/Models/EverythingAnimals/GrayWolf.res`
- `Assets/Models/EverythingAnimals/GreenFrog.res`
- `Assets/Models/EverythingAnimals/GroundedCrow.res`
- `Assets/Models/EverythingAnimals/GroundedPigeon.res`
- `Assets/Models/EverythingAnimals/Gull.res`
- `Assets/Models/EverythingAnimals/HolsteinCow.res`
- `Assets/Models/EverythingAnimals/Hummingbird.res`
- `Assets/Models/EverythingAnimals/KitFox.res`
- `Assets/Models/EverythingAnimals/Mallard.res`
- `Assets/Models/EverythingAnimals/MonarchButterfly.res`
- `Assets/Models/EverythingAnimals/Peacock.res`
- `Assets/Models/EverythingAnimals/PekinDuck.res`
- `Assets/Models/EverythingAnimals/Pigeon.res`
- `Assets/Models/EverythingAnimals/Ptarmigan.res`
- `Assets/Models/EverythingAnimals/Rabbit.res`
- `Assets/Models/EverythingAnimals/RedFox.res`
- `Assets/Models/EverythingAnimals/RedSquirrel.res`
- `Assets/Models/EverythingAnimals/Sheep.res`
- `Assets/Models/EverythingAnimals/SnowyOwl.res`
- `Assets/Models/EverythingAnimals/Swallow.res`
- `Assets/Models/EverythingAnimals/Swan.res`
- `Assets/Models/EverythingAnimals/Turkey.res`
- `Assets/Models/EverythingAnimals/Vulture.res`
- `Assets/Models/EverythingAnimals/WildDuck.res`
- `Assets/Previews/animal_barn_cow.png`
- `Assets/Previews/animal_barn_goat.png`
- `Assets/Previews/animal_barn_sheep.png`
- `Assets/Previews/animal_BighornSheep.png`
- `Assets/Previews/animal_BrownCow.png`
- `Assets/Previews/animal_Chicken.png`
- `Assets/Previews/animal_Goat.png`
- `Assets/Previews/animal_GroundedPigeon.png`
- `Assets/Previews/animal_HolsteinCow.png`
- `Assets/Previews/animal_PekinDuck.png`
- `Assets/Previews/animal_Sheep.png`
- `Assets/Previews/animal_Turkey.png`
- `Assets/Previews/animal_WildDuck.png`
- `Scripts/Visuals/library_animal.gd.uid`
- `Assets/Shaders/library_animal_motion.gdshader.uid`
- `Scripts/World/library_fauna.gd.uid`
- `Scripts/World/world_atmosphere.gd.uid`
- `Scripts/Buildings/cow_barn.gd.uid`
- `Scripts/Buildings/yard_coop.gd.uid`
- `Scripts/Buildings/pigeon_loft.gd.uid`
- `Scripts/Buildings/turkey_home.gd.uid`
- `Scripts/Economy/cow_barn_rules.gd.uid`
- `Scripts/Economy/yard_flock_rules.gd.uid`
- `Scripts/Economy/inventory.gd.uid`
- `Scripts/UI/cow_barn_shop.gd.uid`
- `Scripts/UI/yard_flock_shop.gd.uid`
- `Scripts/UI/livestock_water_marker.gd.uid`
- `Scripts/UI/village_menu.gd.uid`
- `Scripts/Multiplayer/Client/valley_store.gd.uid`
- `Scripts/Multiplayer/valley_livestock.gd.uid`
- `Scripts/Multiplayer/valley_personal_rules.gd.uid`
- `Scripts/Multiplayer/valley_network.gd.uid`
- `Scripts/Persistence/save_manager.gd.uid`
- `Scripts/Persistence/livestock_barn_migration.gd.uid`
- `Scripts/Characters/farmer.gd.uid`
- `Scripts/Characters/farm_work.gd.uid`
- `Scripts/Buildings/Placement/building_removal.gd.uid`
- `Scripts/Buildings/Placement/building_placement.gd.uid`
- `Tests/library_livestock_integration.gd.uid`
- `Tools/Previews/preview_library_motion.gd.uid`
- `Tools/Previews/preview_library_icons.gd.uid`
- `Tools/Previews/preview_library_barns.gd.uid`
