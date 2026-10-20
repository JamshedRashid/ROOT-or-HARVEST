# Mac microphone diagnosis and fix — 2026.10.20.2

Reported symptom: both computers use the Godot editor; the microphone becomes ON on Windows but stays OFF on Mac.

## Root causes

1. The project left audio input disabled at startup and changed the setting only inside the microphone button handler. Godot 4.7.2 CoreAudio creates its input unit only when the startup input setting is enabled. Its later input_start call fails when that unit does not exist. Windows WASAPI can initialize later, so the Windows-only capture test did not catch this. Source: https://github.com/godotengine/godot/blob/4.7.2-stable/drivers/coreaudio/audio_driver_coreaudio.mm (init and input_start).
2. Separately, the previous exported Mac ZIP had no NSMicrophoneUsageDescription in its app Info.plist. The Mac preset now declares the microphone purpose and the audio-input entitlement. Official requirements: https://docs.godotengine.org/en/4.7/classes/class_editorexportplatformmacos.html#class-editorexportplatformmacos-property-privacy-microphone-usage-description

## Changes

- Added only the macOS startup override audio/driver/enable_input.macos=true. Other platforms keep their previous startup default. This prepares CoreAudio; microphone capture/transmission still starts only when Friends' Valley enables it and stops on OFF/leave/pause. Solo has no voice capture node.
- Use ProjectSettings.get_setting_with_override when reading the startup input setting, so the macOS feature override is respected.
- Reset AudioServer input-active state after native start failure so clicking ON again does not falsely succeed with a stale active flag.
- Added a clear runtime-version/startup/permission failure explanation, live input level, sent/received counts and decoded playback-frame counts in the Voice panel and Settings. No audio is written to disk.
- Declared Mac export privacy purpose and input entitlement; removed duplicate preset sections while retaining their active definitions. Signing/notarization setup remains unchanged.
- Bumped manual build version to 2026.10.20.2. All multiplayer devices must run this same version; save formats and identities are unchanged.
- Expanded Tests/voice_hardware_smoke.gd to use a real microphone and a second full client. Added Mac export/startup regression checks and decoded playback assertions to friends_voice_integration.gd.

## Executed verification

- Windows WASAPI: microphone opened; 97 compressed frames sent in the test window; second client received 49 packets and submitted 54,720 decoded audio frames to its playback buffer (including loss concealment). OFF stopped packets. No audio recordings saved. These are actual local capture/encoding/network/decoding/playback-submission checks, not a human listening test.
- Six-participant synthetic voice integration passed, including the new startup/privacy configuration and both listener playback-buffer assertions.
- Friends menu/camera and Solo parity tests were rerun. Desktop exports and final package verification are performed separately.
- A physical Mac was not available. The root cause was confirmed by project/export inspection and Godot source; the fix is not claimed physically verified on Mac. Actual Mac permission, microphone input and audible cross-device playback remain to be checked.

## On the user's Mac

1. Pull the latest main branch on BOTH computers. Stop the game and restart Godot on Mac, then run Friends' Valley again. A running editor/game keeps the old driver initialization.
2. Use Godot 4.7.2 on both machines. If macOS asks for microphone permission, allow it. If previously denied, open System Settings > Privacy & Security > Microphone and enable Godot. When using an exported app instead, enable that app rather than Godot.
3. In macOS Sound > Input, select a working microphone and check its system input level. Start with the Default microphone device in game; some CoreAudio device changes between different hardware sample rates have upstream limitations.
4. Join the same village, choose a profession, click mic ON and speak. In the speaker/Voice panel, Input level should react and Sent should increase on the talker. Received and Played should increase on the other computer. Each listener must have voice volume above zero and the speaker unmuted.
5. With headphones, verify Mac-to-Windows and Windows-to-Mac audibility, OFF silence, individual mute and local volume. Counters confirm pipeline progress but do not prove a speaker/headphone is audible.
6. If it remains OFF, read the new status message in the speaker panel; it distinguishes missing codec, unsupported Godot runtime, missing startup initialization and native device/permission failure.

No saved villages, inventories, balances or identity files were reset. Manual ZIP installation remains the distribution method.
