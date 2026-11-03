# Multiplayer flock rendering — 2026.11.03.5

Root cause: `ValleyClientUI` disables processing on replica-world children to prevent client-side production. Its exception enabled cows only. YardCoop and PigeonLoft therefore never received their per-frame visual updates, so birds were absent despite correct saved ownership and daytime state.

The replica setup now enables YardCoop subclasses too. Their existing authority guard allows local rendering and returns before any production/resource mutation. No birds are reset or repurchased.

The regression test now waits for a normal host snapshot and client frames, without manually invoking the client flock renderer. It verifies automatic processing, creation of all four birds, and actual scene-tree visibility after sunrise. Headless host/client and rendered Windows checks passed with zero failures. Earlier tests explicitly invoked the renderer and missed this lifecycle bug. macOS is exported but not hardware tested.

Restart the game with this build on all devices, reopen the existing village, and check the purchased flock after sunrise. Store cards and prior firefly changes remain unchanged.

Expanded checks cover automatic cow/goat/sheep herd rendering and pigeon creation as well as all four chickens. CowBarn updates are explicitly enabled regardless of legacy personal-mode flags; authority guards still prevent client production changes. Purchase replies now appear at the top of animal management controls, including rejection reasons such as being too far from the selected home. The current live save was read only: it contains four purchased chickens and four pigeons, while cow/sheep barn animal counts are zero.
