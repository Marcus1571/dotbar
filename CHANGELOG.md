# Changelog

## 0.8.3 (2026-12-06)

- Fix: **pressing Apple's overflow chevron now opens the bar below at once** (second operator report on 0.8.2: "I click the chevrons: nothing"). 0.8.2 released the gap only 0.35 s after the click, but macOS lays out the expansion at the instant of the press — the parked items were dropped before dotbar could act, and even a gap free beforehand is not enough: the parked cluster (~450 pt) rarely fits the expanded inline room (~285 pt measured), so macOS drops all of it and draws nothing. Now the gap is pre-released at the click itself (`chevronPending`), and when the chevron really expands the bar below opens immediately — the icons are guaranteed there (verified live: `bar below opened with 7 icon(s)`). On collapse — including macOS's silent auto-collapse seconds later, which used to leave a stale yield state — the bar hides and the gap is re-covered.
- Fix: **"Check for Updates…" was missing** after the 0.8.2 dev install — it exists only in Sparkle-linked (packaged) builds, and the session's reinstall used the bare `build-app.sh`. Dev installs of Sparkle builds: `SPARKLE=1 SIGN_IDENTITY="Developer ID Application: …" scripts/build-app.sh` (the Sparkle framework is already fetched in `.build/sparkle`).

## 0.8.2 (2026-12-06)

- Fix: **Apple's native overflow chevron works again while dotbar is pushed** (operator report 2026-12-06: pressing « showed nothing). Root cause: the squeeze spacer covers the exact gap macOS draws parked icons into when the chevron expands, so every parked icon was dropped — dotbar's own parked path broke the same way. dotbar now yields: when the chevron is expanded (by you or by dotbar) the gap is released and macOS draws the parked icons natively; squeeze/refit/settle stand down while it is expanded; everything is re-covered when it collapses. The chevron's AX frame lies on the laptop screen (AX x=2522, drawn elsewhere), so detection is a menu-bar click plus a 0.35 s state check — never a frame match. Design model per the operator: the chevron is native; dotbar's bar is the last bastion for what even the expanded chevron cannot show (macOS drops those with no AX trace).
- Fix: the squeeze oscillated (`spacer -> 194/186`) without converging when parked items' AX frames sat inside the gap (measured 2026-12-06): "drawn" now excludes items parked behind the collapsed chevron, in squeeze and settleCheck alike.
- Build: dev builds must be Developer ID-signed when the installed copy is (i.e. came from a DMG) — TCC ties the Accessibility grant to the signature and tccd logs `Failed to match existing code requirement` otherwise; re-signing with `codesign --options runtime --timestamp -s "Developer ID Application: …"` before installing matches the stored grant without a re-grant (findings.md).

## 0.8.1 (2026-11-17)

- Fix: **the €1 tier button's focus ring read as "blue bleeding out"** (operator report on 0.8.0) — the About window handed initial keyboard focus to the first TierButton, and macOS 27 paints the focus ring as a blue halo extending past the button's rounded layer. `TierButton` now sets `refusesFirstResponder = true` (click-only control, no keyboard interaction), so no tier button can ever be focused. Same fix queued for diskled-plus 0.12.1 (shared TierButton design).

## 0.8.0 (2026-11-17)

- New: **About page redesigned to the card style** (the heat-warning panel design language, NeverSleep 0.15.0 pattern): **icon header** (icon 52 pt + name + version, leading-aligned) over three soft-background cards — ♥ **Support dotbar** (QR + tier row + link + caption), 🐞 **Report a Bug** (Issues link), 📄 **License & code** (©, MIT, repo link) — with the tagline as the footer. Code: `main.swift` gains the `card(badge:tint:title:)` container (NSStackView + layer background/cornerRadius) and a generalized `symbol(_:size:tint:)` helper; the old `bugRow`/flat centered stack are gone. Window is now 316 pt wide with leading-aligned content. Content unchanged.

## 0.7.1 (2026-11-16)

- Fix: **the updater looped on its own release** — dotbar's `release.sh` writes the dotted version string ("0.7.0") into `CFBundleVersion`, while the appcast's `sparkle:version` is the numeric build stamp (700); Sparkle always compared the installed app as older, offered the same version forever, installed it, relaunched, and offered again. `build-app.sh` now sets `CFBundleVersion` to the numeric stamp computed from the short version (PlistBuddy after the plist write) — 0.7.0 → build 700, 0.7.1 → 701 — matching every sibling app's convention. After updating once to this release the loop stops (701 vs 701 = up to date).

