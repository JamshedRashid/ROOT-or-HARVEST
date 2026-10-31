# Microphone audit — 2026.10.31.1

## Findings and fixes

- Windows WASAPI capture worked on this machine: native microphone frames encoded as Opus, relayed to a second independent ENet player and decoded into its playback buffer. This does not prove human audibility or another computer's permissions.
- Android first permission grant has a recorder ownership mismatch. Godot's JNI callback starts the native recorder directly before emitting the permission signal. The game's handler then called AudioServer's start, which could fail with ERR_ALREADY_IN_USE. The corrected handler adopts/stops the engine-started recorder, then starts the explicitly requested session. A late grant after OFF, leaving, or pausing stops the native recorder and cannot enable transmission. Physical Android verification is still required.
- Android's configured export already declares RECORD_AUDIO, internet permission and ARM64. Its ARM64 debug/release Opus libraries are present. Other Android architectures are not included.
- iPhone voice is **not ready**: no iOS native Opus library or extension entry is bundled. The existing `Tools/Build/build_ios_opus.sh` must run on macOS with Xcode before signing/exporting and testing a physical iPhone. The purpose string is already configured. This Windows audit did not build or test an iOS app. The UI now explains this missing dependency rather than giving a generic error.
- Browser voice is not supported by the current native-codec/ENet implementation. The UI explains that a native app is needed.
- Previously a stalled input could stay ON indefinitely while sending nothing. After six seconds without frames it now retries once, then stops with a clear explanation. A Retry microphone button provides a fresh explicit attempt. Zero-level incoming frames are reported separately from missing frames.
- Permission requests remain pending until their callback, preventing duplicate requests. WAIT is shown while requesting access. Device/driver diagnostics appear in Voice and Settings. Changing device resets the recovery allowance; live input rate changes discard stale resampler history.
- No microphone audio is written to disk. Only existing device/mute/volume preferences persist. OFF, leaving and pause stop capture; resume follows the saved ON preference.

Engine references inspected:

- [Android permission callback](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/java_godot_lib_jni.cpp#L601)
- [OpenSL input_start / ERR_ALREADY_IN_USE](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/audio_driver_opensl.cpp#L248)
- [AudioServer active flag / idempotent stop](https://github.com/godotengine/godot/blob/4.7.2-stable/servers/audio/audio_server.cpp#L1729)

## Tests

- `friends_voice_integration.gd`: six independent loopback peers, native Opus, delivery/playback, loss concealment, simultaneous speakers, local mutes/volume, room isolation, replay/oversize rejection, reconnect, save/economy invariance: passed, zero failures.
- `voice_hardware_smoke.gd`: actual Windows WASAPI input to remote decoded playback; reopen and fresh packets; bounded recovery; Retry; simulated app pause/resume; OFF halts packets; late permission grant and denial: passed, zero failures. Android callback guards are exercised on Windows; the Android native driver itself is not.
- Initial sandbox-restricted diagnostic could not connect local peers; it was rerun with local networking/audio access and passed. The hardware test now exits immediately on a failed host connection.

## Physical-device checklist

1. Use matching updated native builds. On Windows allow Microphone access and desktop apps in Privacy & security; select the intended input in Settings > Voice. On Android install the rebuilt ARM64 APK and grant microphone permission when first toggled ON.
2. Join the same village, enable one microphone at a time and speak. Verify Input level rises, Sent increments, and the other device's Received/Played counters increment; confirm audible speech with headphones. Then reverse speaker/listener and try simultaneous speech.
3. Test OFF/ON, denial then retry through app permissions, cancellation while the dialog is open, headset removal/reconnection, app background/foreground and village leave/rejoin. No stale speech should play or microphone transmit while OFF.
4. If Sent rises but the meter stays zero, inspect hardware mute/input permission. If Received rises but Played does not, inspect codec/runtime. If Played rises without audible sound, inspect local voice volume/mutes and the OS output route.
5. After building/signing iOS codec/app on a Mac, repeat the same checks on a physical iPhone, including initial permission and app background/foreground. iOS and Android physical testing remains unfinished.
