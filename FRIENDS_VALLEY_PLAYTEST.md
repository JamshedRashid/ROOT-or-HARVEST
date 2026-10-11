# Friends’ Valley — local playable checkpoint
11 October 2026

## Start a one-person test
1. Open Harvest and select **Friends’ Valley**.
2. Choose a capacity from **2 to 6**. This is a maximum, not a minimum attendance requirement.
3. Select **Test valley alone · All six characters**. This creates an isolated local dedicated-server simulation, bound to this device, and connects the normal multiplayer client.
4. Use **Test as another character** to try Farmer, Woodcutter, Dairy, Fisherman, Builder and Trader. Each test character has its own persistent earnings account. Finish its current job before switching.
5. Select land by clicking/tapping it. Open **Vault, projects & market** for construction, infrastructure, trade quotes, recipes, accounts, missions and shared clues.
6. Walk with WASD/arrows or the direction buttons. **Interact / F** requests gathering beside a ready crop, tree, livestock pickup or pond. Gathering still cuts and carries goods home before stock or wages arrive.
7. **Sandbox only · Add test funds & goods** adds personal test earnings and shared supplies so you can try upgrades immediately. It is unavailable on normal online servers and cannot affect any solo town or other room.
8. To resume a local test, keep its sandbox room code in the Room code field and select the same test button. The server reloads that valley. A new blank code creates another isolated valley.

Local testing uses the same server authority and client requests as Friends’ Valley. It requires no hosting account or friends online. Test profiles do not occupy extra human slots. NPCs cover empty professions. The local server stops when leaving its test session; this does not represent public always-online hosting.

## Shared vault and earnings
Village goods, construction materials, imported supplies and external sale proceeds belong to the room’s shared vault. There is no private goods inventory and no transfer to Your Town.
Characters keep personal earnings. A displayed fee is reserved before a job and paid once after completion. Pending work and payments persist together. NPC work earns an NPC service payment; an idle human does not receive another worker’s wages.
Initial **playtest recommendations**, not settled production balance: gathering/delivery $10; construction/project labor $60; boat trade/import/repair service $25. Material and project costs are separate and shown before acceptance. These are fixed quoted amounts, not percentage splits.
Player-to-player payments and loans are disabled by the user’s latest decision. Any future loans must carry zero interest. The dormant transfer safeguards have tests, but the feature has no live payment controls.

## Roles and cooperation
One connected human per profession. Switching is allowed when their reserved job is finished. Unoccupied roles use NPC assistance; disconnects return routine jobs to NPCs, and already reserved work can finish safely.
Timber, farmer-grown jute/rope and builder work improve the dock from 10 to 15 to 20 cargo. Traders choose steady wholesale or visible demand prices; sales money enters the vault, service earnings enter their account.
Personal earnings purchase profession-specific tools (25% faster work), boots (25% faster player movement), and trader-owned sailing upgrades (20% faster per level). Every boat carries up to 20 units of one goods type; dock upgrades speed up loading. Private repairs purchase 3 timber from the shared bank at its visible wholesale value and pay the remaining repair cost from personal earnings. Village construction, roads, crop fields, ponds and dock expansion use the shared bank. Each character’s upgrades persist separately.\nAll six professions have completed-job mission counts and related development choices. Shared Lost Ferry Landing clues come from completed profession tasks; village experts investigate missing roles so smaller groups can solve the mystery.
The valley creator may remove shared structures after active contracts finish. Ordinary clients cannot demolish the village. Roads supporting buildings and workers carrying goods are protected.

## Verified checks
- The 17-suite regression run passed solo systems, world isolation, shared-vault lifecycles and one-person test mode.
- Actual client requests created a building, gathered/delivered goods, sold a shipment and paid separate test characters.
- Replayed construction was rejected.
- Test accounts and their room survived local server restart.
- Shared payments/earnings and clues survived save/load; duplicate payments and overdrafts were rejected.
- Phone lobby and scrollable vault were rendered at 390×844 and checked visually. Desktop controls were also rendered.
- Separate-client room checks passed for 2, 3, 4, 5 and 6 players, including full-room rejection and clean disconnects.
- Latest corrected phone vault bounds: x=16, y=48, width=358, height=748 at 390×844; visual preview passed after container layout settled.
- Actual sandbox client requests granted isolated test supplies and purchased a private boat from its personal test account.

## Remaining release decisions and limits
Public hosting needs the user’s provider/server and operating budget. No public endpoint has been deployed or advertised.
These are automated processes on one Mac, not six independent people/devices or a public internet latency test. Exported iPhone behavior, external networking and the human fun/polish gate still need device/group testing.
The dedicated transport prototype uses ENet. Public deployment must add an authenticated/encrypted connection configuration, invite/access policy, resource limits and operational backups before exposing it broadly. Local test identities are random persistent tokens; they are not an account-login product.
Optional payments/loans are deferred by the user; see OPTIONAL_LOAN_DESIGN.md. Seasons, monsoons, industrial gasoline and extra future crop examples are not requirements of this basic six-role checkpoint.

## Storage and trader rules confirmed in playtest

Each valley has three separate 50-unit storage pools: crop and dry goods, dairy and other perishables (including fish and eggs), and wood. Different goods within a pool share its capacity. Homes display their associated store usage. Workers stay home when the complete harvest will not fit, leave sources untouched, and resume once selling or processing creates enough room. Cargo, production batches and import orders reserve their slots and retain reservations after reload. Old saves with more than 50 keep all existing goods; new collection waits until space opens.

Trader trips carry one goods type, up to 20 units. Incoming imports require free storage. Test supplies respect the same limits. Boat equipment improves sailing speed rather than capacity; shared dock upgrades improve loading speed. Player payments and loans remain disabled.

## Buildable storage

Build farm → Structures & workers → Storage now lists Crop Storehouse, Dairy Store and Woodshed with distinct native models and thumbnails. Each costs $200 and 8 wood (Friends’ Valley also pays the normal builder labor quote from shared funds). Each confirmed roadside building adds 50 slots to its own category; the existing 50 starter slots remain. Multiple stores pool their finite capacities by category. Crops, dairy/perishables and wood never share capacity. Existing large_building saves are preserved as Crop Storehouse, including their shade effect. Road-disconnected or unconfirmed stores contribute no slots. Reduced capacity never deletes stored goods; collection pauses until there is room. Buildings and capacity restore after reload.

There are now 38 buildable catalog entries and 38 goods. Storage-purchase/reload/capacity checks passed, and all existing game-check suites passed after updating the category expectation. Storage menu was rendered and inspected at desktop and phone sizes.

## Safe removal flow

Your Town removal now uses the same bottom action bar as placement: select one or more buildings, Confirm removal, or Cancel. A map click only stages selection and outlines footprints in orange; clicking again deselects. Enter confirms and Escape cancels. Selection and cancellation change no goods, money, buildings or saved state. Confirmation rechecks active workers, builder projects and dependent roads, returns refunds once, and restores the village if saving fails. Friends’ Valley removal also asks for confirmation with a Cancel option before sending a request to the server.

All 19 regression suites passed, including actual mouse/touch selection, keyboard confirmation, cancellation, refund-once, reload, save-failure rollback and real Friends’ Valley cancellation. Desktop and phone removal layouts were rendered; phone footer fits the screen.
