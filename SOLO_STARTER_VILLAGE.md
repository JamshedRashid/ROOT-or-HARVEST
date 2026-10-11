# Solo starter village

New Your Town games start with one farmer home and farmer, three wheat fields, a Crop Storehouse, Woodshed, Drinking Well, eight connected road tiles, three ponds, and about two dozen scattered rain trees. Trees vary in visual size and position, with an open area around the starter farm.

Playtest supplies are 70,000 coins and the existing 30 timber. The temporary coin amount is `PLAYTEST_STARTING_COINS` in `Scripts/World/solo_starter_village.gd`.

The layout only runs when there is no solo save. Continue loads existing progress without adding buildings, replacing trees, or changing money. Tree sizes are saved individually; older saves default to their original size. Friends’ Valley keeps its existing setup and starting balance.

The starter-village check covers the requested buildings, farmer road access, supplies, and tree persistence. Existing behavior suites use a fixed test village so random starter trees do not interfere with their scenarios.
