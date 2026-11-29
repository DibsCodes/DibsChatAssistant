# Dibs Chat Assistant requirements

Asked for on 2026-11-28. Client: WoW Forever (Interface 16001). Standalone, no dependencies.

## The ask

A simple addon with a window where you save profiles of your chat windows and the channels they hold. With a
profile chosen, the addon checks your chat windows at login and sets them to match: how many windows there
are, which are open, and what each one listens to. `/dca` opens the window.

## Decisions (user, 2026-11-28)

| ID | Decision |
|---|---|
| D-1 | Standalone addon with its own window and SavedVariables, not a DibsUI-Options module |
| D-2 | Profiles are account-wide; each character picks its own profile (or none) |
| D-3 | "Channels" means both numbered channels (General, Trade, custom) and message types (Say, Guild, Loot…). Channels you were in but have left are joined again |
| D-4 | A profile also keeps window names, docked/floating, and the position and size of floating windows. Not font size or colours |
| D-5 | The icon is the user's "Movable Chat Window Icon.png" (source in `art/`), shown in the AddOns list, the Options > AddOns page and the window title |

## Requirements

| ID | Requirement |
|---|---|
| REQ-001 | `/dca` toggles the window; `/dca apply` applies the character's profile now; `/dca help` |
| REQ-002 | New: save the chat as it is now into a new named profile, and choose it for this character |
| REQ-003 | Save chat (overwrite), Rename, Delete the chosen profile, with confirmation popups |
| REQ-004 | A dropdown picks this character's profile, including "None" (chat left alone) |
| REQ-005 | The window shows what the profile holds and whether the chat matches it now (count of differences) |
| REQ-006 | A profile records, for windows 1–MaxChatWindows: open or closed, name, tab-row place or floating, floating position and size, message groups, channels; plus the joined channel list in number order |
| REQ-007 | At login (and after /reload when that option is on) the profile is applied about 3 s after PLAYER_ENTERING_WORLD; later passes at +3 s and +8 s add channels that were still joining |
| REQ-008 | Applying opens/closes windows (the combat log and voice windows are hidden, not closed), renames, re-orders the tab row, docks/undocks, places floating windows, and adds/removes message groups and channels. The combat log's filters are never touched |
| REQ-009 | Missing custom channels are joined with JoinPermanentChannel. Zone/server channels (General, Trade, LocalDefense…) and community streams are never joined by hand |
| REQ-010 | Nothing is applied in combat; it waits for PLAYER_REGEN_ENABLED |
| REQ-011 | Optional chat line when something was fixed (on by default) |
| REQ-012 | Options > AddOns page with the icon, a short description and an Open button |