## 0.7.0 (2026-11-16)

- New: **Sparkle updates — "Check for Updates… ⌘U" in the dot's menu + automatic checks (startup + weekly, auto-install)**. dotbar was the only sibling without an updater (GitHub Releases only); ported from usagebar, the closest sibling (same plain-`swiftc` single-module build): `scripts/fetch-sparkle.sh` (pinned Sparkle 2.10.1, SHA-verified), `build-app.sh SPARKLE=1` branch (framework linked + embedded, `SU*` plist keys with the shared EdDSA public key, deepest-first signing), `Sources/dotbar/Updater.swift` (`SPUStandardUpdaterController` wrapper behind `canImport(Sparkle)` — the bare dev run compiles without it), "Check for Updates…" item in the dot's right-click menu (present only in packaged builds), `scripts/make-appcast.sh` (EdDSA-signs `appcast.xml` from a built DMG — new script; the appcast's enclosure points at the GitHub Release asset) and `make-dmg.sh` now sets `SPARKLE=1`. Note: dotbar's Info.plist version stays hardcoded in `build-app.sh` (release.sh seds it) — the appcast build number is computed from the release version.

## 0.6.0 (2026-11-16)

- New: **auto-switch toggle in Settings** (operator request) — "Switch profiles automatically when the display setup changes" (checkbox under the Profiles picker; defaults key `autoSwitch`, default on = the 0.5.0 behavior). When off, `applyForDisplay()` applies nothing and profiles only change when picked by hand (dot's menu or the Settings picker); turning it back on immediately applies the display's profile if the display setup differs from the last switch. The profile note in Settings reflects the toggle state ("Switched to automatically when…" / "Automatic switching is off — pick this profile from the dot's menu.").

## 0.5.0 (2026-11-16)

- New: **tiered donation buttons on the About page** — ☕ €1 (coffee) · 🍔 €5 (burger) · 🍣 €10 (sushi night), each opening PayPal.me **with the amount prefilled**: `https://paypal.me/marcodalmoro/1eur`, `/5eur`, `/10eur` (documented PayPal.Me format `paypal.me/<user>/<amount><currency>`; verified against PayPal's FAQ). QR and the generic link stay. Code: `main.swift` gains `tierRow()`/`tierButton()` (horizontal `NSStackView` of three `TierButton` blue pills — emoji + amount, layer-cornered 9pt, `NSWorkspace.open` on click) and the new `TierButton` class; the camera-hint label reworded to "Scan the code, tap the link, or pick a coffee…". Same design as NeverSleep 0.11 / diskled-plus 0.11 / usagebar 0.10 — the mac-menu-bar-apps About standard.
- Known consequence of this update (operator hit it live 2026-11-16): the build switched signing **ad-hoc → Developer ID** (stable team identity), which invalidates the TCC privacy grant ("Device Control and Data Access") tied to the old code identity — symptoms: the re-auth prompt appears constantly and dotbar's accessibility read finds nothing ("No hidden icons") even though the old grant row still shows enabled. Fix (one time, operator click): System Settings → Privacy & Security → Device Control and Data Access → dotbar.app → toggle OFF and back ON (or remove the row with −, relaunch dotbar, re-allow), then relaunch dotbar. After this, future updates keep the grant — the Developer ID designated requirement is stable across rebuilds, unlike ad-hoc's per-build cdhash.

## 0.4.1 (2026-11-14)

- Fix: right-click on the dot stopped opening the menu in 0.4.0 — the "🪲 Report a Bug…" item was added to the menu twice (the `m.addItem(withTitle:)` convenience already inserts the item; a leftover explicit `m.addItem(bug)` from the earlier construction added the same item again), and AppKit throws on a duplicate add, aborting the menu build before it could display. The leftover line is gone; menu verified live (opens, emoji title renders).

## 0.4.0 (2026-11-14)

- New: **Report a Bug** — a `🪲 Report a Bug…` item in the dot's menu (grouped with About at the top) and a matching "Report a Bug" section on the About window (ladybug + link under the repo line). Both open `github.com/Marcus1571/dotbar/issues` in the default browser. Code: `main.swift` (`click()` menu item + `reportBug()` action; `LinkButton` replaces the attributed-NSTextField link label, whose links never fired on click in these About windows — confirmed in diskled-plus 0.10.1).
- New: **PayPal donation on the About window** — the same support block as the siblings: QR (88 pt, bundled `Resources/paypal-qr.png`), "Support dotbar", tappable `paypal.me/marcodalmoro` link, camera hint; degrades to text without the bundled asset. Asset generated by the self-verifying `scripts/make-qr.swift` (new); `scripts/build-app.sh` copies it into Resources.
- Fix: `NSHighResolutionCapable` added to the Info.plist (was missing — every sibling app has it; dotbar's windows rendered at 1x legacy scale). The ladybug `NSMenuItem.image` still does not render in the dot's menu on macOS 27 even with it (evidence + emoji-title fallback in findings.md).
- Verified live: About window captured headlessly with the QR + bug sections; `reportBug()` opens the browser; the menu item is present in the dot's menu (screenshots in `screens/`).

## 0.3.2 (2026-11-13)

- Fix: hidden icons reappeared in the real menu bar next to short app menus (e.g. Herdr) — macOS 27 draws parked items inline right after the app menus while Accessibility keeps reporting them parked behind its chevron, so the squeeze's check ("any hidden icons drawn left of the separator?") read none and never fired, and the icons sat there for good (measured 2026-11-13). The invisible spacer is now set to cover the whole gap from the end of the frontmost app's menus (read from that app's `AXMenuBar`) to the separator — an anchor that is stable no matter how macOS re-packs the icons — instead of `spacer + distance to the leftmost drawn icon`, which overshot the gap and made macOS drop the spacer entirely (handing the room straight back to the icons). The old fallback (leftmost drawn icon) still applies when the app exposes no menu bar.
- New: a settle check 2 s after every finished squeeze (up to 4 rounds, nothing when there is nothing to do — no polling). macOS re-packs the menu bar seconds after a length change; the grow/squeeze dance previously ended before that settle, so the final layout could have hidden icons drawn that nobody re-pushed (measured: fresh launch, icons drawn at x=138–212 with truthful frames ~15 s after the dance had concluded "0 drawn").

## 0.3.1 (2026-11-11)

- New: the About panel is now the same custom mini page as UsageBar's and NeverSleep's — app icon at 96 pt, name, "Version x (build y)", divider, © 2026 **Marcus1571** (the operator's public identity, used instead of the real name everywhere user-facing: About, Info.plist copyright, LICENSE), the MIT line, the `github.com/Marcus1571/dotbar` link and a one-line tagline. `Resources/Credits.rtf` is gone (it only fed the old standard panel).

## 0.3.0 (2026-11-11)

- Published: dotbar is now distributed like the sibling apps. `scripts/make-dmg.sh` builds `build/dist/dotbar-<version>.dmg` — Developer ID signed (team `NGPL7S3YX3`), notarized through the shared `diskledplus-notary` keychain profile, stapled and validated; the DMG is attached to each GitHub Release. A Developer ID identity in `build-app.sh` also gets the hardened runtime and a timestamp, which notarization requires; the local `dotbar local signing` certificate remains the default for dev installs (it keeps the Accessibility grant across rebuilds).
- New: *About dotbar* at the top of the dot's right-click menu — the standard About panel (accessory apps have no menu bar) showing the new app icon, version and credits.
- New: an app icon, generated at build time by `scripts/make-icon.swift` into an iconset and compiled to `AppIcon.icns` (dark plate, a white dot above a light bar — the menu-bar dot and the second bar below it; no binary assets in the repo). Info.plist gains `CFBundleIconFile`, `CFBundleDisplayName` and a copyright line; `Resources/Credits.rtf` carries the project link.
- New: `LICENSE` (MIT).

## 0.2.1 (2026-11-11)

- Fix: seated items were pressed with the Accessibility press action, which some apps ignore on an item that just appeared — BetterDisplay returned AXError 0 and no menu opened (and Apple's agents without a real app, e.g. the input-menu agent, support neither AXPress nor AXShowMenu at all). A freshly seated item is now pressed with a real synthetic click (CGEvent, left or right button per the click) at its drawn position, which is also the faithful "equivalent of a right click"; the accessibility press stays for items already on the bar and as the fallback when the events cannot be posted. The pointer moves to the icon for the moment of the click, as with any click.

## 0.2.0 (2026-11-11)

- Feature: icons clicked in the below bar now open their menu where it can be seen. When the clicked item is not drawn (pushed away by the separator, or dropped by macOS with no Accessibility trace at all), dotbar *seats* it for the moment: it writes the item's preferred position to just right of the separator in the layout file, shrinks the separator by about one icon's width so the chain still fits, presses the item there once it appears, and restores its saved position and the push when the interaction ends (the next mouse click, or Escape/Return). This also works for dimmed ghosts of single-item apps, which had no element to press. Falls back to the old shrink-and-press path when layout access is missing, the item's layout key is unknown, or the seat does not appear within 1 s.
- Feature: the below-bar icons answer right-clicks (NSButton ignored them). A right-click asks the item for its secondary (context) menu with `AXShowMenu`, falling back to the normal press when an item has no such action; a left-click still opens the primary menu. Navigating an open menu with the keyboard no longer ends the interaction — only clicks, Escape and Return do — and clicks on dotbar's own bar and dot now count too (a local event monitor was added to the global one).

## 0.1.3 (2026-11-06)

- Fix: hidden icons showed again (e.g. with Excel in front). Each push step was judged by the separator's right edge, which moves whenever an icon between it and the dot changes width (iStat Menus text), so every step looked refused and nothing was pushed. Steps are now judged by the left edge; an app switch shrinks only while the left edge stays pinned; the invisible spacer is capped at 400 points.

## 0.1.2 (2026-11-05)

- Fix: with short app menus (e.g. Herdr) a few hidden icons could stay drawn at the left. After each push dotbar now checks for hidden icons still drawn left of the separator and widens its invisible spacer over them.

## 0.1.1 (2026-11-05)

- Profiles in the dot's right-click menu: pick *Large display* or *Laptop screen* and it is applied at once (checkmark on the current one). Plugging or unplugging a display still switches automatically.
- Fix: Save and Apply for the profile not matching the attached display only saved it; it now applies it.

## 0.1.0 (2026-11-05)

- Dot + `┃` separator; icons left of the separator are hidden by pushing them away with a wide separator. Because macOS 27 drops items wider than the room it has, the separator grows in steps until macOS refuses (the room depends on the frontmost app).
- Click the dot: a floating bar below the menu bar lists the hidden items (from Accessibility). Click one: the hidden icons return, the real item is pressed, they hide again after the next click.
- Right-click the dot: Arrange icons / Done arranging, Refresh hidden icons, Quit.
- App icons in the bar; text beside the icon for apps with several items; SF Symbols for Apple's menu-extra agents (no real icon).
- Needs Accessibility only. Signed with a local self-signed certificate so the grant survives rebuilds. Logs to `/tmp/dotbar.log`.
- Known: hiding by pushing is unreliable on large displays, and the laptop-only case is untested. See `findings.md`.
- Hidden-item inventory now comes from MenuBarAgent's single Accessibility window (complete on macOS 27, includes items parked behind the overflow arrow).
- Icons that macOS drops for lack of room (the laptop screen) stay in the bar: dotbar remembers every icon it has seen while its app runs, and remembers across restarts which apps are off the bar (shown dimmed until seen again).
- Clicking an icon in the bar picks the way that opens it: press directly when drawn, expand Apple's overflow chevron when parked behind it, or shrink the separator and press the remembered element.
- Right-click the dot › Launch at login: registers the installed app as a login item (`SMAppService`, listed in System Settings › General › Login Items).
- Arranging is reachable from the bar (slider button at its end); while arranging the dot shows ✓ and a hint under it explains the ⌘-drag until you click ✓.
- Fix: the bar filled with duplicates and "About This Mac" entries (redrawn items were taken for dropped ones; a scan during an open menu read the menu). Drops are now counted per app.
- Profiles: *Large display* and *Laptop screen*, switched automatically. Each is a saved menu-bar order written to macOS's layout file (granted once by picking it). Settings window (⌘,) with a plain explanation, the grant button and a drag-to-reorder list per profile.
- Fix: with an app with short menus in front (e.g. Herdr) hidden icons stayed visible. The push is re-fitted on every app switch, and an invisible spacer takes the last slot macOS keeps.
- Rescans on display changes, app launch/quit and every dot click; append-only timestamped log.
