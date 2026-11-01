# Farm store additions

Version 2026.11.02.1; Solo Village and Friends Valley.

Building styles: Farmhouse Coop $750, Harvest Well $750. Coop changes only its shelter; chickens, fences, exact cycle requirements and egg production remain. Well has original, prior rustic and new Harvest variants. Existing ownership keys remain valid. Styles apply village-wide, as before; buy once and switch free. Saved in existing SoloServices worker_levels state and shared snapshots, with host validation and save-failure rollback.

Decoration: Small Farm Stool $50, Garden Beehive $150, Farm Scarecrow $100. All roles can place these through the existing validated purchase/placement/removal/save flow. No recipes, animal logic or resource consumption; the stool is a decorative prop, not a new bench seat. The Garden Beehive is separate from the existing productive beehive. Original honey recipes remain untouched.

Tools: Farm Watering Can $250, Farmer profession only in Friends Valley, validated by host. Personal ownership and choice saved under account upgrades; variant broadcast for third-person, off-hand and first-person rendering. Switching owned styles is free. Uses the same tool:watering ID, capacity and care rules. Solo equips Farmer workers; the Solo visitor's inventory is unchanged.

Assets reused: Farm_Harvest_Free CC0 coop, well, milking stool and beehive; FREE_VERSION_30_MODELS watering can and scarecrow. All relevant notices retained alongside selected source assets and desktop Licenses. Six store thumbnails rendered from the actual models; no AI-generated replacement models.

Validation: farm_store_additions_integration (Windows OpenGL) zero failures: purchase/switch costs, model visibility, decoration catalog/place/reload, solo Farmer appearance, remote role rejection, duplicate-safe Farmer purchase, player appearance replication, first-person copy, existing shared styles and failed-save rollback. friends_livestock_cycles_integration and fire_decorations_integration each zero failures. Docs/farmer-watering-can.png inspected for grip alignment. Phone and Mac hardware not tested.

Main changes: building_styles/building_style_shop/building_style_visual, production_building coop visual grouping, VoxelFarmer watering visuals, new watering_cosmetics/watering_shop_card, store/category and RPC/player snapshots, catalog and three decoration resources/scenes, selected models and actual previews. Existing saves default to original models until a style is selected.
