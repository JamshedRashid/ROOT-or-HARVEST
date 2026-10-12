# Starter guide and construction

New Your Town games keep the farmer home and farmer, three wheat fields, crop storehouse, woodshed, drinking well, roads, three ponds, and scattered rain trees. They start with 70,000 playtest coins and 30 wood. Builder and woodcutter huts must be placed by the player.

## Guided start

Rahim, an original Bangladeshi village guide, introduces the town through short click-to-continue dialogue with a custom portrait and bottom-screen message box. There are no numbered task counters or task-complete notices. Messages and action labels live in Content/Guides/solo_opening_dialogue.tres, separate from interaction logic.

Six underlying steps: meet the farmer, receive the first wheat delivery, inspect crop storage, place the Builder Hut, finish the Woodcutter Hut, and complete a wheat sale by boat. The guide focuses the farm, marks the current target, opens the existing details/build/market controls, and ends with free play. The six steps are required for new towns; there is no Skip button. A custom animated pointing hand marks the next action, current village target and placement confirmation. Long text scrolls while the buttons remain visible.

The current dialogue page and its acknowledged action are saved with the town. Reading a message does not count as completing its gameplay requirement. Wheat counts only after a farmer's actual home delivery; a failed save rolls back the goods and guide event together. Construction counts only after the hut is operational. Trading counts after the boat returns. Old saves without a guide stay unchanged. The earlier two-hut guide maps its saved steps to the equivalent new steps.

## Construction

Confirmed ordinary buildings remain inactive bamboo construction sites. Their declared materials and coins are prepaid once. A builder carries up to three units of one material at a time from the appropriate reachable store, deposits the materials, then builds for the building data's construction_seconds (default eight seconds). Reserved, carried and deposited materials keep sufficient storage room for refunds.

The first Builder Hut and the first store of each category open immediately to avoid circular dependencies. New mud roads reserve one wood per tile, receive a builder delivery, then take three seconds of laying work. Pending roads remain walkable ground but do not provide operating road access or connect finished road surfaces. Road jobs are prioritized before dependent buildings. The builder can bootstrap a planned lane beside an existing open hut or store, avoiding circular road dependencies. Crops, trees and ponds do not require builder construction. Existing and starter roads remain finished. Existing saved buildings remain operational. Sites, deposits, cargo, work progress, worker position and queued order save and reload. Unreachable sites or missing reachable storage wait safely. The current queue is sequential. Upgrades use the same builder and cannot start while ordinary construction is queued.

Canceling a site uses the existing confirmation flow and refunds all prepaid coins and materials once. Failed confirmation remains tentative; failed removal restores the durable village snapshot. Friends' Valley keeps construction authoritative on its server and pays its reserved builder task fee only on completion.

## Verification

Opening-guide check exercises real farmer delivery, failed-delivery rollback, storage inspection, hut placement, building completion, wheat trade, reload, mandatory completion, and old-save compatibility. Construction checks cover materials, paths, saved cargo, queueing, refunds and save failures. The wider thirty-one-suite regression includes road delivery, three-second work, access activation, pending-road bootstrapping, cancellation and reload. Real Friends’ Valley client checks cover no-hut rejection without charges, construction fee timing, duplicate-request protection, and completed-road joins. Desktop and simulated phone layouts were inspected; these are not physical iOS tests.

The original local background song is reconnected and loops. The audio file remains excluded from Git; the music player tolerates its absence in other checkouts so it cannot prevent game loading.
