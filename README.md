# Whisper Tab Reply

<img src="curseforge/logo.png" alt="Whisper Tab Reply project logo" width="96" height="96">

Whisper Tab Reply sends replies to the player in the **WoW Forever** whisper tab you have selected. If you're quoting an enchant to one customer when another whispers you, press **R** in the first customer's tab to finish the quote.

## Install

1. Download the `WhisperTabReply-<version>.zip` asset from the [latest release](https://github.com/redthepro/whisper-tab-reply/releases/latest).
2. Extract it into `World of Warcraft/_forever_/Interface/AddOns/`. The installed file should be `AddOns/ActiveWhisperTab/ActiveWhisperTab.toc`.
3. Enable **Whisper Tab Reply** at character selection. If you added the folder while the game was open, relaunch WoW.

If your whispers all appear in one chat window, set **Whisper Mode** to **New Tab** or **Both** in the game's social settings. The addon uses Blizzard's per-person whisper tabs and works with the Classic and IM chat styles.

## Use

- Select a character or Battle.net whisper tab, then press **Enter**, **Reply** (normally **R**), or type `/r`. The input header shows the recipient. Character whispers keep the full realm name.
- Switch tabs while composing to park a draft. Return to the original tab and press **Enter** to resume it. Drafts last for the current session and clear when you close their tab.
- Use `/w OtherPlayer` or `/g` for an explicitly addressed message. On General and Trade tabs, Reply follows the game's usual behavior.
- If WoW makes the tab's recipient unavailable, the addon closes the implicit reply. You can click a player name or use `/w Name` to address the message yourself.

## Development

Targets WoW Forever **1.60.1** (Interface **16001**). The Lua 5.1 tests simulate overlapping whispers, cross-realm names, Battle.net replies, draft restoration, linked enchants and unavailable recipients in both chat styles.

```sh
uv run --with "lupa>=2.6,<3" python tests/run.py
python scripts/package.py
```

The build writes the installable ZIP to `dist/`. Whisper Tab Reply is distributed under the [MIT license](LICENSE).
