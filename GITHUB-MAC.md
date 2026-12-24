# LineHarbor | Apple silicon test
24 December 2026. Independent GPL-3.0-or-later adaptation of Gyotaku. Preflight base fa07ba15. No upstream installer is needed.

## Find the build
Open [LineHarbor Mac test](https://github.com/Rarebuffalo/mactap/actions/workflows/lineharbor.yml). Choose a successful main run. Pushes to main start a standard macos-15 job. Maintainers can also select Run workflow on main. Sign in to GitHub to download artifacts. No Apple credentials are needed.

## Download and install
1. In the run summary, check the commit and download **LineHarbor-arm64-<commit>** under Artifacts within seven days. Expand the outer ZIP once. Keep the inner ZIP intact. In Terminal type `cd `, drag the extracted folder into Terminal and press Return. Run

       cat COMMIT
       shasum -a 256 -c SHA256SUMS
       shasum -a 256 LineHarbor-arm64.zip

   Match COMMIT and the app hash to the trusted run summary. Stop on a mismatch. Source.zip contains the matching project source and build instructions.
2. Use a fresh test login on an Apple silicon Mac. Double-click LineHarbor-arm64.zip, move LineHarbor.app to Applications without replacing another copy, and open it from Finder. This preview is ad hoc signed. It has no Developer ID or notarization. If macOS blocks an unidentified developer, only after verifying the build and trusting the source, use System Settings, Privacy & Security, Open Anyway if offered. Stop on damage or malware warnings. Leave Gatekeeper enabled.
3. First OCR use needs internet for model downloads. In the extracted artifact use the UI folder for the four checks in START-HERE.md. Skip its build instructions. Approve only UI/Approved. For the offline relaunch open the same installed app normally. Record OS build, hardware, COMMIT and outcomes. Quit from the menu bar. Remove test folders from Settings and clear the index before discarding the test login. Removing the app alone leaves user data.

## What a green run means
The macos-15 arm64 job uses Rust 1.95 and the optimized ci profile. It preflights Metal, runs formatting, workspace tests excluding Finder trash, and Clippy. It builds this source, verifies the ONNX hash and ad hoc signatures, extracts the delivery ZIP and exercises its CLI with synthetic OCR, nested folder scope, line matching, changes, pause, clearing and config retention. See the run log for OS, SDK and deployment details. Disabled asset fetching during the warm check does not simulate a disconnected Mac.

Manually check Finder launch, menu and shortcut, permissions, highlighting, clipboard and ambiguity, excluded images, offline relaunch, pause and clear with surviving originals. No Sonoma compatibility claim follows from this runner. A test build does not complete license review, dependency source collection, signing or release QA. Keep source and notices together. This preview is for testing only.

[Runner specifications](https://docs.github.com/en/actions/reference/runners/github-hosted-runners) | [Manual dispatch](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/manually-run-a-workflow) | [Artifact downloads](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/download-workflow-artifacts)
