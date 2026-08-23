# Winzard v1.4.0 — *the release the community reviewed*

**Date:** 23 August 2026 · **App build:** v7.4 · **41 changes since v1.3.1**

> 🇪🇸 Estas notas [en español](RELEASE_NOTES_v1.4.0_ES.md).

---

> ⚠️ **This package was re-uploaded on the day of release.**
> Opening a manual printed a red `Split-Path` error in the console, and the *"Open the manuals folder"* button stopped knowing which folder to open. It was introduced by this very release’s fix for paths containing square brackets. Nothing else was affected — not the ISO, not installing, not the tweaks.
>
> It is fixed, and the same version number was kept **because the package had not been downloaded by anyone yet**. If you grabbed it in that first hour, download it again: the hash at the bottom of this page is the current one.

## Where this release comes from

On 18 August Winzard was posted to **r/PowerShell**. The reception was rough: several people pointed at things that were not known here, and some of them stung.

This release is what came out of that. **Eight of the nine points are implemented**, each credited to whoever raised it. And along the way another batch of defects surfaced that nobody had seen — including one that had been live for the entire life of the project without anyone noticing.

There are no new features in the usual sense. **This is a release about the ISO no longer deciding for you**, and about everything that already existed actually working instead of claiming it did.

---

## 💿 The headline: **the ISO no longer decides for you**

Until now, the image Winzard built **took every decision away from you**: it created an account, gave it the password you typed into the wizard, logged in by itself and started installing. Zero keystrokes.

It sounded impressive. But that password travelled **in plain text inside the image**: anyone who opened the ISO could read it. And an image that creates an account with a password baked into it is, quite reasonably, **the thing that makes people distrust someone else's ISO**.

### Now Windows installs the way it always does

Whoever uses the ISO picks **their** language, **their** region, **their** account type and **their** password. Exactly as with an official Microsoft image.

**Nothing of yours is left written inside the image.** The wizard no longer even asks for an account name: it is not that the field is empty — the field is **gone**, because it is not needed.

### And what already worked well is unchanged

**Bloatware is removed before Windows installs.** Not at first boot: it is stripped from the image itself, offline, so **it never reaches the disk at all**.

### On reaching the desktop, it tells you what it is about to do

Things used to **start on their own**. You could not see what was coming and you could not stop it. Now you get this:

```
  Winzard is about to finish setting up this PC:
     - Applications (winget)
     - Settings / tweaks

  Bloatware was already removed during installation.

  Starts on its own in 30 s    ENTER = start now    ESC = not now
```

**The countdown is deliberate:** if you walk away, it finishes by itself — which is what makes this program useful. But if you are sitting there, you decide.

> It stops being *something that happens to you* and becomes *something you see and control*. Which is, underneath, what this whole release is about.

### For people imaging machines in bulk

The zero-keystroke mode **still exists**, but you turn it on by putting `"InstallMode": "Auto"` in the kit's configuration file. That is a technician's job, not a wizard question: offering it as one more option would have turned a settled decision back into a question, and anyone who did not read it carefully would have picked exactly the one that stores a password inside the image.

---

## 🔴 Things that said "all good" without having checked

Winzard makes a point of not giving false OKs. These were giving them.

### The post-update verification **had never run**

The function that warns *"this app reported success but the version did not change"* always returned empty. Because the guard required two non-empty values, the check **never executed once** since it was written.

It surfaced by comparing two different ways of reading the installed version. No audit had caught it.

### "winget: NOT available" was written without checking

In several modes the program **assumed winget was missing** without ever looking, and recorded that in a diagnostic file. A false NO is as dishonest as a false OK.

It now distinguishes three states: **not checked**, available, not available.

### The error-log finder could never find anything

A variable was named the same as a PowerShell internal one, and an empty `catch` turned the resulting failure into *"no logs found"*. **It could never return a result.**

### A search with exactly one result showed nothing

PowerShell unwraps collections on return, and with **a single element it unwraps twice**. What reached the caller was already taken apart.

---

## 🟠 Things that could do real damage

| What happened | Now |
|---|---|
| **Mixing a checking mode with one that changes the machine** applied the changes for real and finished saying *"all good"* with a success exit code | It **rejects the command, does nothing, and exits with an error** |
| **`-Tweaks "a"` applied 86 tweaks out of 86** — a single matching letter was enough | A word fragment must identify something specific, or nothing is applied |
| **The same app was installed twice** if it appeared more than once in the list | Each one installs once, and duplicates are reported |
| **Winzard vanished** when changing theme if a parameter came through empty: a new one opened, died, and the old one closed anyway | It now confirms the new process is alive before closing |
| **`-BuildIsoKit` could overwrite your source Windows ISO** — the wizard prevented it, the windowless path checked nothing | It compares both paths and refuses |
| Paths with **square brackets** in the name reported *"does not exist"* about files that were there — **12 places** | All 12 corrected |
| **Simulation created a real restore point** | It no longer touches anything |
| The **"you need to reboot" notice never appeared in English**: it was decided by looking for a Spanish word inside an already-translated message | It is decided by the exit code |

---

## 🛡️ Security

### A catalogue from elsewhere could alter the install command

