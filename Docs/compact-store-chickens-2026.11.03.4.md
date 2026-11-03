# Compact store cards and visible coop birds — 2026.11.03.4

Both Solo and Friends’ Valley share these fixes.

- Store cards show a name, small picture and top-right i button. Description, target selection and purchase/management controls are collapsed by default; press i to open/close them. Desktop shows four cards per row; narrower screens use three/two/one. Long action labels wrap within the card.
- All purchased coop birds no longer start on the same side of the house. Initial positions spread around clear sides, with clearance checks around each bird.
- Free-roaming 3D bird visuals are excluded from static building collision checks, preventing the bird’s own mesh from blocking its route.
- Existing purchased birds, inventories, production, day/night schedule and prior firefly changes are retained.

Validation: owned-flock regression, compact-card interactions/phone layout/daytime visibility checks, and rendered profession/store layout regression passed. A read-only copy of the current village was used to verify all four saved birds are visible at the saved post-sunrise time, with clear positions on different sides of the coop; the live save was not edited. Windows rendered checks were performed; Mac/phone hardware testing was not.

Manual check: reopen your village, walk around the coop after sunrise and confirm existing birds roam without rebuying them. Open Store, verify four closed cards per row on desktop, press i to see description and purchase options, then close it again. Narrow the window to check the responsive columns.

Follow-up: 2026.11.03.5 fixes the replica lifecycle disabling YardCoop processing. The earlier visibility checks invoked rendering manually and did not catch that client setup bug. See client-flock-rendering-2026.11.03.5.md.
