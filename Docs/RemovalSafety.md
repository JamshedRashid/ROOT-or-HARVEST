# Safe removal during active work

Reproduced: deleting a crop while its farmer is HARVESTING left a freed Building reference in farmer.target. Passing this into FarmWork.ready(Building) raised an invalid argument error before its internal validity check could run. This can interrupt game execution in Godot. The same reference pattern existed in feed/water pickup helpers and inventory reservations.

Fix: GridManager.remove_building removes occupancy, then asks FarmWork to forget the still-live building before queue_free. Claims and temporary search caches are released. Affected workers drop target/preferred references, cancel the old action and resume returning or carrying. Deleted delivery destinations are cleared for rerouting; carried cargo is retained. Water/feed references are cleared; existing shortage/return logic handles the next step. Production runners retain cargo when storage disappears, and stop safely if their factory is being destroyed.

Defensive job/access/feed validators accept Variant so previously freed objects can reach validity checks safely. Access to absent buildings yields no access cells. Farmer ticks clear invalid references, direct collection rejects deleted targets, and inventory reservation scans never assign a freed preferred job to a Building variable.

No approved recipes, harvest yields, movement speeds or storage capacities change. Removal refunds, saved towns and the existing worker return/delivery behavior are retained.

Tests/active_removal_integration.gd uses an isolated save. It covers deleting four crop/tree-farm types while harvesting; natural Mango/Rain trees while walking and chopping; animal removal during water delivery; source removal during feed pickup; destination storage removal with finished goods in transit; and removal of the factory/runner itself. Existing removal, construction, storage, water/feed, motion and save/load suites remain part of full regression checks.
