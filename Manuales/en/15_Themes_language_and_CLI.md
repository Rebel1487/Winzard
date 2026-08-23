# 15 · Themes, language, guides and command line

## Themes
Three complete themes: **Dark**, **Light** and **Blue (Chris Titus)**. Switch them from the sidebar's top dropdown (or from the Summary); they apply on app restart. The setting is stored in `wpi_settings.json`.

## Language
Winzard is **fully bilingual**: Spanish and English, at parity in every text, tooltip and message. Change the language in the sidebar dropdown; the setting is saved and the interface reloads in the chosen language on relaunch.

## Guides (mini-tutorials)
The **Guides** panel ships step-by-step mini-tutorials for apps that need them (emulators like RetroArch, PCSX2, RPCS3, Dolphin…): BIOS, cores, controllers. The catalog flags which apps have a guide. You can add your own via `guias.json`.

## Remembered settings
`wpi_settings.json` (next to the WPI) stores theme, language, your Gaming pause list, associated games, notification muting and the last selection. Delete it to start fresh.

## Command line (CLI)
Winzard also works without the UI, for automation:
| Parameter | What it does |
|---|---|
| `-Tweaks` | Applies tweaks from the console. |
| `-Debloat` | Runs debloat from the console. |
| `-Preset path.txt` | Installs a list of apps (one winget ID per line). |
| `-Update all\|recommended` | Updates apps from the console. |
| `-Profile path.json` | Applies a full master profile (apps+tweaks+debloat+update). |
| `-WhatIf` | **Shows you the plan and touches nothing.** PowerShell's standard mechanism. Always start here. |
| `-Confirm` | Asks before every step that changes something. |
| `-DryRun` | Same as `-WhatIf`. Kept for compatibility with older scripts; use `-WhatIf` in new ones. |
| `-FirstBoot` | First-boot mode for a freshly installed machine: on top of what you ask for, it removes OneDrive, disables startup entries, creates a restore point, writes a report and **reboots** when done. It needs something to do (`-Preset`, `-Tweaks`…): on its own it opens the window. |
| `-NoReboot` | Prevents the final reboot of `-FirstBoot`. Without `-FirstBoot` it does nothing. |
| `-BuildIsoKit` | Builds the ISO kit without opening the window. It comes out **neutral** (no tweaks, no debloat) unless you add `-IsoTweaksAll` and/or `-IsoDebloatAll`. |
| `-IsoPath path.iso` | The original Windows ISO used as the base. It is not modified. |
| `-IsoOutDir folder` | Where the kit and the final ISO are left. Needs several GB free. |
| `-IsoName name.iso` | Name of the resulting ISO. Defaults to `WPI_Custom.iso`. |
| `-EmitAutounattend` | Regenerates a kit’s `autounattend.xml` from its `kit-config.json`. The kit’s own engine calls it while building, so that **editing `kit-config.json` actually reaches the image**. Requires `-IsoKitDir`. |
| `-IsoKitDir folder` | The kit folder (the one holding `kit-config.json`) that `-EmitAutounattend` works on. |
| `-IsoLocale xx-XX` | Language the image built with `-BuildIsoKit` will carry (for example `en-US`). Defaults to `es-ES`. **Without it the windowless kit always came out in Spanish.** |
| `-ExportCatalog` | Exports the tweak catalog to `logs\` (Markdown + JSON). Read-only. |
| `-SelfTestGui` | Interface self-test (for verification). Applies nothing. |

Example: `powershell -File WPI_Moderno.ps1 -Profile my_profile.json -WhatIf`

> **The complete list, explained one by one and in both languages**, is inside the program itself:
> `Get-Help .\WPI_Moderno.ps1 -Full`

> ✅ **The special modes can no longer be mixed with the parameters that apply changes.** If you combine `-SelfTestGui`, `-ExportCatalog`, `-BuildIsoKit` or `-EmitAutounattend` with `-Preset`, `-Tweaks`, `-Debloat`, `-Update` or `-Profile`, the program **rejects the command, does nothing, and exits with an error**. Previously the changes were applied and the special mode was silently dropped: `-SelfTestGui -Debloat all` removed the bloatware for real and finished reporting success. Fixed in v1.4.0.

> ⚠️ **`-Confirm` does not cover everything `-WhatIf` covers.** It asks about tweaks, debloat, apps and profiles, but there are five `-FirstBoot` side effects it does **not** currently ask about: removing OneDrive, user-registry writes, the restore point, the desktop shortcuts and a scheduled task. `-WhatIf` does cover all of them.

Fine details for automation: the unattended console **respects the language saved** in `wpi_settings.json` (ES or EN messages), and when it finishes it **won't sit waiting for an Enter** if you launch it from a script (it only asks for Enter in an interactive console).

## Practical examples (automation)
- **"See what my profile would do without touching anything"**: `powershell -File WPI_Moderno.ps1 -Profile my_profile.json -DryRun` → full plan with the DRY-RUN MODE banner, zero changes.
- **"Install my app list on a new PC, no windows"**: `powershell -File WPI_Moderno.ps1 -Preset my_apps.txt -NoReboot` (elevated). Progress bar, anti-hang watchdog and an honest summary.
- **"Build the ISO kit from a script"**: `powershell -File WPI_Moderno.ps1 -BuildIsoKit -IsoPath "D:\isos\Win11.iso" -IsoOutDir "D:\out"` — add `-IsoTweaksAll -IsoDebloatAll` for the full package.
- **"Update the home PCs every Sunday"**: a scheduled task running `-Update recommended`; the console respects your language and never sits waiting for an Enter.

## Other pieces
- **Self-elevation**: Winzard asks for administrator rights at startup (it needs them to apply system settings); this is its standard mechanism.
- **Single instance**: if a Winzard is already open, the second one tells you and won't duplicate.
