# Chocolate Shop

Construction: 20 Wood, no additional coin charge. Road connection follows existing production buildings. Three recipes, in order:

| Product | Ingredients | Time | Output |
|---|---|---|---|
| Chocolate Bar | 3 Cocoa, 2 Sugar, 1 Milk | 3,240 seconds | 1 |
| Fancy Cake | 1 Cake, 3 Chocolate Bars, 2 Strawberries | 1,080 seconds | 1 |
| Decorated Cake | 1 Cake, 3 Chocolate Bars, 1 Candy Canes item | 2,160 seconds | 1 |

The existing Candy Canes item represents one unit of candy cane. Reuses existing Cocoa, Sugar, Milk, Cake, Chocolate Bar and Strawberries definitions. The bar keeps its existing sale price of 40. Temporary low sale prices approved by the player: Fancy Cake 80 coins, Decorated Cake 100 coins. No existing recipes were modified.

Existing production workers reserve and collect ingredients, wait for shortages, then deliver finished products to Storehouse/Warehouse storage. Missing producers remain a limitation of the existing economy: Strawberries and Energy currently have resource definitions only. Cake and Candy Canes depend on Energy; the shop never invents stock or bypasses shortages.

Original architecture: brick atelier, copper barrel vault, sunburst gable grille, arched timber windows, octagonal roasting tower, raised terrace, foliage and sculpted display products. Material-grouped meshes and cached product geometry avoid per-frame rebuilding. Product preview images are rendered from the native 3D models.

Tree-farm grounding fix: their model origin was already at ground level, but placement raised the crop by half its 3.4-unit preview height. A configurable CropVisualProfile.stage_offset corrects all four stages without moving saved building coordinates, inventory, collision or farmer targets. All three farm profiles use -1.7 on Y; existing saved farms therefore receive the correction automatically. Other crop profiles retain zero offset.

Verification: exact recipes, times, output count, existing worker collection/delivery, construction cost, menu order and save/reload are covered by Tests/chocolate_shop_integration.gd. The universal proximity suite also verifies all three farm stage origins sit at ground height. Desktop/phone craft menus and grounded farms were visually rendered.
