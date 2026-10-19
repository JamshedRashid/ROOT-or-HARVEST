# Friends' Valley voice and platform report

Build: `2026.10.19.3` — protocol: `friends-valley-2-opus1`.

## Implemented

- Existing ENet host-authoritative village sessions retain the 2–6 human-player limit, identities, saves, wallets, shared bank, professions, inventories and purchase/placement validation. No automatic updater or launcher was added.
- A reliable version handshake runs before joining/loading a world. Both protocol and game build must match. Mismatched clients receive an instruction to install the same manual ZIP.
- Team-wide Opus voice uses the existing game connection, unreliable ENet channel 2. Movement remains on channel 1 and reliable transactions on channel 0. The host derives speaker identity and room from the authenticated connection; clients cannot name another speaker or relay into another room.
- Microphone defaults OFF on a fresh installation. The HUD microphone toggles capture, shows actual ON/OFF state, and remembers local preferences. The adjacent speaker opens local voice controls. Settings includes master voice volume, microphone toggle, supported input-device selection, mute everyone/unmute everyone, and per-player mute/volume controls. Existing music and sound settings remain intact.
- Incoming mute/volume preferences are private to the listener and keyed by persistent player identity. They never mute another player's microphone for other listeners. Unmute everyone clears local mute flags; it does not override a deliberately zero volume slider.
- Voice is 48 kHz mono, 20 ms Opus frames, target 16 kbps. Packet/frame bounds, a rate limit, replay protection, a bounded jitter queue and Opus loss concealment protect gameplay responsiveness. Audio exists only in transient buffers; no voice recording or audio files are created.
- Capture stops on mute, disconnect, pause and leaving Friends' Valley. Android permission handling and microphone-device errors produce status messages. Input resampling handles different microphone sample rates.
- Mobile controls provide independent movement and look touches, jump, sprint, sneak, interact/place, cancel, removal and camera switching. They use the existing controller, inventory, hotbar, placement and transactions. Touching a menu stops movement. Mobile scaling is restored on leaving Friends' Valley.
- LAN and Tailscale addresses use the existing manual join form and UDP port 24777. No extra voice server, paid database or separate voice port is required.

Solo scenes, project.godot and Solo gameplay were not edited. The shared Settings script only adds the voice section when a Friends' Valley client exists. The codec extension loads globally, but capture/voice nodes are instantiated only in Friends' Valley.

## Networking finding

A six-client loopback simulation exposed ENet RTT throttle suppression of later clients' unreliable packets. The peer throttle is explicitly configured at connection time so small RTT variations do not suppress bounded voice/movement traffic. Application voice size/rate/buffer limits still apply. Reliable economy transaction handling was not replaced.

## Executed tests

All simulations below ran on this Windows computer; they are not physical-device tests.

- The full regression run passed 78/79 scripts. The starter-entry script printed zero failed assertions but returned a nonzero process status in the batch; isolated reruns exited 0. A final focused network/UI run passed 23/24, with the same starter process-status issue; its final isolated rerun again exited 0. Thus every script has a passing run, but a completely clean single batch was not achieved. This intermittent teardown/process exit remains a limitation.
- Separate-process ENet simulations passed with 4, 5 and 6 clients, including overflow rejection and clean disconnects.
- Voice integration passed: native encode/decode, six participants, simultaneous speakers, packet-loss concealment, replay/oversize rejection, mic-OFF enforcement, independent mutes and volumes, room isolation, incompatible protocol rejection, reconnect identity/inventory/money retention, and unchanged balances during voice traffic.
- Touch integration passed: multiple fingers for movement/look/jump, sprint, release cleanup, existing hotbar selection, voice-menu touch, menu movement reset, and controls fitting a simulated 640x360 viewport.
- Actual Windows WASAPI microphone capture opened successfully, encoded 96 Opus packets in the final two-second check, and stopped sending after OFF. No captured audio was saved. This verifies capture/encoding, not human audibility on another device.
- Godot editor import/script validation and desktop exports were run. See remaining limitations for export warnings and blocked targets.

## Test matrix A–O

| Requested test | Status |
| --- | --- |
| A: Windows host + Mac | Physical test needed |
| B: Windows host + Windows | Separate-process simulation passed; two physical PCs needed |
| C: Windows + Mac + Windows | Physical test needed |
| D/E/F: four/five/six players | Windows-process simulations passed; mixed devices needed |
| G: Windows/macOS/Android/iOS together | Not tested; mobile builds incomplete |
| H: microphone ON/OFF | Windows capture + simulated relay passed; cross-device listening needed |
| I/J/K: global mute, individual mute, volume | Automated local independence and playback gain checks passed; listening check needed |
| L: disconnect/reconnect | Automated tests passed |
| M: LAN/Tailscale | Existing ENet address path preserved; real LAN/Tailscale test needed |
| N: saved reconnect progress | Automated save/reconnect regressions passed |
| O: authoritative purchase/placement | Automated economy/gameplay regressions passed |

