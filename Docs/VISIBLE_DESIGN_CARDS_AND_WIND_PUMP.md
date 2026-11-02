# Visible design cards and actual wind pump

2026.11.02.5. Requested designs now appear as individual real picture cards under All and their actual base-building category, as well as Building styles. Builder sees all three new wells and both mill designs; Dairy sees both new coops. Each card has Buy design / Switch free / Selected and a separate Place building action, enabled after selection. Placement uses the original validated purchase flow and material costs. Changes still apply village-wide, retaining previous saved unlocks. No oversized manager panels were reintroduced in All.

The pictured Quaternius open-frame tower is now also the visual of the functional Wind Pump building, with a rotating native blade mesh. Its irrigation recipe, environmental wind behavior, coverage, road and purchase mechanics remain unchanged. Previous tower-as-mill cosmetic ownership remains valid; it was not a standalone water pump in earlier releases.

New building_design_card.gd, native quaternius_wind_pump.gd, normal store category hooks, pump scene/icon, two clean actual-model rustic thumbnails and updated layout interaction test. Model source files reused; no new AI artwork.

Tests (actual Windows OpenGL): store_profession_layout_integration zero failures, including counts of visible design cards per profession, viewport/text-width checks, purchase followed by actual placement preview, Solo and Friends layouts. wind_pump_model_integration zero failures: pictured model, independently rotating blades and original irrigation recipe/coverage. Screenshots store-builder-fixed.png and store-dairy-styles-fixed.png inspected. No physical Mac/phone testing.
