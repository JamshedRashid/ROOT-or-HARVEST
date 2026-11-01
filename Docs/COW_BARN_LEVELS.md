# Upgradeable cow barns

Version 2026.11.02.3, Solo Village and Friends Valley. Separate from existing cow sheds, which remain unchanged.

Place an Upgradeable Cow Barn from Store > Livestock for a base price of $1000 (the existing Friends Valley testing discount displays $100). It starts empty. Store > Cow barns manages barns; approach the relevant barn in co-op. Dairy Farmers buy cows ($250 each), upgrade ($500 to level 2, $1000 to level 3), or collect milk; any profession may supply feed/water. Same-profession collection works regardless of builder. Solo uses the town wallet and stock.

Levels 1/2/3 use the supplied SmallBarn/Barn/BigBarn models and hold 2/4/6 cows. The footprint remains 4x4 across upgrades, so roads/buildings are never overwritten. Cow purchases and upgrades preserve existing animals. Herd changes wait until production/ready milk is collected. Occupied barns cannot be removed accidentally; use Move instead.

Each housed cow consumes 1 feed and 1 water for 1 milk per 45-second cycle. Exact inputs are reserved once; no output without new inputs. Empty barns produce nothing and accept no unneeded resources. Inputs, level, herd size, cycle herd reservation, progress and ready output save/replicate. Existing workers collect the correct scaled quantity in Solo. Feed is manual; existing Friends well supplementation contributes at most one water per supplier per cycle.

Cows are purchased as adults. Calf growth, purchasing other species, night return and wider free-roaming are not implemented in this capacity feature. The visible herd grazes in separate yard patches to prevent overlap. Models are fitted to the reserved plot.

Host-authoritative requests validate profession, proximity, target instance token, action, capacity, funds and farm state; requests deduplicate through existing personal_upgrade machinery. Failed saves restore coins, herd, level and resources. Existing saves have no barns and existing cow sheds retain their old behavior.

Changes: CowBarn class and cow_barn_rules, cow_barn_shop, catalog/scene/data; persistence, replica, output quantities and Solo worker pickup; resource indicators; occupied-barn removal guard; manual feed worker exclusion; Store and RPC integration. Source assets and previews use the supplied Quaternius models.

Tests: cow_barn_levels_integration (Windows OpenGL) zero failures: all levels, empty/full barn, purchases, stock caps and six-input reload, cycle restore, six milk once, fresh-input reset, remote deduplication/replication/upgrade, failed-save refund, profession validation, cross-profession feed, shared milk collection. Existing friends_livestock_cycles_integration and oars_building_styles_integration zero failures. Docs/cow-barn-level-1/2/3.png inspected. No Mac or phone hardware tests.
