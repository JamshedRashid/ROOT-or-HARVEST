# Friends’ Valley: save and continue

Friends’ Valley now has Create New Village, Continue Village, Join Village and Previously Joined Villages using its existing retro font and theme. New villages have a display name and a stable random room ID. Continue scans existing local saves, including older villages that use their room code as a name. Choosing Continue hosts that same save on Wi-Fi. Separate create/join forms keep unrelated options hidden.

## Persistence and safety

The existing authoritative SaveManager remains the source of truth for buildings, roads, crops, growth, construction, production, resources, boat progress, inventories, wallets, bank, professions, missions, equipment and account positions. Its existing 15-second autosave and transaction saves remain active. Starting balances apply only when the original account/village is created. No offline production catch-up is added: saved timers resume rather than duplicating output.

Friends saves use atomic temporary-file replacement and retain two previous valid generations (`.bak`, `.bak2`). Loading falls back to these when the primary is unreadable or has the wrong identity. A corrupt primary never overwrites a good backup. If all copies are invalid, joining is refused and the files are kept. Saves cannot overwrite a failed Friends load. Hosts save on disconnect, menu exit and window close; a failed window-close save keeps the game open and displays an error in Settings.

The original persistent device identity (`user://valley_identity.cfg`) is reused. Newly created identities are persisted atomically with a backup before connecting. A damaged existing identity is rejected rather than silently granting a replacement character. Joining saves the registered character before confirming success. Reconnect restores the same account, and existing transaction validation and replay protection remain in place. Outdoor exploration positions now use the same walkability checks as movement.

Guest connection history lives in `user://friends_valley/joined.json`, with atomic replacement and a backup. Only confirmed joins are recorded. Rejoining uses the saved host address, port, room code and name. Repeated joins update one listing. Hosts must be running; a 12-second timeout explains unavailable hosts without creating a replacement village. If DHCP changes the host address, join once with its new address. No cloud database or paid server is required.

Village files: `user://friends_valley/rooms/<room-id>.json`. Use Godot’s Open User Data Folder to find them on either platform. Keep the host’s entire `friends_valley` folder and each device’s identity file when migrating machines. An identity identifies a device/profile, not a cloud account; copying the same identity to two simultaneous clients is refused by the existing duplicate-character check.

Solo keeps its original save path, UI, initialization, load and save behavior. All new backup and library behavior is scoped to Friends’ Valley.

## Automated verification

- New `Tests/friends_save_continue_integration.gd`: menu navigation, multiple named villages, create/continue, host teardown/reopen, automatic checkpoint, failed-save-on-exit feedback, saved position and persistent account restoration, inventory/wallet/bank/building counts, two backup generations, corrupt-primary recovery, real guest UI history and one-click reconnect, history deduplication, offline-host timeout and byte-for-byte Solo save isolation. Passed headless and with Windows OpenGL rendering.
- Existing `friends_lobby_input_integration.gd`: real mouse/keyboard field selection and host button after navigating the new forms. Passed rendered.
- Existing `valley_lan_integration.gd`, `friends_menus_integration.gd`, `friends_personal_boat_integration.gd`, `world_isolation_integration.gd`, `friends_stability_stress.gd`, `world_network_integration.gd`, `solo_walk_camera_integration.gd`: passed, zero assertion failures.
- Godot editor import/script validation: passed.

Tests create isolated fixture rooms and remove only their own newly generated files. Local peers exercise ENet on Windows; they do not constitute a physical Mac LAN test. The injected failed-save fixture produces an expected write-error log. Windows OpenGL also reports six texture cleanup warnings at process shutdown after the multi-world rendered test; assertions pass and no GDScript errors occur. That renderer cleanup issue remains for the subsequent performance/graphics audit.

## Final Windows/Mac LAN test (not yet verified on physical Mac)

1. Update both machines to the same commit. Run the existing project in Godot. Connect both to the same Wi-Fi; allow the host game through the private-network firewall on UDP 24777.
2. On Windows select Friends’ Valley → Create New Village, name it Golden Fields and select Host on Wi-Fi. In the multiplayer lobby note the Windows LAN IPv4 address and room code.
3. On Mac select Join Village, enter that address and code, choose a name and join. Pick different professions. Buy/place a field, collect resources, equip tools, record both personal balances and the bank, and start production.
4. Leave/rejoin on Mac using Previously Joined Villages. Check that profession, position, inventory, equipment and wallet are restored and no items or buildings appear twice.
5. Close both games normally. Restart Windows and select Continue Village → Golden Fields. Rejoin from Mac’s history. Verify buildings, roads, crops, production/boat progress, balances and player progress again.
6. Create a second named village, then continue each in turn. Verify they retain separate progress and the first village’s starting balances were not granted again.
7. Close the Windows host. Try its entry on Mac: it should return a clear offline message within about 12 seconds. Reopen the host’s saved village and retry the same entry.
8. Open Solo and confirm its existing town and progress remain unchanged. Do not delete identity files or real saves for testing.
