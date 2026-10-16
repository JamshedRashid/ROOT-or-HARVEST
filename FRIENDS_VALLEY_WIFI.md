# Friends’ Valley · Wi-Fi playable implementation

Updated 16 October 2026 in the existing Desktop `project-harvest` project.

## Start playing locally

1. Open the existing project in Godot. Choose Friends’ Valley.
2. On the Mac or Windows host, enter a name and choose a maximum of 3–6 players. Select **Host on Wi-Fi**. Keep this game running and the host awake.
3. The host screen shows local IP addresses, UDP port **24777**, and a room code beginning `lan-`. Use the Wi-Fi adapter's IP if several addresses appear.
4. On each guest device, enter its own name, the host IP, and the same room code, then select **Join valley**. All devices need the same project build and Wi-Fi network. Guest-isolated networks can prevent joining.
5. Open **Profession, camera & settings** and select Farmer, Woodcutter, Builder, or Dairy Farmer. More than one player may choose a profession; rooms support six humans with these four roles.
6. Open **Store, inventory & village bank**. Its building list uses the existing catalog, filtered for the selected profession. Selecting **Carry preview** does not charge money. Walk to valid land, then left-click or use **Place carried object**. Right-click or **Cancel carried object** cancels. Red previews are invalid; green previews are valid locally, with the final decision made by the host.
7. Walk beside a ready object and press **E** (F also works), or the **Use** button, to collect. Products go into that player's inventory. Existing crop/tree regrowth and animal/production timers remain in use.
8. Sell owned goods to earn personal money, or donate goods to shared storage for production and village work. Enter the amount before selecting the action.
9. The village creator can allocate existing bank money or shared materials to a selected player. Ordinary players may deposit money and donate supplies, but cannot withdraw or allocate shared funds. New personal wallets begin at zero; allocation uses the existing village bank rather than creating extra money.
10. To reopen a saved Wi-Fi village on the same host, enter its `lan-` room code and select **Host on Wi-Fi**. Guests reconnect with the same installed application's persistent identity and keep their wallet, inventory, profession and mission counters.

PC controls: WASD/arrows to walk, right-drag to look around, E/F to collect, C to cycle third person → first person → isometric, left-click to place, right-click/Escape to cancel a preview. Touch direction buttons, drag-to-look, camera/menu and placement buttons are available. First person reuses the existing character arm. Village assets and graphics are retained.

## Existing systems inspected and reused

- `Scenes/Game/main.tscn`: original village world and solo game.
- `Scenes/Multiplayer/FriendsValley.tscn`: existing multiplayer entry scene.
- `valley_network.gd` and request helpers: ENet, authoritative movement, world snapshots, stable identities, room limits, disconnect and rejoin handling.
- `valley_local_test.gd`: existing isolated server/client setup, extended to bind a Wi-Fi host while retaining the loopback sandbox.
- `GridManager`, `BuildingPlacement` and `BuildingPreview`: current footprints, placement checks, roads, previews and construction.
- `GameCatalog`, existing BuildingData/CropData/ItemData/RecipeData resources: existing store entries, materials, products and prices.
- `VoxelFarmer`: existing characters, animation and first-person arm geometry.
- `Inventory`, `ValleyEconomy`, `SoloServices` and `BuildingConstruction`: shared storage/bank, personal account records, production supplies and builder delivery.
- Crop, WoodTree, MilkCow and ProductionBuilding: current growth, collection and production state. In personal Wi-Fi rooms, routine workers do not automatically harvest personal resources; workshop output stays ready for human collection. Existing feed/water and ingredient delivery still operate.
- `SaveManager`: existing per-room atomic saves, world isolation, production state and account persistence. Ownership, personal inventory and mission settings live in optional room/account fields.

No manual node additions or Inspector wiring are required. The existing scenes load the updated scripts and generate their controls. `ValleyPersonalRules` contains the personal room rules and server validation.

## Save compatibility and missions

New Wi-Fi rooms use `room.personal_mode = true`. Existing six-profession dedicated-server rooms, existing sandbox rooms and solo saves retain their current economy. They are not automatically converted. A fresh Wi-Fi room has the new rules; an old room keeps its saved rules.

Personal missions track placement by profession, collection counts by profession and product, and donated supplies. The store displays progress/completion for a placement mission (Builder) or a ten-product collection mission (other professions). Goals are configurable in `room.mission_goals`. Mission rewards are currently zero. Construction uses the existing timed builder system; the initial Builder mission counts confirmed placement rather than waiting for the construction timer.

Goods used by existing workshop recipes still come from village supplies via the existing delivery system. Players can donate ingredients. Creator allocations distribute village materials into private inventories for purchases. Player-to-player trading UI, configurable wage systems, automatic LAN discovery, and public hosting are not part of this Wi-Fi addition. Join by IP is supported.

## Windows, Mac and iPhone

Windows Desktop and universal macOS export presets were added. Permit the game's incoming UDP 24777 on the host's private network. No router port forwarding is needed for same-network play.

The iOS preset now includes `NSLocalNetworkUsageDescription` explaining local village connections. This uses direct unicast connections; no Bonjour discovery was added. See [Apple's local-network permission documentation](https://developer.apple.com/documentation/bundleresources/information-property-list/nslocalnetworkusagedescription).

This Mac currently has Godot **4.7.2**, export templates only for **4.7.1**, and command-line developer tools rather than full Xcode. Install matching export templates before building exports. For iPhone, install full Xcode on the Mac, configure your Apple signing team and bundle identifier, export the iOS project, and build/install it for the connected iPhone. Existing signing fields were left blank rather than inventing credentials. Allow Local Network access on the iPhone. See [Godot's iOS export instructions](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html).

## Validation and limits

- All 51 existing regression suites passed after the core changes, covering solo play, storage, construction, production, world isolation and previous multiplayer behavior.
- Existing separate-process networking tests passed with 2, 3, 4, 5 and 6 clients, full-room rejection and clean server disconnect handling.
- New `Tests/valley_lan_integration.gd` exercises the actual host button plus independent connections: joining, movement, room limits, four professions, private collection/sales/purchases, forbidden purchases, banking permissions, allocations, replay rejection, production output collection, duplicate professions, failed-save rollback, carried-preview preservation, reconnection and host restart.
- `Tests/valley_lan_preview.gd` renders 390×844 phone layouts and desktop camera views. The phone HUD is collapsible, movement buttons sit at the bottom, and the store scrolls. Screenshots were visually reviewed.
- The existing sandbox and economy suites were checked again after the final personal rules and UI additions.

These are local automated checks on one Mac, not a verified three-device session. Windows execution, native iPhone export/signing, real Wi-Fi permissions/firewalls, touch ergonomics on the physical phone and group play remain device acceptance checks. No signed app or desktop executable has been exported in this session. LAN hosting stops when the host game closes or sleeps; the saved village can be reopened.

Run the new gameplay suite with Godot `--headless --path <existing-project> --script res://Tests/valley_lan_integration.gd`. Run the visual suite with a display using `--path <existing-project> --rendering-method gl_compatibility --script res://Tests/valley_lan_preview.gd`. Run these two suites sequentially because both exercise the normal host port. Preview PNGs are written to this chat's `work/friends-valley` folder. Existing catalog UID fallback warnings and small shutdown resource-leak warnings were observed; they did not fail gameplay assertions.
