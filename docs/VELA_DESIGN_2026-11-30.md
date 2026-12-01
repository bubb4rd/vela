# Vela interface, 2026-11-30

The owner's Chain design (`chain.html`, `chain.png` and `VEYRA.md` in `Documents/veyra-designs`) applied to the Veyra 2.2.2 interface, followed by the English-only source conversion and local C++/QML build on 2026-12-01.

## Design

| Part | Rule | Where |
|---|---|---|
| Surfaces | Neutral, no hue, so panels do not tint the picture. Light is the default | `Theme.qml` |
| Player | One dark slab in both themes. Anything over the picture uses the `player*` tokens | `Theme.qml`, `ProPage.qml` |
| Ember | The Vela orange-red signal (`#DC4414` light / `#F06222` dark; `#C82A10`→`#F08A18` / `#E62414`→`#F19E18` wire), and whatever is on. A choice between options is solid ink | `ProChain.qml`, `VSwitch.qml`, `VSeg.qml`, `Theme.qml` |
| Type | Hanken Grotesk. Its figures are all 560 units wide, and it has no `tnum` feature. Characters it lacks come from the system fonts | `Theme.qml`, `fonts/` |
| Settings | A grid of up to four fields when wide, one column when narrow | `VFields.qml`, `VRow.qml` |
| Load | Amber from 70%, red from 100%. An unmeasured value is a dash, never 0 | `ProBudget.qml` |

Small text uses `accentText` (`#B6310C` light / `#FF8B52` dark), because the main ember swatch sits below 4.5:1 on light surfaces. `tst_vela.qml` checks that all text colours reach 4.5:1.

## Where it differs from chain.png

- **Order.** The wire follows `compileChainExecutionPlan`. Video denoise runs before Color, and with NR on, Beauty runs before Anti-aliasing. The mockup had both the other way round and marked them as guesses.
- **Width.** The side panel is 376 px, not 348. `listInspectorWidth` does not accept less, and translated labels need the room.
- **Capture.** Play/pause stays, because it can pause a live source. The seek bar and times are hidden.
- **Beauty** (and NR with no layers) has a + button until it has a layer, because there is nothing to switch on.
- **Nodes** opens from an icon beside the preset menu. The Nodes page has the new colours and controls but not a new layout.
- **Reset this page** is in the preset menu. It resets enhancement settings across stages, not just the open one.

`VEYRA.md` lists the frame rate behind the 60→30 load budget as unknown. `stageBudgetMs()` in `Status.cpp` says it uses the content rate after duplicate frames are removed.

## Kept

- The saved ids: `palette` `classic` is now Light (and the default) and `dusk` is Dark; `accent` `orange` is Ember and `white` is ink. A profile that explicitly saved `classic` will therefore open in Light.
- The exe name, data folders, virtual camera, `veyra://` links and update feed. The updater still installs upstream Veyra releases, which would replace this interface.
- "Veyra" in the original author's messages, the sponsor page, and other messages and dialogs. The name Vela is used for the window title, home page, About page, mark and icon. About says "Based on Veyra".

## Removed

The sunset intro (`DuskIntro.qml`), the gradient fill (`VAccentFill.qml`), and the settings for the intro and the background gradient. The old artwork stays for now, because `package-windows-installer.py` uses some of it. The installer and README still have the old look.

## Checked

Files are in `D:/Veyra-dev/claude-vela-ui-20261130`. The `E:` paths in `AGENTS.md` do not exist on this PC. The installed copy was only read, and its QML still matches the copy taken at the start.

1. **Real app:** the 2.2.2 release exe in a private copy with this QML, a private profile and a generated 1080p30 clip, in English. Because translations are compiled into the exe, the copy had English text in place of the ten new strings.
   - Light: home, Professional (most stages), Minimal, Nodes, Export, six settings sections and five dialogs.
   - Dark: home, Professional and the Appearance settings.
   - Professional at 1440x900, 720x600 and 900x380, and the fullscreen quick-adjust panel in Light.
2. **One effects-on reading, not a benchmark:** RTX 3070 Ti, denoise + RTX Video SR Standard Medium to 4K + DLSS 2X. It showed 60.0 submit fps, 1% low 57.4, 11.1 ms processing time and 33% load, with 0.2, 2.9 and 2.8 ms for the stages. GPU use was 67%, other apps were running, and it was not repeated.
3. **Qt Quick tests**, run through PySide6 6.8.3 because the C++ runner could not be built:
   - Before the English-only request, a run with Chinese source text passed 39 of 39 files (326 checks). A later run, after small edits, had 4 failures in `tst_components` and `tst_slider_value`, which cover hover, dragging and focus. That run used desktop windows while the PC was in use.
   - In English and offscreen, after the English-only change below: 39 of 39 files, 327 checks, no failures. Before that change, 18 checks failed in English on both the original and new interface.
   - `tst_vela.qml` is new: 19 checks, all passing. They include the engine order in five modes, the wire, contrast, saved ids, resizing and unmeasured values.
   - `tst_backdrop`, `tst_menu_layout` and `tst_beauty_list_delete` were updated for the new design.
