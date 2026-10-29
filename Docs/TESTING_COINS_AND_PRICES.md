# Testing coins and prices — 2026.10.30.5

Each personal Friends' Valley account receives **1,000,000 extra coins once**, including existing offline saved players when the village is opened. Their prior balance is retained. The saved `testing_coins_20261030` marker prevents repeated grants after spending, reconnecting or restarting. Grants do not change the shared bank or Solo wallets.

Testing store prices use these tiers, without raising already-cheap products:

| Original price | Testing price |
| --- | --- |
| 0–50 | Unchanged |
| 51–299 | 50 |
| 300–1,499 | 100 |
| 1,500–9,999 | 1,500 |
| 10,000 or more | 2,000 |

Building purchases and item buy/sell prices use the same isolated catalog on the host and client. Sell prices are capped at their purchase price when the item is buyable. Recipes, material requirements and production timers are retained. The base catalog is cloned, so Solo's original price resources remain unchanged.

`Scripts/Multiplayer/valley_testing_economy.gd` contains the explicit testing switch and amounts. Set `ENABLED` to false in a future non-testing build to stop these price overrides and new grants; already granted saved coins remain in player wallets.

Verification: new multiplayer accounts, existing offline accounts, duplicate registration, save/reopen grant markers, unchanged shared bank, host/client price agreement, cheap price limits and unchanged base/Solo prices all pass in `Tests/friends_testing_economy_integration.gd`.
