# Four fire decorations — 2026.10.31.4

Solo and Friends Valley stores now have a Decoration category containing Fire Oven, Fire Forge, Campfire and Village Torch. They are decorative Building instances, not production buildings: no recipes, fuel, output, road or builder requirement. Default Solo prices are 100/100/50/50 coins; the existing Friends testing economy may apply its price tiers. All four professions can purchase and manipulate these decorations through existing host validation; permissions for other categories are unchanged.

Each prop has one camera-facing animated native Godot flame, one unshadowed warm local light and three small embers. Animation is client-local and transfers no audio/resources/network state. The selected decoration's authored proportions are preserved using the existing opt-in visual flag. Props use a one-cell footprint and standard placement, cancellation, confirmation, transform, removal and save IDs. The store uses transparent renders of the actual props.

New content: Assets/Shaders/stylized_fire.gdshader; fire_decoration/visual scripts; four Building scenes and four visual scenes; four BuildingData resources; four Assets/Previews pictures; shared catalog entries. Category/permissions/construction updates are limited to Decoration. Preview project remains independent. The original Unity package is not bundled or executed.

Test fire_decorations_integration passed with zero failures: shared catalog validation; Decoration visibility in both stores; Solo paid placement/confirmation of all four; exact wallet charges; Friends reliable build requests by all four professions; duplicate request rejection; client replication; animated props; no road/construction/production; preserved model scale; rotation/move validation; both modes save/reload.

Manual: restart game/editor run, open Store > Decoration, buy any of the four and place on free land; Solo confirms with Done. In Friends, hold a placed prop for the existing Move/Rotate/Remove menu. Save and reopen to verify placement. Fire is cosmetic and does not damage players/crops or produce items. Windows Compatibility renderer used for store thumbnails and tests; no physical mobile/Mac testing claim.

Existing profession/removal, repeated mouse placement and selected windmill/well regression suites also passed with zero failures. The focused decoration suite passed from the real repository as well. Windows packaged startup smoke check passed. Mac package export is not a Mac runtime test.
