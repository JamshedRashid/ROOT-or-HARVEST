# Corrected switching groups

2026.11.02.6, both modes. Implemented in requested order: original/rustic windmill switching first, water-pump grouping second, original well third.

Windmill: original blue-roof design and rustic windmill. Pump: original pump and the Quaternius open-frame Tower Water Pump. The tower is removed from mill choices and uses the actual wind_pump building, irrigation recipe and coverage. Native and original blades retain their animation. Wells: original blue-roof, rustic, Harvest and Country designs. Original choices now have the same Select/Switch/Place controls instead of duplicate placement-only cards. Originals always switch free; purchased styles never charge again. Each design is visible in All, Building styles and its base category.

All three building groups belong to Builder in Friends Valley. The original drinking_well had inherited Dairy from its old Livestock category; its catalog category is now Production and host store-role mapping explicitly Builder. Existing wells remain intact and every profession can still collect/deliver water under existing care rules. Solo retains access to every group.

Compatibility: SoloServices.restore migrates legacy windmill_quaternius_owned into pump_quaternius_owned. A legacy windmill_style=2 becomes pump_style=1 (unless a pump choice already exists), with windmill restored to original. Old ownership keys remain for compatibility; no extra charge. Snapshot restore applies the same migration to clients.

Tests: original windmill free switch tested before pump changes. Final store_profession_layout_integration (Windows OpenGL) zero failures: blue/rustic switching both ways with unchanged balance after initial buy, original selectable cards, separate groups, Builder-only well, viewport/text fit and placement. wind_pump_model_integration zero failures: pump model rotation, original selection, buy once/free switch, legacy ownership migration, saved choice and unchanged irrigation. Updated quaternius_farm_styles_integration zero failures. Actual screenshots windmill-switch-pair.png and pump-switch-pair.png inspected.

Main files: building_design_card, building_styles, building_style_visual, quaternius_wind_pump, solo_services, valley_store, village_menu, well/pump catalog data, valley_personal_rules and tests. No production changes or wallet resets.
