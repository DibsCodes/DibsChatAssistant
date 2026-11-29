# Dibs Chat Assistant implementation matrix

Read this and `REQUIREMENTS.md` first when picking Dibs Chat Assistant back up.

- Owner: Claude, with the user testing in game
- Updated: 2026-11-28

## Resume checkpoint

v0.1.0-beta released 2026-11-28 (first CurseForge beta). The user confirmed the main window position works in
game; the new look, Edit Mode popup and minimap button were sim-checked only before the release.
Next: the user's in-game feedback (see "Game checks").

## Where things are

Paths are relative to the WoW install, `~/Games/Battlenet_Games/World of Warcraft`.

| What | Where |
|---|---|
| Repo (also the installed addon, through a link) | `devResources/DibsChatAssistant` ← `_forever_/Interface/AddOns/DibsChatAssistant` (relative symlink) |
| GitHub | github.com/DibsCodes/DibsChatAssistant (public), branch `main` |
| CurseForge | project 1838945, slug `dibs-chat-assistant` (created by the user 2026-11-28; `X-Curse-Project-ID` in the TOC). Builds need the project's source URL set on CurseForge and a GitHub webhook. Release by tag `vX.Y.Z-beta` (tag first, main 90 s later, as for the DibsUI suite) |
| Saved settings | `DibsChatAssistantDB` (account: profiles, options), `DibsChatAssistantCharDB` (character: chosen profile) |
| Window look (2026-11-28) | `PortraitFrameFlatTemplate` with the icon as portrait (`Media/Portrait.tga`), like the character pane; the DibsUI-Options style otherwise: grey/gold tertiary-atlas buttons, slide switches (`ToggleTrack`/`ToggleKnob` copied from DibsUI-Options), gold headings over `Options_HorizontalDivider`, a tinted status strip, one card per window in a `MinimalScrollBar` list |
| Portrait | `Media/Portrait.tga` (128): the source on a 1420 px square in its own background colour rgb(6,5,5), offset -118-96, which centres the gold window (834x459+175+384 in the source) in the ring; the back window and arrows may crop. The ring covers the art's outer edge, so judge it in the sim at 3x scale |
| Minimap icon | `Media/MinimapIcon.tga` (64, circle-cut): 1040 px square from the source at +72+94, centred on the gold window |
| Icon | Source `art/AddonIcon-source.png` (1254 px, black background); game copy `Media/AddonIcon.tga` (64 px, background flood-filled transparent at 2% fuzz, trimmed, padded square) |

## Files (TOC load order)

| File | Does |
|---|---|
| `Core.lua` | Namespace (`_G.DibsChatAssistant`), saved variables, profile create/update/rename/delete, events |
| `Snapshot.lua` | Reads the chat now (`Capture`), helpers per window, `Describe` text for the window |
| `Apply.lua` | `Apply(profile, {dry, channelsOnly})`, `Run` (combat wait, later passes, chat report), login trigger |
| `Minimap.lua` | The minimap button (after UI.lua in the TOC; created from `OnLoaded`) |
| `UI.lua` | The /dca window, popups, Options > AddOns page, slash commands |

## Implementation coverage

| Row | REQ IDs | Status | Checks |
|---|---|---|---|
| IMP-01 | 006 | sim-checked | Capture then CountDifferences = 0; docked tab places, floating point/size, messages and channels recorded |
| IMP-02 | 008, 009 | sim-checked | Closed a window, renamed one, opened an extra, changed window 1's channels/messages: 14 differences, `/dca apply` → 0 |
| IMP-03 | 007, 010, 011 | sim-checked (login) | The sim's reload fires as a login: profile applied, "Fixed your chat… (8 changes)" |
| IMP-04 | 001–005 | sim-checked | Window, dropdown, buttons, status line, preview |
| IMP-06 | 013 | sim-checked | Saved at bottom left 430 x 170; moved to top left 520 x 260 → 1 difference; Apply → same place and size, 0 differences |
| IMP-07 | 001–005, D-7 | sim-checked | New look: with a profile, and with None; portrait checked at 3x scale |
| IMP-08 | 014 | sim-checked | Real Edit Mode open/close (ShowUIPanel/HideUIPanel) → popup; Put it back → 0 differences; Escape → closed, unchanged; Update profile → profile has the new place, 0 differences; no popup when matching. Note: leaving Edit Mode reverts the main window to the layout's spot, which can differ from the profile even when you didn't touch chat, so the popup can show then too (worded to fit) |
| IMP-09 | 015 | sim-checked | Button shown at 190°, click opens the window, tooltip shows the profile; switch off hides it and stays hidden after /reload; on shows it again |
| IMP-05 | 012 | sim-checked | Options > AddOns page with icon |

## Game checks (for the user)

1. Set chat up, `/dca` → New. Log out and back in: no chat line (nothing to fix).
2. Close a tab, rename one, drag a tab out to float, leave a custom channel. Log out and in: all set back, and one "Fixed your chat" line.
3. A second character: pick the same profile, log in, see its chat match.
4. Move and resize the main chat window (Edit Mode), log out and in: it goes back to the profile's place. Then Save chat, and it stays put.
5. Combat log tab: stays as it was, and its filters are untouched.

## Open questions and risks

- Joining channels: a rejoined channel gets the lowest free number, which may not be its old number. Re-numbering (C_ChatInfo.SwapChatChannelsByChannelIndex) is not done.
- Channels you're in but the profile doesn't list are not left.
- `JoinPermanentChannel` from addon code is assumed allowed on Forever; not yet seen in game.
- Window 1's place and size belong to the Edit Mode layout. The addon moves the frame only, so Edit Mode still shows its own place: moving chat in Edit Mode without pressing Save chat means the next login puts it back. Edit Mode re-applying its layout later in a session (layout switch, entering Edit Mode) can move it back until the next login. Not yet seen in game.
- Changing chat frames from addon code could taint them. It never runs in combat; watch for "action blocked" in game.
- Sim gaps: `C_CombatLog.SetFilteredEventsEnabled` is "missing" in the sim (Blizzard's combat log code, not ours); `GetChannelList()` is empty in the sim, so joining was not exercised.

## Testing

Headless UIForever via `devResources/DibsUI/tools/sim.mjs` with `SIM_PROFILE=~/.cache/dca-uiforever-profile`
(a separate browser profile so DibsUI's sim setup isn't touched). Zip the repo minus `.git`, `docs`, `art`
as `DibsChatAssistant/`. Syntax: `luac5.1 -p *.lua`.