4. All 122 QML files compile.

## Not checked

- A build from this source, the C++ tests (including `PlaylistWindowTests`), the new exe icon, the installer and packaging.
- The last small edits in the real app: the HUD "Off" label, long field labels, and the timing panel's headings. They were covered only by compiling, the tests, and an offscreen render of the timing panel made before its headings changed. That panel has not been seen in fullscreen since its gauges were fixed.
- Dark in Nodes, Export and the dialogs. The PS5, Xbox, PC streaming and controller screens in either theme.
- Any capture card or console, HDR output, VFG, other display scales, and GPU-drawn interface mode.

## English only

Requested after the redesign. The app's text is now English in the source, and the other nine languages, the language setting, the catalog (`i18n/`), its scripts (`scripts/i18n/`) and `UiLanguage` are gone. `MessageText.h` turns engine messages into Qt text. The installer, START-HERE.txt and browser extension are English only too. A saved `language` value is ignored. `Theme.fontUi` is Hanken Grotesk.

5,137 strings were converted from the catalog's English text, except for the diagnostics report, which never had translations and was translated by hand. The converter checked that each C++ file is the same outside its strings, and that placeholders match, with their original format codes (`{:.1f}`).

**Chinese that stays, because it is data and not text:**

| Text | Where | Why |
|---|---|---|
| Default controller profile | `StreamInputCapture`, controller QML pages | The saved name of a profile. It is shown as "Default" |
| Four built-in preset names | `PresetLibrary.cpp` | Matched with names in saved preset files. English names must not be added to that check: a user's own preset called "Balanced" would be taken for a built-in one and dropped |
| Subtitle track markers | `bridge/Subtitles.cpp` | How Chinese subtitle tracks are found |
| A program's file name | `PerfDiagnosticsSystem.cpp`, `PresentationHooks.h` | The Douyin live companion's real name |
| Model prompt and sentence marks | `LiveTranslationPrompt.h`, `LiveSentences.cpp` | Part of live translation |

Code comments, log history, most older scripts and docs, and Unicode test data are also unchanged.

**Messages the code reads:** image saving reports success through its status text (`imageSaveReported`), and the export queue stops when a message contains `(-28)` or `error 112`. Change these messages and checks together. Four C++ test checks that the automatic conversion got wrong (for example "Done" for a message that says "finished") were fixed by hand. `FileSafetyTests` looked for two messages the app no longer had: one check was updated, and the other (`exportWorkerTest`) is still out of date.

New diagnostics go in a `Diagnostics` folder as `Veyra-diagnostics_*.zip`. Older ones stay where they are.

## Build and verification, 2026-12-01

Built in a private workspace at `D:/Veyra-dev/claude-vela-build-20261201` (no system-wide installs; installed Veyra copy untouched; nothing committed or pushed).

### Toolchain and dependencies

- **Compiler / build:** MSVC 19.44.35229 (VS 18 Community), CMake + Ninja `Release` (`-j 2`, static `/MT` CRT per `CMakeLists.txt`).
- **Qt:** 6.8.3 (`msvc2022_64`) via `aqt`.
- **OpenSSL:** 3.6.4 static `/MT` (`x64-windows-static`, Release-only overlay triplet) via `vcpkg` (`libcrypto.lib` statically linked; no external OpenSSL DLL dependency).
- **FFmpeg:** patched `n9.0.2` headers + `.lib` import libs matching the 2.2.2 runtime DLLs (`avcodec-63`, `avformat-63`, `avutil-61`, `swscale-10`, `swresample-7`, `avfilter-12`, `dav1d`).
- **libdovi:** built from `quietvoid/dovi_tool` commit `d1abe0e27ff2c7ab3339614d06db9f8a058af6b2` with Rust (`--features capi --crate-type cdylib`) and `cbindgen` 0.29.4 (`dolby_vision.dll`, `dolby_vision.dll.lib`, `libdovi/rpu_parser.h`).
- **NVIDIA SDKs / headers:** DLSS SDK `310.9.16`, NVOF SDK, `nv-codec-headers` 13.0 (NVENC), CUDA 12.9 driver headers (`cuda.h` 12090, conda-forge hash-verified) for VFG.

### Compile fix

- `apps/veyra-portable/Launcher.cpp:68`: removed a leftover third string from the `FailureText` aggregate return after the English-only conversion reduced `FailureText` from three fields to two.

### Built targets and private stage