## Builds and unfinished platform work

Manual ZIPs are generated locally in `builds/`; compiled distributions are ignored by Git. Source and native runtime dependencies are committed. Nothing downloads or installs updates inside the game.

- Windows x64: exported with bundled native Opus. Normal Windows release startup stayed running for four seconds with no engine/script errors. Both final desktop ZIPs passed archive integrity and every manifest hash check; the Mac archive retained executable permissions. Real desktop microphone capture was tested from the Godot test runner. An exported-release codec roundtrip was not independently verified: official release templates disable script/scene path overrides.
- macOS universal: exported with bundled Opus. Unsigned/not notarized; not run on a Mac. Godot emitted a framework Info.plist warning and generated export metadata. Mac launch, native codec loading, audio permission and audible playback need a Mac check.
- Android arm64: export preset includes Internet and RECORD_AUDIO permissions, landscape orientation and native Opus. APK export was attempted and blocked by absent Java/Android SDK tools (adb, build-tools, apksigner). No APK or Android device compatibility is claimed. Install/configure the Godot-supported JDK/Android SDK and export on a prepared machine: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html
- iOS: microphone and local-network usage descriptions are configured, but the upstream codec has no supplied iOS binary. `Tools/Build/build_ios_opus.sh` is an unexecuted Mac build recipe pinned to the same source revision; its output and Godot integration require validation. Export was attempted and blocked by a missing Apple Team ID. A Mac with Xcode, native codec build, Team ID, provisioning and device deployment is required. iPhone voice/support is unfinished and unverified: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html

There is no acoustic echo cancellation. Use headphones for initial voice tests. Mobile hosts must keep the app in the foreground; background suspension is not a dedicated-server solution. Congestion and microphone/device behavior still need physical testing.

## Reproduce builds

From the project folder:

```powershell
python Tools/Build/build_manual.py --godot 'D:\godot\Godot_v4.7.2-stable_win64_console.exe' --platforms Windows macOS
```

Install matching Godot export templates first. ZIPs contain version/protocol manifests, SHA-256 file hashes, licenses and manual installation instructions. macOS ZIP packaging preserves executable permissions. Android export can be requested after configuring its SDK. Use the Godot iOS exporter on a prepared Mac after validating the native codec.

## Physical acceptance checklist

1. Back up the host's existing user save folder. Extract the same complete manual ZIP on every device. Never copy one player's persistent identity data to another simultaneous player.
2. Windows host: allow the game through the firewall on the intended private network, create/continue a village, capacity 6, note the room code and Wi-Fi IPv4 address. Mac/other clients: enter that address and room code. For Tailscale use the host's reachable Tailscale address and permit UDP 24777 through applicable firewall/ACL rules.
3. Start with two devices, then add the third through sixth. Choose different professions. Walk, jump, switch cameras, open/close menus, equip tools, purchase and place an item. Check wallet deductions once, shared bank values and other players' visuals.
4. With headphones, confirm all microphones initially OFF on fresh preferences. Turn one ON, approve OS permission, speak and listen remotely. Turn OFF and verify silence. Repeat for every device, then simultaneous speakers.
5. Each listener independently mutes one friend and changes their volume. Confirm other listeners are unaffected. Test mute everyone, unmute everyone, master volume, device selection where offered, menu close/reopen and preference retention after restart.
6. Store/take resources, record each inventory/wallet, disconnect a client, rejoin with the same device identity, close the host normally, continue, rejoin again. Confirm saved profession, position, inventory, wallet, treasury and placed objects, with no duplicates.
7. Repeat on Tailscale. Once mobile builds exist, check touch look/movement/jump simultaneously, hotbar and placement, microphone permission deny/allow, pause/resume, reconnect and audio on actual Android/iPhone hardware.

## Main changed files

- Network/protocol: valley_network.gd, Requests/valley_room_requests.gd, valley_voice_relay.gd.
- Friends UI/input: Client/valley_voice.gd, valley_touch_controls.gd, valley_client_ui.gd, valley_controller.gd, valley_game_interface.gd, valley_interaction_guide.gd; conditional Settings section in Scripts/UI/in_game_settings.gd.
- Original icons: Assets/Icons/voice_mic.svg and voice_speaker.svg.
- Native codec: addons/opus (upstream version, licenses and archive hash in PROVENANCE.md).
- Export/build tooling: export_presets.cfg, Tools/Build/build_manual.py, build_ios_opus.sh, .gitignore.
- Tests: friends_voice_integration.gd, friends_touch_integration.gd, voice_hardware_smoke.gd.
