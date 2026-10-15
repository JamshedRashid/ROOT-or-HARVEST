# Village expansion

Added 18 crops/fields, 15 structures or worker upgrades, and 23 resources. The existing 54 buildings and 87 items remain; the combined catalog has 87 entries and 110 items. Original recipes and the four-product Village Bakery remain intact.

## Crops and fields

| Entry | Output per harvest | Seconds | Coins | Wood |
|---|---|---:|---:|---:|
| Cotton Field | 1 Cotton | 720 | 250 | 0 |
| Pumpkin Patch | 1 Pumpkins | 5400 | 250 | 3 |
| Banana Tree | 1 Bananas | 1440 | 750 | 1 |
| Blueberry Field | 1 Blueberries | 2160 | 900 | 0 |
| Mushroom Farm | 1 Mushrooms | 1080 | 1000 | 0 |
| Strawberry Field | 1 Strawberries | 1080 | 1000 | 3 |
| Garlic Farm | 1 Garlic | 1440 | 1200 | 0 |
| Soybeans Farm | 1 Soybeans | 1440 | 1200 | 0 |
| Vanilla Bean Field | 1 Vanilla Beans | 1080 | 1250 | 0 |
| Apple Tree | 1 Apples | 12960 | 1500 | 0 |
| Lettuce Field | 1 Lettuce | 15120 | 1500 | 0 |
| Chardonnay Vines | 1 Chardonnay Grapes | 12960 | 1500 | 0 |
| Cabernet Vines | 1 Cabernet Grapes | 15120 | 3500 | 0 |
| Pinot Noir Vines | 1 Pinot Noir Grapes | 16200 | 5000 | 0 |
| Meadow | 1 Animal Feed | 1620 | 500 | 0 |
| Clover Field | 1 Nectar | 1800 | 3500 | 0 |
| Clay Field | 1 Clay Lump | 720 | 10000 | 0 |
| Bamboo Shoot Patch | 1 Bamboo Shoots | 8640 | 1500 | 0 |

Farmers harvest all new crops except Clover. All stages regrow through the existing Crop system, including persistent fruit-tree trunks. Nectar is collected directly from mature Clover by the Beehive supply runner, depicted as flying bees; it is never deposited into the Silo, sold, or refunded into stock. Cancelling a hive discards unspent nectar while retaining/refunding normal materials through the existing rules. Raw food crops go to Silo; Animal Feed and Clay Lumps use goods storage; Bamboo remains unchanged and Bamboo Shoots are an independent crop.

## Buildings and upgrades

| Entry | Coins | Wood | Function |
|---|---:|---:|---|
| Turkey Ranch | 15000 | 5 | 1 Turkey Meat / 3,240s; dairy keeper/ATV physically collects output |
| Sheep Pen | 20000 | 3 | 1 Wool / 2,160s; dairy keeper/ATV physically collects output |
| Beehive | 25000 | 1 | Honey, Honeycomb and Wax; requires Beekeeper House |
| Beekeeper House | 7500 | 5 | Enables beekeeper production workers and nectar flights |
| Trough | 5000 | 1 | 5 feed-only slots; milk/other goods cannot use these slots |
| Wind Pump | 12500 | 3 | 1 Irrigation Water / 540s at optimal wind; passive water 2/1 rings |
| Lumber Yard | 20000 | 5 | 20 additional pooled timber slots |
| Pantry | 20000 | 5 | 20 additional pooled goods slots |
| Farm Tractor | 75000 | 5 | Existing farmer AI; travel speed 6; action duration ×0.65; seated driver and rolling wheels |
| Logger House | 75000 | 5 | Existing woodcutter AI; speed 4.5; action duration ×0.5 |
| ATV | 75000 | 5 | Existing dairy/ranch worker AI; speed 6; action duration ×0.65; seated driver and rolling wheels |
| Artisan Bakery | 10000 | 10 | Baguette production without adding a fifth item to Village Bakery |
| Lumber Mill | 5000 | 5 | Lumber for the hive chain |
| Pottery Shop | 5000 | 5 | Wood-fired ceramic bowls for the hive chain |
| Cowpost Yard | 3000 | 3 | Cowpost recycling; requires the existing Cow Shed and keeps its milk behavior unchanged |

Wind Pump irrigation buckets are distinct from clean Well Water. Drinking-water recipes still fetch directly from a Well, never from a Pond or irrigation stock. Wind blocking uses the central proximity evaluator with sensitivity 1, efficiency bounds 0.1–1 and a 540-second base. The passive 2/1 rings use the existing configurable proximity system. Existing crop water requirements/balance remain unchanged; new crop requirements remain configurable rather than silently imposing new watering penalties.

## New recipes

