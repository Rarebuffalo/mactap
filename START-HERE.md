**LineHarbor Mac test** | [Build with GitHub Actions, download and install](GITHUB-MAC.md). Updated 24 December 2026. The upstream installer installs Gyotaku.

# LineHarbor | Mac acceptance card
22 December 2026 • Local GPL-3.0-or-later adaptation • Source, no tested Mac binary

Use a fresh, disposable login on an Apple silicon Mac running macOS 14 or newer. Start in a GUI session with no other Gyotaku or LineHarbor process. Have full Xcode selected with Metal tools, accepted licenses, rustup and Rust 1.95.0 with rustfmt and Clippy. Internet access is required for dependencies, Microsoft's runtime and first use of the OCR models. Use synthetic fixtures only. The upstream README, installer and release links install Gyotaku. Leave those alone.

## One command
From the extracted LineHarbor directory run

    LINEHARBOR_TEST_ACCOUNT=YES bash lineharbor/build-mac.sh

This builds the local release, checks the staged app and unpacked helper, exercises the isolated reader, rehearses replacement and removal by moving the staged bundle, then opens the unpacked app through LaunchServices. No user Applications install or distribution signing. Keep the printed preview directory and smoke.log. An early failure means the stage did not pass. Use another fresh login if prior state is detected. The script does not overwrite old user data. Default start-at-login should stay off.

The smoke log records the builder OS and build, Xcode, SDK and requested target. Both Metal tools must compile and link a tiny probe before Cargo runs. Check the arm64 minimum OS and SDK in the load commands for gyotaku, gyotaku-app and ONNX. Resolve missing metadata or any minimum above 14.0 before claiming that target. Sonoma compatibility requires a separate successful run on Sonoma, including the hands-on checks.

## Four hands-on checks
1. **Open and scope.** In the printed UI folder, check that the picker mentions subfolders before confirmation. Approve only Approved, never its parent or Nested separately. Confirm no folders were preselected. After first setup open Search LineHarbor from the menu, dismiss, then summon with Option Shift S. Check HARBOR finds ticket.png with its line highlighted. OCEAN must find nothing. In Preview copy the pixels of Excluded/clipboard-only.png with Select All and Copy. Wait for the reader to settle. CORAL must stay absent.
2. **Copy.** With ticket.png selected, Command K must paste exactly “Ticket HARBOR 7284” into a blank local editor. Command C with no selected lines should include “Second note is private”. Check Command Shift C pastes an image and Command Shift O reveals Approved/Nested/ticket.png. Confirm there is no Trash action. Do not delete any originals.
3. **Pause and ambiguity.** Pause reading in the menu. Copy Excluded/ambiguous.png into Approved. Search 7350 and expect nothing until Resume reading. Then search HARBOR and explicitly select ambiguous.png. Copy a harmless sentinel such as “unchanged” from the editor. Return to that result, press Command K and paste into the editor. Expect the sentinel unchanged and a prompt to narrow the search. Search 7350 and retry. Expect “Ticket HARBOR 7350”.
4. **Offline and clearing.** Disconnect networking manually after downloads. Quit via the tray, reopen the exact package-test/Applications/LineHarbor.app with the same HOME override as in the script if necessary. Verify saved scope and reindex a fresh copy while offline. Remove Approved in Settings, wait for results to disappear, then activate Clear search index twice within six seconds. Check both approved originals still open and the excluded files are intact. Reopen and verify no results. Quit the tray app before ending the session.

For a consistent relaunch within this test, use the printed directory as OUT and run

    open -n --env "HOME=$OUT/UI/Home" "$OUT/package-test/Applications/LineHarbor.app"

Record OS build, model, source archive digest, smoke.log, the four outcomes and any failure. No real screenshots are needed. The reader uses local SQLite and unencrypted caches, ordinary saved paths and recursive folder indexing. Suggest folders checks candidate destinations only on request. Intentional text and image copies use the standard system clipboard. With Handoff enabled, Universal Clipboard may transfer them to nearby eligible Apple devices. Backups and synced folders also have separate OS settings. Clear is logical deletion, without a secure erase guarantee. See LineHarbor-Verification.md for limits and lineharbor/NOTICES.md for license terms.
