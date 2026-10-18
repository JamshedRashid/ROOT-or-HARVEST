# Friends' Valley menu and village shortcuts

The main menu has exactly five actions: **Create New Village**, **Continue Village**, **Join Village**, **Previously Joined Villages**, and **Back to World Selection**. It reuses the existing Friends' Valley pixel font, theme and controls. Solo scripts, scenes and saves are unchanged.

## Continue and shortcuts

- Continue opens the most recently confirmed village immediately. A previous host reopens the saved world as host; a previous guest reconnects to the remembered host. There is no selection screen or extra form. Continue is disabled when no valid previous session exists.
- Failed connections display friendly feedback and keep the previous session details for another attempt.
- Joining a village offers **Save Shortcut** or **Not Now**. Progress is retained by the host independently of this choice.
- Previously Joined Villages displays at most six user-saved shortcuts, with village names and **JOIN** / **REMOVE** controls. Repeated joins update the existing village's address and recent-play time instead of creating duplicates.
- At six slots, saving another village displays exactly:

  > You have reached the maximum of 6 saved villages.
  > Remove one to save another.

  The player chooses a shortcut to remove and confirms the action. Nothing is automatically evicted.
- Removing a shortcut affects only quick join. World files, player identity, inventories, professions, balances and progression remain intact. Manual rejoining restores the same host-side account and offers to save the shortcut again.
- Continue is independent of shortcuts. Removing the latest village's shortcut preserves its Continue entry.

## Persistence and migration

The host's existing `user://friends_valley/rooms/` saves and the player's existing identity file remain authoritative and unchanged. New menu metadata uses `user://friends_valley/joined.json.menu`, with an atomic temporary-file write and a `.bak` recovery copy.

On the first run of this version, legacy history and valid hosted saves are examined to preserve the latest valid session. The active shortcut list starts empty once. Legacy history is retained as recovery metadata, but is no longer displayed or used to automatically repopulate shortcuts. Restarting does not repeat the cleanup. No existing saved world is deleted.

## Changed files

- `Scripts/Multiplayer/Client/valley_client_ui.gd`: five main actions, immediate Continue, JOIN/REMOVE rows, removal confirmations, optional save prompt and six-slot management.
- `Scripts/Multiplayer/Client/valley_library.gd`: versioned menu metadata, one-time migration, separate latest session, explicit shortcuts, deduplication, ordering, limit and backup recovery.
- `Tests/friends_save_continue_integration.gd`: actual host and guest continuation through fresh UI instances, manual rejoin after removal, restored money/inventory and unchanged world/Solo saves.
- `Tests/friends_shortcuts_integration.gd`: duplicate legacy history cleanup, six-slot limit, endpoint updates, ordering, removal and backup recovery.
- `Tests/friends_shortcut_menu_integration.gd`: five main buttons, rendered mouse input, removal confirmation, immediate guest Continue and offline feedback.
- `Tests/friends_shortcut_offer_integration.gd`: full-slot guest prompt, cancellation, chosen removal, resaving and clean return to gameplay.
- `Tests/friends_shortcut_restart_integration.gd`: persistence and removal across three separate Godot process launches.

## Automated validation

Godot 4.7.2 on Windows:

- Broad regression suite: **69/69 passed**, including Solo, movement, cameras, placement, economy, shared storage, multiplayer saving, reconnecting and stability stress.
- Three additional menu/prompt/process-restart tests passed, covering **72 distinct integration/stability tests** in total.
- Final focused checks after metadata recovery hardening: **8/8 passed**.
- Rendered OpenGL tests passed for actual menu clicks and the in-game full-shortcut prompt. Previews are in `Docs/Previews/friends-clean-menu.png`, `friends-saved-shortcuts.png`, and `friends-full-shortcut-offer.png`.
- Separate ENet host/client processes: groups of **2, 3, 4, 5 and 6 clients** passed, including full-room rejection and clean disconnect checks.
- The existing intentional save-write-failure test emits an expected save error and verifies that the host stays open. Existing OpenGL shutdown texture cleanup warnings may appear in multi-world rendered tests; no script errors or test failures were observed.

All new tests use isolated menu metadata and generated test worlds. They do not clear the player's real shortcuts, identity or world saves.

## Physical Windows / Mac check

Physical cross-device testing remains unverified because a Mac client was not available. Use the same updated commit on both machines:

1. Connect Windows and Mac to the same Wi-Fi. On Windows, create a named village and select **Host on Wi-Fi**. Keep the host running. Open the in-game multiplayer lobby to read the host's Wi-Fi address and room code.
2. On Mac, choose **Join Village**, enter the Windows Wi-Fi address and room code, and join. Use the LAN address, not `127.0.0.1`. Allow the game's network access if the OS asks.
3. Save the shortcut. Choose a profession, collect resources and note the personal balance and inventory. Leave the village, then use **Previously Joined Villages → JOIN** and verify the same progress.
4. Remove that shortcut and confirm. Rejoin manually using the same address/code. Verify inventory, money and profession are restored; accept the new Save Shortcut offer.
5. Close both games normally. Reopen Windows and choose **Continue Village** to host the same world. Reopen Mac and choose **Continue Village** to reconnect directly. Verify buildings, shared bank, personal progress and storage remain unchanged.
6. With Windows offline, try Mac's Continue/quick join and verify friendly feedback. Reopen the host and retry. Fill six shortcuts in ordinary play and verify a seventh requires choosing a removal rather than automatically replacing an entry.

If the host's Wi-Fi address changes, manually join with its new address; an already saved shortcut is updated after the confirmed join.