| Output (one unit) | Inputs | Seconds |
|---|---|---:|
| Turkey Meat | 8 animal feed, 1 wood, 1 well water | 3240 |
| Wool | 8 animal feed, 1 wood, 1 well water | 2160 |
| Honey | 3 nectar, 1 ceramic bowl, 1 lumber | 2160 |
| Honeycomb | 3 nectar, 1 ceramic bowl, 1 lumber | 4320 |
| Wax | 3 nectar, 1 ceramic bowl, 1 lumber | 2160 |
| Baguette | 2 dough, 2 butter, 2 wood | 2160 |
| Lumber | 5 wood | 10 |
| Ceramic Bowl | 2 clay lump, 1 well water, 1 wood | 60 |
| Irrigation Water |  | 540 |
| Cowpost | 4 animal feed, 1 irrigation water | 4320 |

## Reference decisions

The screenshot costs/timers take priority. Town Star rule sets differ by mode and publication date; the old official Rulebook uses much shorter timers than the supplied screenshots. The expansion is inspired by those production chains, not a claim of current official Town Star parity.

- [Gala Town Star Rulebook](https://news.gala.com/common-ground-world/the-town-star-rulebook/): worker/building categories and standard production structure.
- [Gala Town Star Mode](https://support.gala.com/hc/en-us/articles/22441184787483-Town-Star-Town-Star-Mode): confirms substantial differences between permanent and competitive modes.
- [Bees and Ceramic Bowls crafting map](https://townstarcrafts.wordpress.com/clay-lump/): Clover → Nectar → hive products, plus ceramic/lumber dependencies; nectar cannot be stored.
- [Town Star November reference](https://learntownstar.com/announcements/competitions/town-star-november-event-schedule/): Honey and Wax use 3 Nectar, 1 Lumber, 1 Ceramic Bowl.
- [Baguette and Cakes crafting map](https://townstarcrafts.wordpress.com/baguette-cakes/): bakery production chain. The implemented 2 Dough + 2 Butter + 2 Wood formula follows an older Town Star version, not its later event variant.

Explicit AGRI-ROOTS adaptations where a reliable exact value was unavailable: Turkey/Wool use 8 Feed, 1 Wood and 1 clean Well Water; Cowpost uses 4 Feed + 1 Irrigation Water in a separate yard requiring an operational Cow Shed; bowls use 2 Clay Lumps + 1 Well Water + 1 Wood in a wood-fired kiln. This avoids adding an unrelated power industry merely to make bowls. The hive recipes share the documented Nectar/Bowl/Lumber chain. New sale prices start low (8 for most raw goods, 30 for most crafted goods, 1 for irrigation water, 0 for unsellable nectar); prior approved item prices are retained. The new support-building prices are provisional local balance values.

## Architecture and performance

Original native 3D models include log mushroom racks, broad banana foliage, variety-specific trellises, clover flowers, fenced turkey yards, a separate sheep shelter and shearing platform, raised beehives, a thatched circular beekeeper cottage, stilt pantry, timber racks/sawmill, brick ATV workshop, tractor canopy, log cabin, paired clay bread ovens, asymmetric pottery kiln and compost bins. Models share cached material surfaces. Sheep/turkey motion and bee wings use lightweight transforms; vehicle wheels follow actual travelled distance. New crop stages are built once and cached.

Shop textures are rendered from the native models and resized to 448 × 366 for the game. Full-resolution renders are kept in the task outputs directory. The crop and building galleries provide an overview.

## Reliability

The existing removal safeguards continue to clear targets before freed objects are reused. Item-aware storage queries keep milk out of troughs; feed-only capacity cannot be spent on other goods. Empty-input production is permitted only for an explicitly configured renewable producer (the Wind Pump). Existing zero-input recipes retain their previous guard. A runtime catalog load replaces the compile-time preload to avoid the circular import path exposed by editor resource previews.

The dedicated expansion integration test covers all crops, physical farmer harvesting/delivery/regrowth, direct nectar collection, all three hive products, nectar cancellation, service gating, all new recipes, trough capacity/routing, wind blocking/removal, worker speeds/vehicles and save/load. The existing regression suite remains enabled.

Changed integration scripts: building_data.gd, crop_data.gd, farmer_home.gd, farmer.gd, farm_work.gd, worker_feed_delivery.gd, production_supply_runner.gd, production_building.gd, inventory.gd, cell_inspector.gd and building_placement.gd. New scene/model scripts are grouped under village_* and expansion_*. Content/village_expansion_manifest.json contains the complete expansion manifest.

## Visual galleries

- [Crops and fields](Previews/village_crops_gallery.png)
- [Buildings and worker upgrades](Previews/village_buildings_gallery.png)
