# Store layout and profession fix

2026.11.02.4. Fixes the reported overflowing Friends store after barn/style additions.

Root cause: unwrapped long labels inside management cards imposed a minimum width larger than the viewport. These cards were also inserted into All alongside normal product cards. New panel labels now wrap; management/tools are separate categories. Friends catalog uses two columns on desktop and one on narrow windows, with dedicated management/tools pages using one column. Style choices are grouped by building, with actual previews and two-line name/price buttons, preventing price clipping. Solo's All catalog is also cleaned up and tested.

Friends profession rules: Builder buys construction buildings, wells/windmills, their styles and general decorations; Dairy Farmer gets animal farms, coop styles, cow barn management and small farm stool; Farmer gets crops, watering tools, scarecrow and garden beehive; Woodcutter gets forestry and axes. Existing base per-building rules remain. The former all-profession Decoration exception is removed. Style purchases use a shared role rule in UI and host. Existing owned styles and placements are retained; interacting with wells/feeding animals remains available under existing care rules. Solo has no personal profession restriction and retains access to all workers' items.

Tests: store_profession_layout_integration (actual Windows OpenGL) zero failures: all four roles; category visibility; wrong-profession host rejection without charge; actual label widths; 1920x1080,1280x800,900x600 and390x844 viewport fit; Solo All/styles/barns/tools grid fit. Farm-store ownership/purchase/save rollback regression and inventory/mouse interaction regression both zero failures. The rollback test now selects Builder before testing a windmill purchase, consistent with the new rule.

Screenshots inspected: store-builder-fixed.png, store-builder-styles-fixed.png, store-dairy-styles-fixed.png and store-solo-fixed.png. Phone sizes simulated; no physical phone or Mac test claims.

Files: cow_barn_shop, building_style_shop, axe_shop_card, watering_shop_card, village_menu, valley_store, building_styles, valley_personal_rules; new layout/profession integration test and updated farm-store regression. No production balance or saved ownership reset.
