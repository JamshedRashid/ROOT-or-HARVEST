# Always-online Friends’ Valley deployment preparation

## Executable entry
The dedicated runner is Scripts/valley_server_runner.gd. It runs a server independently of any player. The default UDP port is 24777 and an alternate port may be provided with --port in user arguments.
A local source development launch uses Godot headless with --path set to this project and --script res://Tools/Server/valley_server_runner.gd.
Do not expose a development/local sandbox instance as the public service.

## Persisted data
Each room lives under Godot user data friends_valley/rooms/<room-code>.json. Room money/goods, player records, reserved task fees, paid ledger, professions, progression and quest clues are saved atomically per room. The local identity token is in valley_identity.cfg on each client.
Your Town’s savegame.json is never used by a valley. Mount a dedicated durable user-data directory for the deployed server and back it up before updates. Never seed deployment with someone’s solo save.

## Before deployment
The provider/existing server, region, budget and access are still missing. No paid resources should be created based on assumptions.
Prepare a matching server/client release, Linux export/runtime, UDP firewall rule, stable endpoint, service supervision and durable storage. Match the RPC code revision exactly.
Public release also needs authenticated/encrypted transport, private invite/access controls, bounded room creation/load, monitoring, backups and tested restores. The local ENet prototype and local random-token identity are not a completed secure internet account service.
Verify an external client, then 2–6 independent devices, adverse latency/disconnects and server restarts. Automated loopback tests are development evidence, not an internet readiness claim.
