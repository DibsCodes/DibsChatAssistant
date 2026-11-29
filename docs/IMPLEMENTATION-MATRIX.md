# Dibs Chat Assistant implementation matrix

Read this and `REQUIREMENTS.md` first when picking Dibs Chat Assistant back up.

- Owner: Claude, with the user testing in game
- Updated: 2026-11-28

## Resume checkpoint

0.1.0 first draft, built 2026-11-28 and checked in the UIForever sim (headless). Not yet tested in game.
Next: the user tests in game (see "Game checks"), then fix what they find.

## Where things are

Paths are relative to the WoW install, `~/Games/Battlenet_Games/World of Warcraft`.

| What | Where |
|---|---|
| Repo (also the installed addon, through a link) | `devResources/DibsChatAssistant` ← `_forever_/Interface/AddOns/DibsChatAssistant` (relative symlink) |
| GitHub | github.com/DibsCodes/DibsChatAssistant (public), branch `main` |
| CurseForge | none yet. When made: add `## X-Curse-Project-ID` to the TOC, set the project's source URL, then tag `vX.Y.Z-beta` (tag first, main 90 s later, as for the DibsUI suite) |
| Saved settings | `DibsChatAssistantDB` (account: profiles, options), `DibsChatAssistantCharDB` (character: chosen profile) |
| Icon | Source `art/AddonIcon-source.png` (1254 px, black background); game copy `Media/AddonIcon.tga` (64 px, background flood-filled transparent at 2% fuzz, trimmed, padded square) |

## Files (TOC load order)

| File | Does |
|---|---|
| `Core.lua` | Namespace (`_G.DibsChatAssistant`), saved variables, profile create/update/rename/delete, events |
| `Snapshot.lua` | Reads the chat now (`Capture`), helpers per window, `Describe` text for the window |
| `Apply.lua` | `Apply(profile, {dry, channelsOnly})`, `Run` (combat wait, later passes, chat report), login trigger |
| `UI.lua` | The /dca window, popups, Options > AddOns page, slash commands |

## Implementation coverage

| Row | REQ IDs | Status | Checks |
|---|---|---|---|
| IMP-01 | 006 | sim-checked | Capture then CountDifferences = 0; docked tab places, floating point/size, messages and channels recorded |
| IMP-02 | 008, 009 | sim-checked | Closed a window, renamed one, opened an extra, changed window 1's channels/messages: 14 differences, `/dca apply` → 0 |
| IMP-03 | 007, 010, 011 | sim-checked (login) | The sim's reload fires as a login: profile applied, "Fixed your chat… (8 changes)" |
| IMP-04 | 001–005 | sim-checked | Window, dropdown, buttons, status line, preview |
| IMP-05 | 012 | sim-checked | Options > AddOns page with icon |

## Game checks (for the user)

1. Set chat up, `/dca` → New. Log out and back in: no chat line (nothing to fix).
2. Close a tab, rename one, drag a tab out to float, leave a custom channel. Log out and in: all set back, and one "Fixed your chat" line.
3. A second character: pick the same profile, log in, see its chat match.
4. Combat log tab: stays as it was, and its filters are untouched.

## Open questions and risks

- Joining channels: a rejoined channel gets the lowest free number, which may not be its old number. Re-numbering (C_ChatInfo.SwapChatChannelsByChannelIndex) is not done.
- Channels you're in but the profile doesn't list are not left.
- `JoinPermanentChannel` from addon code is assumed allowed on Forever; not yet seen in game.
- Window 1's position is the game's (Edit Mode); only floating windows 2–10 are placed.
- Changing chat frames from addon code could taint them. It never runs in combat; watch for "action blocked" in game.
- Sim gaps: `C_CombatLog.SetFilteredEventsEnabled` is "missing" in the sim (Blizzard's combat log code, not ours); `GetChannelList()` is empty in the sim, so joining was not exercised.

## Testing

Headless UIForever via `devResources/DibsUI/tools/sim.mjs` with `SIM_PROFILE=~/.cache/dca-uiforever-profile`
(a separate browser profile so DibsUI's sim setup isn't touched). Zip the repo minus `.git`, `docs`, `art`
as `DibsChatAssistant/`. Syntax: `luac5.1 -p *.lua`.
