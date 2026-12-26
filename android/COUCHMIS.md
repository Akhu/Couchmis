# Couchmis Android — Artemis base

The Android client is based on [Artemis (ClassicOldSong/moonlight-android)](https://github.com/ClassicOldSong/moonlight-android), itself derived from Moonlight Android. The initial import is the stable upstream tag `v20.2.6` at commit `4de0227fb6ae5c9ad9f7cc486aed7c3571f5f62f`. The upstream Git history and `LICENSE.txt` (GPL-3.0) are retained; the desktop client remains at the repository root.

## Build

From the Couchmis repository root:

```sh
git submodule update --init --recursive
cd android
./gradlew :app:assembleNonRoot_gameDebug
```

Use JDK 17, Android SDK 36 and NDK 27.0.12077973. Keep the checkout in a path without spaces: ndk-build cannot configure the native sources under a path such as `Side Projects`. The root `.gitmodules` contains the prefixed Android native dependency; do not substitute the desktop moonlight-common-c fork for it.

The upstream test suite initially had five failing Robolectric tests: two unattached Application instances, the wrong layout theme and two obsolete ImageButton casts. The test harness has been corrected to match the actual app lifecycle, theme and clickable views without changing the streaming runtime. All 51 non-root unit tests passed on JDK 17.

## Android preview

`0.1.0-alpha.1` is an independently installable **preview of the Artemis base**, with a Couchmis package ID (`io.github.akhu.couchmis`) and launcher label. It can coexist with Artemis/Moonlight and retains the upstream UI, artwork and streaming behavior. It is not the final Couchmis design. Only the non-root build is distributed. The preview has been assembled as a non-debuggable release APK, verified with apksigner and zipalign, and tested with the 51 Robolectric unit tests. Physical-device launch, pairing, decoding, controller interaction and TV switching remain unverified. Do not publish it as an official Artemis release. The Android-only tag prefix `android-v` avoids triggering the desktop release workflow. The release APK must be signed with a dedicated Couchmis key kept outside Git.

## Scope

This is the upstream baseline, not a feature-complete Android port. The next phase is to reproduce the Couchmis UI and port the automatic handheld/TV profiles, resolution/refresh-rate/bitrate settings, controller navigation and tests, and local Wi-Fi/stream diagnostics. Preserve Artemis's native decoder, pairing, streaming and input paths. Validate on a physical Android device and external display before calling this a complete port.
