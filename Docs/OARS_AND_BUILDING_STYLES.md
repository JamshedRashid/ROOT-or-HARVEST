# Oars and switchable building styles

2026.11.01.15, both Solo Village and Friends Valley.

The supplied Modular Village oar pair is split into disconnected components; SingleOar.obj preserves one authored component with its wood material. Two copies replace the pole. The grip follows each hand, the blades face outward, and synchronized strokes use trip elapsed time with exponential ease into/out of rowing. Recovery lifts the blades. No changes to boat capacity, timers, cargo, sale settlement, levels or click targets.

Store > Building styles: Rustic Well $500; Rustic Windmill $1000. These are shared village appearances, affecting all matching buildings. Original models remain available; after one purchase both styles switch free. Solo charges town coins; Friends charges the requesting player's wallet while applying the village-wide selection. Purchases use the existing deduplicated host RPC, durable save, rollback and world snapshot. Keys live in the existing saved SoloServices worker_levels dictionary; missing keys mean original appearance. Resource buffers, placement footprint and production are untouched.

The well uses supplied Prop_Well_1 and Inside meshes. Wall_Prop_Windmill_1 is only sails, mounted on a new matching stucco/timber tower. Both windmill styles rotate. Models/materials are reused from modular_village_collection.zip; no license file was present in that supplied archive. No licensing terms were invented.

Tests: oars_building_styles_integration (Windows OpenGL): grip placement, outward blades, stroke motion, idle settling, purchases/free switches/persistence, store navigation, remote replication, duplicate request, failed-save refund: zero failures. long_dock_integration: zero failures. friends_livestock_cycles_integration: zero failures. No Mac/phone hardware claims.

Manual: visit Store > Building styles; buy either rustic style, observe existing model switch, change back free, save/reopen. In co-op have a second player observe the same selection. Send a trade shipment and watch the boatman's hands and blades on outbound and return trips; check it settles at the dock.

Renders: rustic-well.png, rustic-windmill.png and rowing-oars-0/1/2.png. The render tool uses an isolated save.