- Updated `qml/Veyra/VelaMark.qml`, `tools/qt_probe/make-vela-icon.py`, `assets/veyra.ico`, and `assets/veyra-app-icon.png` to the swept-sail Vela brand mark and **Frame 55** dark charcoal rounded-square icon (`#1A1A1A` + `#F19E18`→`#E62414` gradient), adopted the **Ember** orange-red UI accent into `qml/Veyra/Theme.qml` (`ember` / `accentText` / `wireFrom` / `wireTo` / `wireDot` / `ring`, keeping `cobalt` as a token alias and `"orange"` as the saved preference ID) and `qml/Veyra/SettingsPage.qml` (swatch tooltip `"Ember"`), rebuilt the executables with the embedded Frame 55 icon, synced the full `qml/Veyra` tree into `stage/Vela`, and re-verified `veyra_qml_quick_tests.exe` offscreen (327 passed, 0 failed, 1 skipped) plus the offscreen `stage/Vela/veyra_qml_ui.exe --portable-update-probe 2.2.2` smoke check (`rc=0`).
- Built `veyra_qml_ui.exe` (11.2 MB), `veyra_frame_analyzer.exe` (870 KB), `veyra_portable_launcher.exe` (534 KB), `veyra_update_worker.exe` (4.7 MB), `virtualcam/{veyra-camera-setup.exe,veyra-virtualcam32.dll,veyra-virtualcam64.dll}`, and 120 `.dxil` shaders.
- Verified with `dumpbin /dependents` that `veyra_qml_ui.exe` links only Windows DLLs, Qt6, FFmpeg 9.0.2, and `dolby_vision.dll` (OpenSSL statically linked).
- Assembled a real-copy (0 hard links) private stage at `D:/Veyra-dev/claude-vela-build-20261201/stage/Vela` from the 2.2.2 runtime donor, replaced binaries, `qml/Veyra`, icons, `dolby_vision.dll`, and `virtualcam`, omitted `i18n/`, and synced + independently SHA-256 verified all 120 built shaders with `scripts/acceptance/sync-built-shaders.py` (`0` mismatches).

### C++ and staged checks run (English, offscreen, private data/temp dirs)

- **Native C++ Qt Quick runner (`veyra_qml_quick_tests.exe`, `QT_QPA_PLATFORM=offscreen`):** 327 passed, 0 failed, 1 skipped (`MenuAndRowLayout::test_rendered_spring_text`, optional raster comparison without artifact dir).
- **C++ unit/integration tests passed (15 runs, `rc=0`):**
  - `veyra_preset_library_tests`, `veyra_effect_chain_tests`, `veyra_ui_contract_tests`, `veyra_repair_contract_tests`, `veyra_capture_startup_tests`, `veyra_capture_format_selection_tests`, `veyra_frame_analysis_tests`, `veyra_export_queue_tests`, `veyra_update_checker_tests`, `veyra_qml_data_tests`, `veyra_qml_cache_tests`, `veyra_vfg_settings_tests` (683 checks, 0 failures), `veyra_libdovi_bridge_tests` (256 checks, 0 failures against `dovi_tool` fixtures).
  - `veyra_file_safety_tests graph`: passed on RTX 3070 Ti D3D12 with built shaders.
  - `veyra_export_workflow_tests mp4`: encoded 3,600 frames of `vela-test-1080p30.mp4` via NVIDIA NVENC H.264 (D3D12) in the independent export worker.
- **`veyra_playlist_window_tests` (`QT_QPA_PLATFORM=offscreen`):** 48 of 48 functional assertions passed (production shell loads in Professional view, wide/compact transport, Ctrl+P rebind, fullscreen lock, native drag/drop, history confirm/clear); the 2 warning-count assertions failed solely due to Qt's offscreen plugin noise (`QFontDatabase`, `OpenThemeData`, `raise()`), with zero QML warnings.
- **Staged launch smoke check:** `stage/Vela/veyra_qml_ui.exe --portable-update-probe 2.2.2 --data-dir <private> --exit-after 1000` (offscreen, `QT_QPA_PLATFORM=offscreen`, `QT_QPA_PLATFORM_PLUGIN_PATH` pointing to build Qt plugins, private `VEYRA_LOG_FILE`) exited `0` in 4.33 s, reporting embedded 10-size icon, RTX 3070 Ti enumeration, GPU priority `5/5`, 180 Hz VRR display query, zero QML errors, and `QML startup completed`.

### Features omitted from this build

- `VEYRA_ENABLE_REMOTEPLAY=OFF` (PS5 Remote Play), `VEYRA_ENABLE_XBOX=OFF`, `VEYRA_ENABLE_MOONLIGHT=OFF`.
- AMD AMF FRC, FidelityFX/FSR, RDNA3 NR, Intel XeSS, ONNX Runtime DirectML (RIFE), DeckLink, Magewell, `libass` (built-in styled subtitle renderer remains enabled).
- `VEYRA_UPDATE_PUBLIC_KEY` and `VEYRA_VB_CABLE_PACKAGE` left unset.

### Still not checked

- Launching the newly built `veyra_qml_ui.exe` in a visible desktop window (kept offscreen to avoid opening windows on the desktop), interactive playback/UI walkthrough on the new binary, and the updater question (still unanswered; updater unchanged).
- `veyra_live_presentation_tests` (compiled and linked, skipped at runtime because it calls `ShowWindow` on desktop windows), `veyra_export_worker_failure_tests`, `veyra_subtitle_format_tests` (needs external PGS fixtures), and `veyra_file_safety_tests export-worker-failure` (still has the outdated message check on line 135).
- Real capture card / console input, HDR output, VFG GPU runtime execution, other display scales, GPU-drawn UI mode, installer, and public packaging.
