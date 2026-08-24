# Winzard v1.4.1 — *the first real install*

**Date:** 24 August 2026 · **App build:** v7.4 · **9 fixes on top of v1.4.0**

> 🇪🇸 Estas notas [en español](RELEASE_NOTES_v1.4.1_ES.md).

---

## Where this release comes from

v1.4.0 shipped with a section that said, plainly, what had **not** been tested: installing for real, building an image and booting it, the window seen in English. Keeping quiet about that would have been the same false OK the release existed to remove.

That test has now happened. **Twice, end to end**, in VirtualBox: a Spanish image and an English one — built, booted, installed, and watched screen by screen.

**Nine defects came out of it.** Every one had survived every static check, because every one only exists while a real machine is running.

There are no new features here. This is the difference between *verified* and *seen working*.

---

## 🔴 The ISO promised things it did not do

### Editing `kit-config.json` never reached the image

The kit ships two files describing the same image: `kit-config.json` (readable, editable) and `autounattend.xml` (the one Windows obeys).

The engine only **copied** the XML, frozen at the moment the kit was generated. It never regenerated it. Six fields live only inside that XML:

`TweakNames` · `InstallApps` · `InstallMode` · `Locale` · `BypassW11` · the account

Editing them in the JSON produced **no error and no effect**.

**Measured:** with `InstallApps` set to `true`, the generated first-logon command still read

```
-Tweaks "C:\WPI\preset_tweaks.txt" -FirstBoot
```

No `-Preset`. **Not a single app would have been installed** — and you would have found out looking at an empty desktop.

**And the worst case was published.** The v1.4.0 notes tell the technician imaging machines in bulk to enable the zero-keystroke mode by putting `"InstallMode": "Auto"` in that file. **That instruction did not work.** They would have shipped an image that asks for a keyboard exactly where it promised not to.

Fixed: the engine now regenerates the answer file from the configuration, using the same function the wizard uses — not a copy, because two copies drift — and **stops** if it cannot.

### An English image ran entirely in Spanish

Two separate causes, and fixing only one would have fixed nothing.

**First:** 139 console messages never entered the dictionary. They went straight to the screen, hardcoded. The verifier confirmed all **1434** dictionary strings were translated, and they were. It was measuring the dictionary, not the screen.

**Second:** the language was decided in two different places, and **both ran too late**. By the time they executed, `Resolve-Winget` had already printed half a screen. Translating without fixing this would have changed nothing: the newly translated strings would still have come out in Spanish, because when they printed nobody had decided the language yet.

Fixed: **126 messages translated**, the language decided **once**, right next to the translator itself, and a new check that refuses any untranslated console text below that line.

> The first version of that check said *"zero pending"* while a real install was still showing half the console in Spanish. It only knew how to find plain literals — and **77 messages were built with formatting**, inside parentheses. The check now looks for both. Same lesson as always here: it was measuring what it knew how to look at, not what the user sees.

Five remain untranslated **on purpose**: they print before the program can know which language you want. Translating them would mean reordering the file's startup, and the risk is larger than the benefit.

---

## 🟠 Things you only see on a real desktop

| What happened | Now |
|---|---|
| **The desktop ended up with six duplicated icons.** Three places wrote to the user's Desktop *and* the Public Desktop "as a backup" — and Windows merges the two. Everything appeared twice, right after the program announced *"clean desktop"* | Writes to one, falling back to the other only if the first is unusable |
| **An English image carried the Spanish repair suite.** The folder was chosen by the language of *whoever builds*, not the language *of the image*. Someone would have opened it exactly when their PC is broken | Chosen by the image's own language |
| **`kit-config.json` advertised an account that is never created.** It kept writing `"AccountName": "Usuario"` in Normal mode, where you create your own account | Written empty in Normal mode; kept in Auto, where it is still needed |
| **"Could not detect editions" never said why.** An empty `catch` turned missing administrator rights, an already-mounted ISO and a non-Windows file into the same unhelpful sentence | Reports the reason, reuses an already-mounted image, and waits properly for the drive letter |
| **Opening a manual printed a red error.** Introduced by v1.4.0's own square-brackets fix | Corrected, plus a check that sweeps every cmdlet call for impossible parameter combinations |
| **The windowless kit could only be built in Spanish** | New `-IsoLocale` parameter, validated |

---

## 🆕 New: a warning when the language is not in the source ISO

Asking for `en-US` on a Spanish ISO makes Windows show the language and keyboard pages that should have been answered. The rest of the unattended install still works — it is two screens, not a disaster.

But nobody said so. You found out after twenty minutes building and twenty installing. The builder now tells you **while it builds**, and lists which languages the image actually contains.

---

## ✅ How this was checked

| | v1.4.0 | v1.4.1 |
|---|---|---|
| Automated checks | 31 | **31** |
| Test batteries | 26 | **35** |
| **Full installs performed** | **0** | **2** |

Nine new test batteries, each written from a defect that had just escaped every existing check.

---

## 🚨 If you test an image in VirtualBox, read this

**The advice in the previous guides was backwards.** They said *"if the VM's CPU is high, that is normal, wait."*

Measured across both installs: the **hung** machine sat at **two cores pegged at 100 % for an hour**. Following that advice means waiting forever.

What actually tells you apart:

| | Working | Hung |
|---|---|---|
| CPU | high | **high too** |
| **Disk writes** | grows | **zero** |

**The confirmed fix:** power the machine off completely (forced power off, not "save state") and start it again. It resumes where it was — in the real test, from 0 MB written to 21 MB in a minute, continuing from *"Installing 94 %"*.

This is a [known VirtualBox 7.2.x bug with Windows 11 24H2/25H2](https://forums.virtualbox.org/viewtopic.php?t=113950), not a Winzard defect. But it is the first thing anyone testing an image will hit, and **it recurs on every guest restart**.

The guides now carry this, along with three more real problems and the exact command to measure disk activity.

---

## ⚠️ What is still untested

**Windows 10**, in either language. Both runs behind this release were Windows 11 25H2.

---

## 📥 Verifying your download

```powershell
Get-FileHash .\WPI_Moderno.ps1 -Algorithm SHA256
```

Compare against `HASHES.sha256`. The package hash is at the bottom of this release page, not inside that file — it travels inside the zip and cannot describe the package that contains it.
