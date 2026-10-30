# Animal farms always automatic — 2026.10.30.6

Latest requested rules override the earlier two-unit sheep/turkey requirements:

| Animal | Feed per cycle | Water per cycle |
| --- | --- | --- |
| Cow | 1 | 1 |
| Goat | 1 | 1 |
| Chicken | 1 | 1 |
| Sheep | 1 | 1 |
| Turkey | 1 | 1 |

There are **no animal recipe menus or start/pause controls**, including farms restored from old saves. Holding the required resource supplies it; production starts automatically when the one feed and one water are available. Mills/wells and manual contributions fill that same requirement and cannot overfill it. Additional suppliers do not consume or grant unnecessary units. Wood is a building-construction material only, never an animal-production input.

Old saved orders migrate automatically on the host. Unstarted ingredients and completed products return to their owners. Already cooking orders retain their timer/progress and finish into their original owner's inventory; surplus old feed/water and wood are refunded. The entire migration is saved together and rolled back on save failure. Cleared queues and completed batches prevent repeat refunds after reconnect/reopen. Previously delivered two-unit farm stock is retained for use across subsequent one-unit cycles.

The million-coin testing grants and reduced shop prices remain enabled.

Validation: `friends_animals_always_auto_integration` checks menu removal even before legacy migration, fixed 1+1/no-wood recipes, automatic unpausing, exact refunds, preserved paid cooking progress, original-owner output, failed-save rollback and no duplicate refunds after reopening. The updated livestock integration covers each species, manual/automatic shared inputs, overfill rejection, duplicate/concurrent requests, production, collection and save/reopen under the new 1+1 rules.
