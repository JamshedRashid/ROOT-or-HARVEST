# Friends' Valley profession entry and starting village

New players choose **Farmer**, **Woodcutter**, **Builder**, or **Dairy Farmer** before seeing or controlling the village. Their real multiplayer avatar starts outside the matching profession building, replacing the idle Solo worker figures. Returning players retain their saved profession, position, wallet and inventory.

Fresh villages include four completed profession workplaces:

- Farmer Home
- Woodcutter Home
- Dairy Keeper Home
- Builder Hut

They also include one completed storage building per existing category:

- Silo: crops
- Wood Shed: wood
- Storehouse: the existing dairy/general processed-goods category

Starter workplaces and stores have adjacent roads and are free village infrastructure. Existing wells, animals and natural groves remain available. Starting balances stay configurable at 70,000 per new player and 70,000 for a new village bank, without repeat grants.

## Gameplay and preservation

The Woodcutter can collect wood immediately, deposit it in the starting Wood Shed, and let the Builder withdraw it to construct roads. Profession restrictions and atomic host-validated storage/purchase transactions are retained. Stores remain shared facilities; the four workplaces correspond to professions, while the existing six-player capacity and ability to share a profession are preserved.

The initial profession and spawn are saved together. Rejoining does not reset positions or award starting money again. Unselected players remain hidden from other players and cannot send movement commands to the host.

Idle automatic home workers are suppressed only in personal Friends' Valley. Existing in-flight worker deliveries are allowed to finish without showing duplicate worker characters or losing their cargo. The visual automatic builder is hidden in this mode, while the existing construction job processor continues completing player-ordered construction. The trading boatman and other existing trade systems remain available. Solo worker behavior is unchanged.

The starter migration runs once per personal village. It adds missing starter building types on available land, does not duplicate existing facilities, and does not reset buildings already under construction, player inventories, wallets or saved progression. It rolls back if the required facilities cannot fit or save. The migration marker prevents demolished starter facilities from being recreated on later logins.

## Validation

- The new integration test creates a real LAN host and a guest, verifies profession selection before entry, a screen-fitting chooser with hidden HUD, all seven unique completed facilities with road access, idempotent migration, and no idle home NPCs.
- It tests selecting Farmer through actual mouse events, the Farmer doorway spawn, independent guest profession selection, harvesting starter wood, depositing it in the starting shed, Builder withdrawal, road placement, saving and reopening the road and player balance/profession.
- The same scenario is run with the Windows OpenGL renderer. Preview: `Docs/Previews/friends-profession-entry.png`.
- Existing camera, trading, shortcut-offer and world-network tests select a profession before entering gameplay, matching the new flow.
- Solo and existing multiplayer integration/stability tests are run as regressions. Physical Windows-to-Mac LAN testing remains unverified because no Mac client is available here.

For the physical cross-device check, host a fresh village on Windows, choose Builder, then join from Mac using the host's Wi-Fi address and room code and choose Woodcutter. Check the separate starting buildings, deposit harvested wood into the Wood Shed, withdraw it on Windows and place a road. Close normally, Continue the host, then Continue the guest and verify both inventories and professions persist. Use the same updated revision on both machines.

## Local fresh-start reset

At the user's request, the active Friends' Valley save directory and menu history on this Windows computer are moved into a dated recovery archive outside the active `friends_valley` directory after testing. Solo saves and `valley_identity.cfg` are preserved. Archives stay local and are not committed to GitHub. Other computers' local saves and shortcut lists are not modified remotely.

Final verified coverage: **73/73 integration/stability tests passed across the broad regression run and corrected focused reruns**. Eight affected gameplay tests passed in the focused pass; the updated 2,160-selection stress scenario passed separately. Godot editor/import validation completed without script errors. Physical Windows/Mac testing remains pending.

## Atmosphere after profession selection

Fixed an initialization bug where the temporary hidden client world caused atmosphere setup to return permanently. Hidden graphical client replicas now initialize the existing ocean, sky shader, weather visuals and meteor trails; hidden authoritative server worlds still skip rendering setup. The setup is idempotent. Existing Solo visuals, host clock/weather authority and day/night timing are preserved.

Validated with a rendered Friends’ Valley host/client entry test: ocean visible after selection, gameplay camera using the sky, synchronized sunrise/sunset/night shader times, and host-triggered shooting stars visible at night. Six affected headless regression scenarios passed, including world synchronization, day/night, Solo starters and profession entry. The world networking test now waits for confirmed profession admission instead of a fixed delay. Physical Mac testing remains unverified.
