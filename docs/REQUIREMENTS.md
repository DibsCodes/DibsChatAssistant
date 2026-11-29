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
| D-7 | (2026-11-28) Modern Forever look: flat panel, the user's chat icon (not the Dibs D) in a round portrait like the character pane |
| D-8 | (2026-11-28) Portrait centred on the gold (front) chat window; cropping the rest is fine. Popup on leaving Edit Mode when the main window differs from the profile |
| D-6 | (2026-11-28, later) The main chat window's position and size are saved and set at login too. They live in the Edit Mode layout; the addon moves the frame and leaves the layout alone |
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
| REQ-013 | The main window (ChatFrame1): position (nearest corner + screen fractions) and size are captured from the frame and set at login/Apply with `SetPointBase`/`ClearAllPointsBase` (Edit Mode's unwrapped originals), never while Edit Mode is open; re-set if `EDIT_MODE_LAYOUTS_UPDATED` fires within 20 s of login |
| REQ-014 | When Edit Mode closes (EventRegistry `EditMode.Exit`, checked 0.5 s later) and the main window's place or size differs from the chosen profile, a popup offers Update profile (saves only the main window's place and size), Put it back, and Not now. Escape changes nothing (`selectCallbackByIndex`, no OnCancel) |
| REQ-015 | Minimap button (the chat icon, cut round): click opens the window, drag moves it around the minimap edge (square minimaps too), tooltip names the profile. "Show minimap button" switch in the window's Options; default shown, at 190° (clear of DibsUI-Options' 225°) |
| REQ-012 | Options > AddOns page with the icon, a short description and an Open button |
