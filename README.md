# Dibs Chat Assistant

Save your chat windows as profiles for World of Warcraft: Forever, and have them set back the same way every time you log in.

This addon is in early development.

## What it does

- **Profiles of your chat windows.** A profile remembers:
  - which chat windows are open
  - each window's name
  - whether it's a tab in the main chat or floats on its own (and, for floating windows, where it sits and how big it is)
  - where the main chat window sits and how big it is. If it isn't where the profile has it when you leave Edit Mode, a popup asks whether to update the profile or put it back
  - the channels (General, Trade, your own channels) and message types (Say, Guild, Loot, Experience…) each window shows
  - the channels you were in
- **One profile per character.** Profiles are shared by every character on your account. Each character picks which one it uses, or none.
- **Checked at login.** A few seconds after you log in, the addon compares your chat with the character's profile and fixes anything that's different. It joins custom channels you had left, but leaves zone channels like Trade to the game. You can have it check after `/reload` too.

## Using it

- `/dca` opens the window. Set your chat up how you like it, press **New**, and name the profile.
- **Save chat** saves your chat as it is now into the chosen profile. **Apply now** (or `/dca apply`) sets your chat to match the profile straight away.
- You can also open it with the minimap button (drag it to move it; turn it off in the window's Options), or from Options > AddOns > Dibs Chat Assistant.

## Install

Copy the `DibsChatAssistant` folder into `World of Warcraft/_forever_/Interface/AddOns/`.

## License

MIT
