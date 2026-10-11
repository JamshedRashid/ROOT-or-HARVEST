# Harvest village expansion

Implemented in the existing Godot project. Original procedural 3D art and SVG icons; no copied Town Star assets or code.

## Workers and delivery
Each confirmed farmer, woodcutter or dairy home spawns one dedicated worker. Buy more homes for more workers. Farmers harvest wheat and sugarcane only; woodcutters collect wood only; dairy keepers collect cow and goat milk only. Workers reserve ready jobs, choose the shortest available cardinal route, avoid occupied cells and ponds, and return home when idle. Leave a clear lane in front of every home and milk pickup. A blocked worker retains cargo and retries.

Goods enter inventory only after the worker reaches their own home and completes a 1.2-second delivery. Crop cutting, milk collection and chopping first consume the source and place goods in worker cargo. Saves persist source state and cargo together. A home cannot be removed while its worker carries goods. Workers animate walking, crouching, sickle cutting, standing, carrying, delivery, rest, milking and axe chopping.

## Production and economy
Wheat: 60 seconds, 3 wheat, $10 each. Sugarcane: 90 seconds, 2 cane, $12 each. Cow milk: 45 seconds, $15 each. Goat milk: 50 seconds, $18 each. Sheds hold one ready batch until collection; animals wander inside their small fenced yard while the milk pickup remains fixed. Existing pond and shade modifiers still affect crop growth.

Bamboo regenerates in 45 seconds and yields 2 wood; mango 75 seconds / 4 wood; rain tree 90 seconds / 5 wood. Renewable groves are a gameplay abstraction. Wood sells for $4 each. New games start with $5000, 30 wood, three specialized homes, one cow shed and three mature groves. These free starter assets avoid an economy deadlock. Planting natural trees costs money only.

| Shop item | Money | Wood |
|---|---:|---:|
| Farmer home | 250 | 8 |
| Woodcutter home | 180 | 5 |
| Dairy keeper home | 220 | 6 |
| Wheat field | 50 | 1 |
| Sugarcane field | 70 | 2 |
| Cow shed | 180 | 10 |
| Goat shed | 150 | 7 |
| Bamboo | 15 | 0 |
| Mango grove | 25 | 0 |
| Rain-tree grove | 35 | 0 |
| Pond | 100 | 4 |
| Village storehouse | 200 | 8 |
| Mud road | 5 | 1 |

Confirm commits a placement session; cancel fully refunds money and wood. Confirmed removal refunds 50% of money and wood, rounding wood down. Tentative buildings produce nothing and spawn no workers. Saves defer while a placement session is pending. Roads are walkable; they do not currently provide a speed bonus.

## Interface and controls
Cream, green and terracotta shop/market cards adapt to desktop and phone widths. All 13 building types and all 5 produce types come from the resource catalog. Sell a selected quantity or all available stock. Build, confirm, cancel and removal controls remain accessible; camera pan, zoom and rotation remain. F9 saves; F10 reloads.

## Persistence and migration
Version 3 saves use user://savegame.json, with periodic 15-second checkpoints and atomic replacement. Old saves receive a .legacy-backup before migration. Legacy cows become placed sheds, moved to the nearest fitting location when necessary to preserve adjacent buildings. Existing balances and crop progress persist; missing wood and specialized starter homes are bootstrapped. Unplaceable records remain in the save for recovery after clearing space and reloading. There is no offline production.

## Validation
Tests/delivery_integration.gd uses a separate user://harvest-delivery-integration-test.json and never overwrites the player's save. Godot 4.7.1 headless integration tests passed with zero failures, covering role restrictions, reservation, production, route detours, cargo, mid-cut and mid-delivery reloads, exactly-once credit, protected homes, placement money/wood accounting, refunds, shop and market, legacy migration and repeat loads. All eight worker action states were exercised. Desktop and 390×844 phone layouts were rendered and visually checked.

## Inspiration and remaining polish
Official gameplay references: [Getting started](https://news.gala.com/common-ground-world/getting-started/), [Town Star rulebook](https://news.gala.com/common-ground-world/the-town-star-rulebook/), and [worker role descriptions](https://news.gala.com/gala-games/stars-stripes-4th-july-edition-sale/). Home-based workers, specialized jobs and physical delivery inspired the design; timings, economy, code and art are this project's own choices. The historical rulebook is not treated as a current balancing specification.

This is a functioning gameplay expansion with a coherent procedural voxel style. Bespoke premium environment art, richer transitions, path congestion between workers, road speed bonuses and offline progression remain possible future improvements.
