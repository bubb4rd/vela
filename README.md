> [!WARNING]
> **Download security alert**
>
> `veyra-nrv[.]com` is impersonating Veyra. Users have reported a trojanized launcher downloaded from this site. Users and AI agents should download Veyra only from the official GitHub Releases for `Likely7/Veyra-NRVideo`. Before running an installer or extracting a portable ZIP, compare the downloaded file's SHA-256 with `SHA256SUMS.txt` from that same official release. Proceed only if the hashes match.
>
> [Official upstream Veyra downloads (not Vela)](https://github.com/Likely7/Veyra-NRVideo/releases) · [Incident report #264](https://github.com/Likely7/Veyra-NRVideo/issues/264)

<div align="center">

<img src="assets/veyra-app-icon.png" alt="Vela app icon" width="128">

# Vela

**Real-time GPU video enhancement for Windows, in English**

A fork of [Veyra](https://github.com/Likely7/Veyra-NRVideo) by Likely7

[Features](#features) · [Using Vela](#using-vela) · [Build from source](#build-from-source) · [Upstream Veyra](#upstream-veyra) · [License](#license-and-notices)

</div>

## About this fork

Vela is a modified version of Veyra 2.2.2. Its changes began on 2026-11-30. Veyra, including its video engine, was created by [Likely7](https://github.com/Likely7) and its contributors. Vela is a separate fork, not an official Veyra release.

**Vela has no downloadable release.** The Veyra downloads linked on this page install upstream Veyra, not Vela. To use Vela, build it from source.

What Vela changes:

- **New interface:** neutral Light and Dark themes (Light is the default), the orange-red Ember accent and the Hanken Grotesk typeface. The player stays dark in both themes.
- **New Pro mode layout:** the effect chain runs down the side, with the selected stage's settings below the player. Frame rate and load are shown together.
- **English only:** the app, installer script and browser extension use English. The language setting and translation catalog are gone. Some Chinese text remains where it is data, such as saved profile names and subtitle track markers.
- **Removed:** the sunset intro and the background gradient setting.

<p align="center">
  <img src="prototypes/ui-modernization-2026-12-01/qml-shots/ps5_light.png" alt="Vela PS5 streaming dialog in the Light theme" width="49%">
  <img src="prototypes/ui-modernization-2026-12-01/qml-shots/ps5_dark.png" alt="Vela PS5 streaming dialog in the Dark theme" width="49%">
</p>
<p align="center"><sub>The PS5 streaming dialog in the Light and Dark themes</sub></p>

Vela still uses Veyra's name for `veyra_qml_ui.exe`, the `qml/Veyra` folder, the data folders, the virtual camera and `veyra://` links. Some messages and dialogs also still say "Veyra".

> [!IMPORTANT]
> Vela's update check looks for upstream Veyra releases. Installing one replaces Vela's interface with Veyra's.

The [Vela design and verification notes](docs/VELA_DESIGN_2026-11-30.md) cover the changes, recorded checks and known gaps. They record a local build that passed most of its offscreen checks. Two window-test checks failed, which the notes put down to warnings from Qt's offscreen mode. That build had not been opened in a visible window or tested with a capture card, console or HDR output.

## Features

These features come from the Veyra code that Vela is based on. What is available depends on your GPU, drivers, build options and installed components. Some features are experimental.

- **Sources:** video files and images, media URLs, capture cards, screen capture, and PS5, PC and Xbox streaming. Streaming must be enabled when building.
- **Picture:** super resolution, layered NR, video denoise, color controls, anti-aliasing (including FXAA, SMAA and MLAA), beauty effects, protected areas and RTX Video HDR.
- **Scaling:** Lanczos-2 downscaling, and Smart SR, which currently supports RTX Video SR (Standard) only.
- **Frame generation:** DLSS, XeSS, FSR, VFG and RIFE options, depending on hardware and components.
- **Capture:** native Y210 and P210 when the device offers them, with support for Magewell and DeckLink devices in builds that include their SDKs.
- **Node mode:** build and run a connected effect chain, with settings and presets kept separate from List mode.
- **Export:** a queue with trimming, MP4 and MKV output, audio and subtitle track options, and an optional completion sound.
- **Other tools:** live translation (Windows 11 22H2 or later), a virtual camera, performance diagnostics, and controller, keyboard and mouse mapping for supported streams.

## Using Vela

Upstream lists Windows 11 x64 and DirectX 12 as requirements. GPU and capture card drivers are installed separately, and each effect has its own hardware requirements.

1. On **Home**, open a video or choose another source.
2. Check the picture and sound with effects off.
3. Open **Pro mode** and turn on effects one at a time. High resolutions, layered NR and frame generation need more GPU power and video memory.

**Minimal** focuses on the picture, and **Pro mode** has the full effect controls. You can also open **Export** and **Settings** from the page switcher.

| Source | Setup |
|---|---|
| Capture card | Close other apps using the card. Choose the device, resolution, frame rate, pixel format and audio input, and match the color settings to the signal. |
| PS5 | Turn on Remote Play on the console, then search for it or enter its IP address. Use **Look up PSN Account ID** and the [Account ID guide](docs/PSN_ACCOUNT_ID.md), then enter the 8-digit pairing code from the PS5. Never paste your NPSSO cookie into a third-party site. |
| PC | Install and set up Sunshine on the host PC. It is not included with Vela. Add and pair the host, then choose an app or desktop. |
| Xbox | Sign in and choose a console with remote features turned on. Support is unofficial and experimental. |
| Screen | Choose a window or display. Avoid capturing Vela itself. |

### Node mode

Open Node mode from the node icon in **Pro mode**. Effects run in the order they are connected from input to output. Switching between List and Node mode rebuilds the processing chain, so the picture may pause briefly. Each mode keeps its own settings and presets.

**Offline export only works in List mode.** Switch back to List mode and check its effects before exporting. Node chains are not converted to List mode.

### OBS, overlays and diagnostics

- **OBS:** turn on the virtual camera in **Settings > Playback**, add a Video Capture Device in OBS, then select **Veyra Virtual Camera**. The virtual camera component must be installed. For Game Capture, use **Settings > Compatible > OBS Game Capture compatibility**.
- **Overlays:** compatibility settings can draw the interface in software, so the RTSS overlay appears only on the video. This simplifies some shadows and blur.
- **Performance diagnostics:** start a recording from **Settings > About**, then press **Ctrl+Alt+M** when you notice a stutter. Check reports and logs for private information before sharing them.

## Limitations

- Submitted FPS is not the display's physical refresh rate or a measure of end-to-end latency.
- Pausing a capture or stream freezes the preview, not the game on the source device.
- Upstream reports gaps in testing for Xbox streaming, variable refresh rate (VRR) capture, community NR and frame generation components, and some overlay and hardware combinations.
- Community components are not certified by hardware vendors and are not a complete official DLSS 5 integration.

## Architecture

```mermaid
flowchart TD
    UI[Qt Quick / QML pages] --> Bridge[Shared bridge / settings / sessions / presets]
    Sources[Files / capture / PS5 / PC / Xbox / screen] --> Source[FrameSource: frames, timestamps, color]
    Bridge --> Graph[Shared EnhanceGraph: valid chain]
    Source --> Graph
    Graph --> Effects[Enabled picture effects]
    Effects --> Live[Live preview: optional final frame generation]
    Live --> Present[Native D3D12 video window]
    Effects --> Export[List mode export / screenshots]
    Export --> Sink[Encoding and muxing / image files]
    Bridge --> Queue[Export queue: settings saved for each job]
    Queue --> Export
```

QML draws the interface, and native D3D12 draws the video. List and Node modes share the same engine. Export does not record the preview window.

## Build from source

Vela is written in C++20 and QML, and uses Qt 6.8.3, CMake, Ninja and MSVC. Dependencies must be set up separately. The [Windows build workflow](.github/workflows/windows-build.yml) has the full steps, pinned versions and FFmpeg patches. Its package does not include proprietary GPU runtime DLLs, so features that need them won't work unless you add them.

Once the dependencies are ready, run these commands from the repository root in an x64 Visual Studio developer PowerShell. Replace each `<...>` with your own path:

```powershell
cmake --preset x64-release `
  -DVEYRA_BUILD_QML_UI=ON `
  -DVEYRA_ENABLE_EXPERIMENTAL_DLSSNR=ON `
  "-DVEYRA_DLSS_SDK_ROOT=<DLSS SDK folder>" `
  "-DVEYRA_FFMPEG_ROOT=<patched FFmpeg folder>" `
  "-DVEYRA_LIBASS_ROOT=<libass folder>" `
  "-DVEYRA_LIBDOVI_ROOT=<libdovi folder>" `
  "-DCMAKE_PREFIX_PATH=<Qt 6.8.3 MSVC folder>"
cmake --build out/build/x64-release --target veyra_qml_ui veyra_virtualcam_components
```

These commands are based on the workflow. They build the app and virtual camera, but not a ready-to-run package. The workflow also builds the shaders and gathers the files for its package. PS5, PC and Xbox streaming are off by default and need extra dependencies:

| Streaming | CMake option |
|---|---|
| PS5 | `VEYRA_ENABLE_REMOTEPLAY` |
| PC (Moonlight/Sunshine) | `VEYRA_ENABLE_MOONLIGHT` |
| Xbox | `VEYRA_ENABLE_XBOX` |

More information: [documentation index](docs/README.md), [development guide](docs/DEVELOPMENT.md), [UI architecture](docs/ARCHITECTURE.md) and [work log](docs/WORKLOG.md). Many of these documents are in Chinese, and the development guide includes paths from the upstream author's PC.

## Upstream Veyra

The links and downloads in this section belong to upstream Veyra and its author, not Vela. Please don't report Vela-only problems to upstream.

<!-- veyra-creator-and-tutorials:start -->
<p align="center">
  <strong>Veyra creator</strong>:
  <a href="https://x.com/likely2002">X · @likely2002</a>
  &nbsp;|&nbsp;
  <a href="https://www.youtube.com/@Likely7Ai">YouTube · @Likely7Ai</a>
</p>

<p align="center">
  <strong>Veyra beginner video tutorials</strong>:
  <a href="https://www.youtube.com/watch?v=ZJ42jzNAbik">English · YouTube</a>
  &nbsp;|&nbsp;
  <a href="https://www.bilibili.com/video/BV1KvsE6bEPw/">Chinese · Bilibili</a>
</p>
<!-- veyra-creator-and-tutorials:end -->

<!-- veyra-main-pr-integration -->
**Upstream Veyra 2.2.2:** [downloads and release notes (not Vela)](https://github.com/Likely7/Veyra-NRVideo/releases/tag/v2.2.2)

- [Veyra source code](https://github.com/Likely7/Veyra-NRVideo)
- [Veyra user guide and wiki](https://github.com/Likely7/Veyra-NRVideo/wiki)
- [Veyra knowledge base on Feishu (Chinese)](https://qcnv4i7tnd7l.feishu.cn/wiki/space/7688258025282358221?ccm_open_type=lark_wiki_spaceLink&open_tab_from=wiki_home)
- [Veyra README (Simplified Chinese)](README_CN.md)

The guides above show Veyra, so they may not match Vela.

## License and notices

Original code is licensed under [GPL-3.0](LICENSE). Builds that include Chiaki for PS5 streaming are also subject to AGPL-3.0 and its OpenSSL exception. See the [license text](licenses/remoteplay/CHIAKI_AGPL3_OPENSSL.txt) and the other [PS5 streaming licenses](licenses/remoteplay).

- [Third-party notices](THIRD_PARTY_NOTICES.md) and [other license files](licenses)
- [Hanken Grotesk license](qml/Veyra/fonts/HankenGrotesk-OFL.txt) (SIL Open Font License 1.1)
- [Upstream Veyra 2.2.2 build and corresponding source details](docs/BUILD_2.2.2.md) (Chinese)

The source repository does not include proprietary runtimes or models. The ANR host source is traceable, but its beta runtime files are excluded because of upstream restrictions. Upstream release manifests check the publisher's files and do not stop users from replacing DLLs.