Each program's identifier ends up **inside the command** handed to winget, between quotes. **It was never validated anywhere.** An identifier containing a quote escapes them, and whatever follows becomes extra options.

In plain terms: whoever controlled the catalogue chose not just **what** got installed — they could change **how** it was installed.

Both paths now validate the format (local file and remote catalogue), and the remote one is **rejected outright** if any entry looks suspicious.

### And the notice stopped promising what it had not checked

It used to say *"Remote catalogue **VALID**: N apps"*. All that had been checked was the shape of the file.

It now states whose catalogue you are trusting, what was actually verified, and **says in plain words that nobody has confirmed those entries install what their names claim**. A copy of the previous catalogue is kept as well.

### Two functions had the same name

There were two dialog windows with the same name and incompatible parameters. PowerShell keeps the last one, so part of the program was calling something that no longer existed — inside an empty `catch` that hid it.

It was invisible today. **The day that notice was re-enabled, nothing would have appeared.**

---

## 🗣️ What the community asked for

Named, because credit is due:

| Who | What they asked for |
|---|---|
| **BlackV** | Use `-WhatIf` and `-Confirm`, the PowerShell standard, instead of a home-made mode |
| **BlackV** | Use the official winget module instead of parsing text |
| **MonkeyNin** | Use the logs winget **already produces** |
| **MonkeyNin** | One log **per application**, so you know which one failed when several run at once |
| **MechaCola** | Release memory when finished, not on the next pass |
| **JSChronicles** | Stop leading with *"17 phases"*: the number describes a file layout, it does not measure anything |
| **Veriosity** | Drop the acronyms — *"you're creating an unnecessary barrier to understanding what you're sharing"* |
| **ninmonkey** *(Jake Bolton)* | Two emoji that **do not render on Windows 10**, which is precisely this program's audience. He also sent the project's first pull request |

**`-DryRun` still works**, marked as deprecated: there are scripts and scheduled tasks relying on it.

### What has **not** been done, and why

**zeroOn3** proposed moving the bulk to PowerShell 7 and leaving only what is strictly necessary on 5.1. It is a good idea and **it is pending**: it depends on splitting the program into modules, which is a major change and not for now.

---

## 🔧 Documentation

- **Acronyms removed** from the manuals, `SECURITY.md`, `docs/` and the changelog. Where they are needed, they are explained on first use
- **`Get-Help` now describes all 16 parameters**, in both languages. It described none before
- **15 broken links** in the manual index, in both languages
- References to the project's old name corrected — it appeared **20 times**

---

## ✅ How all of this was checked

This is the part I am proudest of, and the part that was most needed.

| | v1.3.1 | v1.4.0 |
|---|---|---|
| **Automated checks** | 28 | **31** |
| **Test batteries** | *did not exist* | **27** |

The tests **do not touch the system**: they do not run winget, install anything, or write to the registry. They extract the real function from the program and exercise it in isolation. One command runs them all.

### And the new checks earned their keep

- The one on confirmation prompts **found nine warnings that had been Spanish-only since day one**, while the verifier was reporting *"28 of 28 correct"*
- The one on the hash manifest **caught that the file was 29 commits out of date** — `SECURITY.md` tells people to verify against it, so verification would have failed and looked like tampering
- And while building the package the same defect appeared **one layer deeper**: the freshly-corrected manifest only matched on the machine where it was written. Anyone else — cloning the repository or extracting the zip — got a different hash for the same file, because git converts line endings on delivery. **It would have failed for 100 % of the people who verified.** It surfaced by cloning the project into another folder; the verifier still said 30/30 because it was comparing the file against itself. There is now a check that catches it

> All of them are the same lesson: **the number was measuring the verifier, not the product.**

---

## ⚠️ What is still untested

Said plainly, because keeping quiet about it would be exactly the false OK this release exists to remove:

- Installing programs **for real**, end to end
- Building a Windows image and **booting it**
- Reboot exit codes against a real installer
- The window **seen in English**

**All of that needs a dedicated test machine.** What is verified, is verified in isolation: the logic, not the final effect on a real Windows.

---

## 📥 Verifying your download

```powershell
Get-FileHash .\WPI_Moderno.ps1 -Algorithm SHA256
```

Compare against `HASHES.sha256`. **That file is now regenerated automatically**, and two checks fail if it lies: one if it goes stale, and one if the bytes on disk are not the bytes shipped — precisely because both cases were discovered in this release.

And to check the whole package before extracting it:

```powershell
Get-FileHash .\Winzard_v1.4.0.zip -Algorithm SHA256
```

The package hash is **at the bottom of this release page**, not inside `HASHES.sha256`.

> That is not an oversight: `HASHES.sha256` **travels inside the zip**, so it cannot describe the package that contains it. Any value written there would change the zip and stop being true the same instant. Which is why that file only lists what can genuinely be verified once extracted.

---

## Thanks

To **BlackV, MonkeyNin, MechaCola, JSChronicles, Veriosity and zeroOn3**, from r/PowerShell.

And to **ninmonkey (Jake Bolton)**, who besides criticising went and downloaded the project, sent a fix, and reported a defect you can only see by opening it on Windows 10.

> The thread was rough. **Nine real improvements came out of it**, and three more defects turned up while implementing them. This release would not exist without that criticism.
