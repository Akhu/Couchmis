<img src="app/res/couchmis-512.png" width="124" alt="Couchmis sofa and play icon">

# Couchmis

**Play PC games on the TV with a Steam Deck, Windows handheld or Apple Silicon Mac.**

[Downloads](#downloads) · [Screenshots](#screenshots) · [Setup](#living-room-setup) · [Build & install](#build--install) · [Session logs](#session-logs) · [Status](#status) · [GPL v3](LICENSE)

Couchmis is an independent fork of [Vibemis](https://github.com/navyas321/vibemis).

## Downloads

Find new prereleases on [GitHub Releases](https://github.com/Akhu/Couchmis/releases). See [release automation](RELEASES.md#publish-a-prerelease) for the tag format and signing details.

**[Couchmis 0.7.0 Beta 1 on GitHub Releases](https://github.com/Akhu/Couchmis/releases/tag/v0.7.0-beta.1)**

| Device | Download | Installation |
| --- | --- | --- |
| Mac with Apple Silicon, macOS 13 or later | [Signed and notarized DMG](https://github.com/Akhu/Couchmis/releases/download/v0.7.0-beta.1/Couchmis-0.7.0-Apple-Silicon.dmg) | Drag Couchmis to Applications. |
| Windows x64 handheld, including ROG Ally | [Portable ZIP](https://github.com/Akhu/Couchmis/releases/download/v0.7.0-beta.1/Couchmis-0.7.0-Windows-x64.zip) | Extract the whole archive and run `Couchmis.exe`. The app is unsigned. |
| Steam Deck running SteamOS | [x86-64 Flatpak](https://github.com/Akhu/Couchmis/releases/download/v0.7.0-beta.1/Couchmis-0.7.0-Steam-Deck-x86_64.flatpak) | Open the file in Discover in Desktop Mode, then add Couchmis to Steam as a non-Steam game. |

[SHA-256 checksums](https://github.com/Akhu/Couchmis/releases/download/v0.7.0-beta.1/SHA256SUMS.txt) · [All releases](https://github.com/Akhu/Couchmis/releases)

## Screenshots

![Couch Mode with automatic switching enabled and the TV resolution set to 3840 × 2160 at 60 fps](docs/images/couchmis/couch-mode.png)

**Couch Mode** lets you set up the TV stream before you dock.
The top line shows the active profile. The controls below it set the resolution,
frame rate and bitrate to request when you connect a TV.

| First launch | Steam Deck settings |
| :---: | :---: |
| [![Welcome screen with the quick menu shortcut and Bluetooth pairing tips](docs/images/couchmis/welcome.png)](docs/images/couchmis/welcome.png) | [![Handheld profile set to 1280 × 800 at 90 fps and 25 Mbps with local session logs enabled](docs/images/couchmis/handheld.png)](docs/images/couchmis/handheld.png) |

Captured at 1280 × 800 in an offline Gamescope session. Select either thumbnail for the full-size view.

## Living room setup

Run [Apollo](https://github.com/ClassicOldSong/Apollo) on the gaming PC. Connect both devices to the same network. Pair the
controller with the device running Couchmis. Select the PC in Couchmis and enter
the pairing PIN in Apollo, then choose a game.

### Apple Silicon Mac

![Apollo streams to Couchmis on Mac. Connect the controller to the Mac and the TV via HDMI or a USB-C video adapter.](docs/setup/mac.svg)

Connect the TV before opening Couchmis. In Automatic mode, the Mac launcher and
stream use full screen on an external display. Any external monitor can trigger TV
mode. With several connected, make the TV the main display in System Settings.
Choose **Standard video settings** to use your usual window and video preferences.

### Windows handheld

![Apollo streams to Couchmis on a Windows handheld. Connect the controller to the handheld and the TV via an HDMI dock.](docs/setup/windows.svg)

On a ROG Ally, select Gamepad mode in Armoury Crate. Use the built-in controls
when playing handheld. For the TV, connect the dock, select the TV in Windows
display settings and pair a controller with the handheld.

### Steam Deck setup

![Apollo streams to Couchmis on Steam Deck. Connect the controller to the Deck and the TV via an HDMI dock.](docs/setup/steamdeck.svg)

Dock the Steam Deck and select the TV output in SteamOS. Undock to play on the built-in screen.

## Display profiles

| Default | Stream requested from the PC | Frame rate | Target bitrate |
| --- | ---: | ---: | ---: |
| Windows handheld | 1920 × 1080 | 60 fps | 25 Mbps |
| Mac (built-in) | 1920 × 1080 | 60 fps | 25 Mbps |
| Steam Deck (handheld) | 1280 × 800 | 90 fps | 25 Mbps |
| TV | 3840 × 2160 | 60 fps | 80 Mbps |

Press Menu to open **Settings → Couch Mode** for the TV profile, automatic reconnection and controller test. Use **Settings → Steam Deck**, **Handheld** or **Mac** for the local profile and diagnostics. Use the D-pad to move, A or Right to
enter, Left/Right to adjust, B to return, and LB/RB to change categories.
Use Steam + X for text input in Gaming Mode.

### Bluetooth controllers

On Windows, use Gamepad mode, Bluetooth or USB. On Mac, use **System Settings → Bluetooth** or USB. On Steam Deck, pair the controller in **Steam → Settings → Bluetooth**. Return to the welcome screen or **Settings → Input & gamepad**. Hold LT or RT to see which controller responds. Pads can connect or disconnect while the menu is open. Linux input devices with a confirmed Bluetooth bus get a Bluetooth label. Steam Input can present a virtual pad instead, so a numbered pad without a Bluetooth label is normal. Controller status is displayed locally and never included in the session diagnostics.

- On Steam Deck, **Automatic** checks Linux display connectors. An active external HDMI, DP or DVI
  output selects TV, even when Gamescope presents a 720p window. A dock alone is insufficient.
- **Reconnect on display change** waits for three seconds of stable detection,
  disconnects the stream and requests a resume. A brief interruption is expected.
  Disable it to apply the new profile on the next launch.
- **Handheld (Mac on macOS) / Always TV** force a profile. Display profile is shared between both settings pages.
  Resolution, frame rate and bitrate override the corresponding per-game settings for
  interactive streams. Choose **Standard video settings** to restore normal video preferences.
- Select 60 fps for a 60 Hz panel. For actual 4K output, check the SteamOS display
  mode, the shortcut's game resolution (Native or 3840 × 2160), dock, cable and host.
  A 4K stream can still be downscaled by the compositor.

## Build & install

For the source matching the downloadable packages, start from the beta tag.
The recursive checkout includes the streaming, discovery and controller dependencies.

```sh
git clone --recursive --branch v0.7.0-beta.1 https://github.com/Akhu/Couchmis.git
cd Couchmis
```

### Apple Silicon

Open the standalone DMG and drag Couchmis to Applications. This arm64 build
targets macOS 13 Ventura and newer, including macOS 15 and 26. Homebrew is
not required on the destination Mac. Allow local network access for discovery.

For a reproducible build with Xcode and Python 3, run from a fresh checkout

```sh
git submodule update --init --recursive
python3 setup-deps.py
python3 -m venv build-macos/aqt
build-macos/aqt/bin/pip install aqtinstall==3.3.0
build-macos/aqt/bin/aqt install-qt mac desktop 6.9.3 clang_64 -O build-macos/Qt --archives qtbase qtdeclarative qtsvg qtshadertools qttools
macos/build-compatible.sh
macos/test.sh
```

The dependency setup replaces `libs/mac`. The app uses the official Qt kit and
Moonlight's macOS libraries. The separate `macos/build.sh` is for local Homebrew
development only. Its dependencies may require a newer OS.

#### Packaging a standalone DMG

After building, set `SIGN_IDENTITY` to a Developer ID Application identity and
`NOTARY_PROFILE` to a configured notarytool Keychain profile. Run `macos/package.sh`
to bundle Qt, SDL and the media libraries, verify arm64 dependencies, sign the app
and DMG, submit the DMG to Apple and staple the ticket. Packaging fails if any
binary raises the minimum above macOS 13.0. Find the DMG under
`build-macos/compatible/`. Run `macos/icon.sh` before building to regenerate
the icon from the Couchmis PNGs.

### Windows handhelds (x64)

Extract the entire Windows ZIP and open `Couchmis.exe`. Set the handheld
controls to Gamepad mode. On a ROG Ally, use Armoury Crate to select that mode.
Use **Settings → Handheld** for the integrated screen and **Couch Mode** for
the dock. Automatic mode targets active HDMI, DisplayPort, DVI or wired indirect
outputs. Choose Standard video settings to restore desktop window preferences.

The Windows workflow builds on Windows Server 2022 with MSVC and Qt 6.9.3.
To reproduce it locally, use PowerShell 7.4+ in a Visual Studio 2022 x64 developer
environment with Qt's MSVC x64 bin directory on PATH. Initialize submodules
recursively and run `./windows/build.ps1`. The portable files are under
`build/windows/Couchmis/`. The script runs the launcher self-test before upload.

### Steam Deck

Run from this checkout in a dedicated parent directory on x86-64 Linux. The scripts use sibling directories
for SDL_ttf, build products, the Flatpak staging area and the local repository.
With Flatpak and a user Flathub remote configured, run

```sh
flatpak install --user flathub org.kde.Sdk//6.10 org.kde.Platform//6.10 org.freedesktop.Platform.codecs-extra//25.08-extra
git clone --branch release-2.24.0 --depth 1 https://github.com/libsdl-org/SDL_ttf.git ../SDL_ttf
git submodule update --init --recursive
deck/build.sh
deck/test.sh
deck/package.sh
flatpak run io.github.akhu.VibemisDeck
```

The last script builds `../Couchmis.flatpak` and installs or replaces this user's
Couchmis package. The original Flatpak ID and data paths are retained so existing Vibemis Deck users keep their pairings and preferences. In Desktop Mode,
add Couchmis to Steam as a non-Steam application and select a Gamepad layout.
Pair your host in the client. See the [original project guide](https://github.com/navyas321/vibemis/tree/04beac9efeeafc89e9d66039840dec7936124c86)
for host features. Its downloads and release notes apply to upstream.

## Session logs

Open **Settings → Steam Deck**, **Handheld** or **Mac** for live radio readings and the last stream summary.
Local session logs are enabled by default. Switch them off before starting a stream
to prevent new files. Delete existing files manually under

```text
~/Library/Application Support/Couchmis/Couchmis/sessions/
~/.var/app/io.github.akhu.VibemisDeck/data/Vibemis Project/Vibemis Deck/sessions/
```

Each stream segment gets a JSON Lines file. The client keeps up to 20 files, including
reconnections. Rows include stream settings at start, samples roughly every two seconds,
and a final sample on orderly disconnect. The diagnostic writer sends nothing off-device.
It excludes SSIDs, MAC addresses, IPs, hostnames, game titles, credentials and packet contents.
Timestamps and radio information can still reveal usage patterns. Review before sharing.
These guarantees apply only to the new session files. Keep ordinary application debug logs private.

| Fields | Interpretation |
| --- | --- |
| `wifi`, `band`, `frequency_mhz`, `channel`, `signal_dbm` | Linux station readings. Wi-Fi generation is inferred from radio rate metadata when available. |
| `rx_mbps`, `tx_mbps`, `station_tx_retries`, `station_tx_failed` | Radio link rates and cumulative station counters. These cover other traffic too and can reset on reassociation. A connected Wi-Fi interface may be idle while streaming over Ethernet. |
| `rtt_ms`, `rtt_variance_ms` | Transport latency estimates when available. |
| `rtp_received`, `rtp_missing`, `rtp_reordered` | Unique video RTP packets and sequence gaps before error correction, including parity traffic. Late arrivals within 1,024 sequence numbers can close gaps. |
| `frames`, `frame_gaps` | Complete video frames delivered for decoding and skipped frame numbers. |

**Investigating a stutter.** Compare consecutive samples. If the missing count rises
but frame gaps stay flat, recovery may have worked. Compare the same interval with RTT,
signal and radio retries. A sequence gap alone cannot identify where a packet disappeared.
Missing metrics mean unavailable data. Very long outages and sequence resets can skew counts.

## Status

The Windows x64 build passed the launcher self-test on Windows Server 2022. Testing on a physical ROG Ally is still pending.

The experimental Apple Silicon build has been compiled and launched with Metal and VideoToolbox. Live Apollo streaming on a TV with a physical controller still needs validation.

Experimental SteamOS build. Tested under a 720p Gamescope window with live Wi-Fi
readings. Automated checks cover profile defaults, simulated connector changes,
sequence wraparound, delayed and duplicate packets, logging and opt-out.
Physical docking during a live stream, host resolution renegotiation, real 4K60
playback and complete controller coverage still need hardware testing.

## Roadmap

- [ ] Validate dock and undock with real hosts, multiple displays and Bluetooth controllers.
- [ ] Test every dialog with controller input, including pairing, errors and text entry.
- [ ] Add session graphs, a scrubbed report export and an active-route indicator.
- [ ] Prototype an Android handheld client with the same profile and diagnostic model.
- [ ] Review artwork, dependencies and distribution terms before the first stable release.

## Contributing & credits

Include your OS version, device, display mode, controller layout and reproducible steps in bug
reports. Use synthetic data for tests and omit private configuration, credentials and captures.

Modified in December 2026 for SteamOS profiles, controller settings, diagnostics and local
Flatpak builds. Distributed under [GNU GPL v3](LICENSE). Retain upstream notices and the
licenses of bundled dependencies. Thanks to [Vibemis](https://github.com/navyas321/vibemis),
[Artemis desktop](https://github.com/wjbeckett/artemis), [Moonlight Qt](https://github.com/moonlight-stream/moonlight-qt)
and [moonlight-common-c](https://github.com/navyas321/moonlight-common-c).
See [upstream credits](https://github.com/navyas321/vibemis/blob/04beac9efeeafc89e9d66039840dec7936124c86/README.md)
for additional contributors. This community project is independent of Valve and the upstream maintainers.
