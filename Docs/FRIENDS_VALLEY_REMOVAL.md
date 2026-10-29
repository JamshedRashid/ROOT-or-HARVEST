# Friends Valley removal — 2026.10.28.2

Removal follows the player's current profession, regardless of which player placed the item or whether it is an ownerless shared object. The role mapping is the same one used by the profession store: Farmers remove crops/farmer buildings, Woodcutters remove trees/wood buildings, Dairy Farmers remove dairy/livestock buildings, Builders remove roads/general structures/production shops. Ownership records still persist for other gameplay systems; they no longer grant or deny removal.

Use R or the toolbar Remove button, aim at the item, then click/F to review. CONFIRM REMOVAL sends a host-validated request; CANCEL leaves the village unchanged. The host rechecks profession, distance, replacement-instance token, essential supporting roads, workers, active construction and queued cooking orders. Changing profession after opening confirmation cannot bypass this check.

Existing refunds still go to shared village funds/storage. Requests and refunds are saved atomically, failed saves roll back, and replayed requests cannot duplicate refunds. Cooking queues must be completed/collected or cancelled before removing their workshop. Solo permissions remain unchanged.

Validation: actual two-client cross-owner crop/tree/road removal; role switching; shared ownerless items; wrong-role and distance rejection; queued-product protection; existing confirmation/cancel/replacement/refund/save-failure/reconnect/Continue integration. All passed locally.
