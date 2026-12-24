# LineHarbor | local release checks
22 December 2026 • Source only • macOS acceptance is open

## Baseline and changes
This public test project is based on the 7155eec6 local snapshot. The Linux results below apply to the earlier a0b38fa baseline. Follow GITHUB-MAC.md for current CI and artifact instructions.

- The earlier onboarding counted candidate images before a choice. Start empty, make destination suggestions explicit, count only picker additions and let the user confirm the folder list. Initial scans exclude hidden files and symlink entries. The watcher checks components under the root. This is not a sandbox or a guarantee against racing filesystem replacements.
- Clipboard saving had been off by default but optional. Remove its UI and hidden clipboard-incoming command. Sanitize saved clipboard flags and legacy directory on both startup and live reload. Existing historical files are not deleted. Already saved images inside an explicitly approved folder remain eligible. Explicit Copy match, Copy text, Copy image and Reveal remain bound. No physical gestures.
- The original Trash action required confirmation. Remove detail and bulk Trash controls and disable the trash and undo bindings, including overrides. Guard the actual move handler. Upstream implementation and tests remain in source. The Mac smoke omits its real Finder trash exercise.

## Exact upstream comparison
[release.yml, lines 268–304](https://github.com/xevrion/gyotaku/blob/262754077f755ec42a5706196525134ed94ec153/.github/workflows/release.yml#L268-L304) builds a locked release, stages the pinned ONNX dylib, recognizes a known string, packages both binaries plus runtime and license, hashes the archive and uploads it. Our script uses Microsoft NuGet directly, verifies the identical original dylib digest before local signing, builds an icon and branded bundle, archives and verifies locally and tests the unpacked helper using LineHarbor fixtures. No artifact upload.

[install.yml, lines 72–124](https://github.com/xevrion/gyotaku/blob/262754077f755ec42a5706196525134ed94ec153/.github/workflows/install.yml#L72-L124) downloads the published upstream app, checks version, OCR, plist, menu-only flag, icon and process, then updates and uninstalls. We avoid that download entirely. Verify our executable names, ID, display name, icon, arm64 slices, bytes, ad hoc signatures and exact running executable path. Stage a same-version replacement and removal while preserving a separate config sentinel. This does not prove an upgrade between releases, real installer, Spotlight registration, GUI interaction or Gatekeeper acceptance.

## Cloud evidence
Debian 13 x86_64, Rust 1.95.0, locked workspace, local system library links and fontconfig metadata, dependency optimization reduced for the development build. Both Linux executables built. Formatting, git diff checks and Clippy with warnings denied passed. 10 CLI, 43 application, 95 core and 38 OCR tests passed. The two additional ignored OCR tests passed separately using the pinned CLIP merges file. 188 unique passes. See lineharbor/linux-results.txt.

The shared smoke ran through the compiled Linux CLI with isolated directories. A cold no-fetch attempt failed as expected. Used verified staged Linux runtime and model files, then disabled the application's model downloader. Two-line OCR, literal output, repeat scan, excluded folder, linked file, legacy settings, disabled import subcommand, pause, resume, replacement, ambiguity, removal, scope revocation, zero remaining database rows and fixture byte comparisons passed. No live pasteboard was touched. The downloader switch does not block unrelated network traffic or prove network isolation.

Verified Microsoft 1.28.0 NuGet extraction independently. The macOS library was arm64 Mach-O with SHA-256 244e53902258550e4b3afc3231c3cf8ba860173fc47a1fb572082ed822e6973f. Both scripts passed bash -n and ShellCheck 0.11.0. Parsed plist and verified Linux host rejection. A Linux --once launch created the isolated index but timed out after eight seconds without a display. No rendered GUI evidence.

## Release gates
No Mac was attached. First-run downloads via the Mac app, Mac compilation, package checks, offline behavior, permission denial/revocation, real pasteboard, menu and shortcut behavior, accessibility, sleep, reboot and clearing still need device evidence. Run START-HERE.md on minimum and latest supported OS versions. Resolve storage protection, scope and cache retention, dependency and model rights and matching corresponding source before any distribution. Developer ID, hardened runtime, notarization, stapling and quarantined clean-machine installation require separate approval. The preview is not release-ready.

## Local refinement, 2026-12-22, based on a0b38fa

Linux x86_64. Both lineharbor scripts passed bash -n and ShellCheck 0.11.0. Running bash lineharbor/build-mac.sh returned 2 at the intended platform guard. git diff --check passed. An isolated shell harness exercised the actual probe block with simulated xcrun responses. Missing metal, missing metallib, compile failure, link failure and missing output stopped it. Simulated success continued. The report function handled modern and legacy load commands, unrelated commands and tool failure. UI staging reproduced the ticket bytes at Approved/Nested/ticket.png. The reader script now expects approved/Nested/event.png while authorizing only approved.

Onboarding already explained recursion. Settings and the picker now explicitly mention subfolders. Only Rust display strings changed. In crates/app/src/platform/macos.rs copy_text and copy_image use GPUI write_to_clipboard. No app-level local-only option was found. Treat these intentional copies as standard system clipboard use subject to Handoff. No OS transfer was tested.

No rebuild or new reader run. Previous results apply to the earlier candidate. Actual OS, Xcode, SDK, Metal compilation and arm64 deployment metadata remain pending in smoke.log on a Mac. Validate both executables and ONNX, nested search, prompt visibility, clipboard behavior and all four interactive checks in START-HERE.md. A newer builder cannot establish Sonoma support. Signing for distribution and notarization remain separate.
