# Yard flock and pigeon loft — 2026.11.03.1

Existing and new chicken coops start empty when no owned-flock save field exists, as explicitly requested. Old automatic chicken models are removed; already stored feed/water, completed eggs and existing egg batches remain. Purchased birds thereafter persist and are never removed by this migration.

## Store and care
- Friends: Dairy Farmer → Store → Flock (also adult birds in All/Livestock). Solo: Store → Flock.
- Adult Yard Flock hen $100, adult rooster $150, adult Rocky hen $100. One rooster appearance and two adult hen appearances. Rocky uses only walk/run sheets; no gun, hit or dying art is included.
- Maximum eight birds per coop. Each occupied bird reserves one feed and one water for an egg cycle; only hens lay two eggs each per 40-second cycle. Roosters alone never produce eggs. Pending eggs must be collected before buying another chicken.
- A fed hen + rooster permits a deterministic 1% chick chance per completed egg cycle, only with free capacity. One shared chick design; it grows after 600 active village seconds, with 95% hen / 5% rooster maturation. No offline growth. Growth, adult style, breeding serial and seed are saved and replicated. Save failure rolls back birds/coins/inputs; duplicate requests charge once.
- Duckling is a separately named disabled Coming soon card. No duck purchases or spawning.
- Pigeon is now available, replacing the earlier placeholder. Empty Pigeon Loft costs $350 in Solo (existing Friends testing price rules still apply). Adult pigeons cost $100. Eight separate entrance holes and landing shelves; store picture is rendered from the real model. Pigeons need one feed and water per bird per village day, including newly purchased birds; no egg output or pigeon breeding.

## Movement and visuals
- Supplied directional hen, rooster, chick sprites and supplied pigeon walk/peck sprites render in the 3D world. These are billboards, not new 3D animal meshes.
- Chicken routes stay within about 12 metres of their clear home yard. They walk/peck, return along their route before sunset and hide inside overnight. No flying or weapon/death animation.
- Route sampling avoids buildings, fruit trees, forest trunks, water, steep steps and occupied space. Changed placement invalidates routes; per-frame clearance prevents following a stale path through a structure. Small spacing guards reduce bird overlap. Moving or rotating a populated home resets birds to safe positions near the new home, rather than stranding them on their previous route. Movement is cosmetic and derived from saved home/seed/shared clock, not per-frame network traffic.
- Pigeons perch/walk on assigned shelves in the morning, walk and peck close to the loft, use a short shelf-to-ground transition, and shelter before sunset. The provided pigeon pack has no wing-flight frames; no wing-flapping flight is claimed.
- Existing cow/goat/sheep/turkey professions, products and models remain. Existing robin/forest-wildlife regression passed.

## Validation
Godot rendered integration: adult purchases/prices, hen-only output, per-bird input consumption, egg collection once, rare chick hatch/maturation, maturation distribution, shared flock replication, duplicate purchase RPC, failed-save rollback, home-range/waypoint safety, pigeon-only loft ownership, day/night visibility and daily care, actual Solo save/reload of flock/growth/eight-bird supplies, adult store names and Duckling placeholder. Store layout regression passed at desktop and 390-pixel widths. Original wildlife regression passed. Intentional missing-save-directory rollback test logs a save error but passes its rollback assertions.

Manual: update all friends, open old coop to confirm it is empty with goods retained; approach it and buy hens/rooster/Rocky from Flock. Supply feed/water and collect eggs. Watch nearby walking and sunset return. A rare chick should take ten active minutes to grow. Place Pigeon Loft, approach and buy pigeon, provide daily care; inspect shelf perches and night shelter. Save/reopen and verify counts/growth. Duckling must remain disabled. No physical Mac/phone testing was performed.

Assets: Farmstead 00 Yard Flock (Core Systems Asset Factory) and Rocky source licenses retained; pigeon source supplied by user without a license document. These assets are incorporated into this game, not redistributed as standalone packs.
