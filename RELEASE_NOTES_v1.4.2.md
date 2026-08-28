# Winzard v1.4.2 — *the feature that had never once run*

**Date:** 28 August 2026 · **App build:** v7.4 · **24 fixes on top of v1.4.1**

> 🇪🇸 Estas notas [en español](RELEASE_NOTES_v1.4.2_ES.md).

---

## Where this release comes from

v1.4.0 announced a confirmation notice on the first boot: thirty seconds, ENTER to start now, ESC to skip. It is in the README, in the release notes and in three manuals, in both languages.

It had **never been shown. In any version. To anyone.**

Nothing here is a new feature. Almost everything below was written, translated, documented and shipped — and did not reach the screen. It was found by installing Winzard for real, four times, in clean virtual machines, in each language, and reading every line that came out.

---

## 🔴 The first boot

**The translator did not exist while the first boot was running.** Every tweak applied printed a six-line red block — `Tr : The term 'Tr' is not recognized as the name of a cmdlet` — and the tweak's name never printed at all. `Tr` was defined 4,500 lines *after* the unattended block, and in PowerShell a function must exist **when the call executes**, not merely earlier in the file. In the window it worked, because there the definition is passed before anything is clicked. The defect lived only on the path nobody watches.

**The Start menu covered the console, and Windows denied the foreground to everybody.** On both real installs, Windows leaves the Start menu open on top of everything when the desktop is first reached. While it is open, `SetForegroundWindow` returns without error and does nothing. The console asked for the foreground every two seconds for three minutes — ninety times — and Windows silently said no every time. Fixed with `AttachThreadInput` and a single ESC keystroke, sent **only** during the initial wait, before anything is installed: on later phase changes no key is sent, because installers are open by then and a stray ESC could cancel one.

**The countdown now waits until the console is genuinely in front** before it starts counting, with a **180-second cap**. The main use case is leaving a PC to install itself and walking away; waiting forever for someone who is not there would be worse than the defect. Where there is no console at all — a scheduled task, a session with no desktop — it does not wait.

**The console did not say what it was until it had almost finished.** The title bar read `Administrator:` and nothing else while the console was already painting its whole panel — the title was only set at the *end* of the install loop. That is backwards. Somebody who has just installed Windows reaches the desktop, finds a console working on its own on their machine, and the first thing they look at to decide whether to trust it is the title. The minutes when it matters most were exactly the minutes without one.

---

## 🔴 The ISO builder and checker

**The checker finished without saying whether the image was usable.** The two scripts Winzard *writes* — the build engine and the checker — called `L2`, a helper that exists only in the main script and never reaches inside them. With `SilentlyContinue` the error was swallowed and **the line simply did not print**. Six lines were lost, two of them the verdict banners: neither the green *ISO ready to burn* nor — the serious one — the red *do NOT burn until you fix this*. A defective image ended its check saying nothing at all. And in the engine, the **last line** was lost too: `ISO created: <path>`, after twenty-five minutes of work.

**The build could be killed by a step that had gone well.** The engine runs under `$ErrorActionPreference = 'Stop'` and regenerated `autounattend.xml` with `2>&1` on a child PowerShell. In PowerShell 5.1 that redirection turns a program's stderr into PowerShell errors, and under `Stop` the first one aborts everything. Verified: a child that prints a warning to stderr and **exits 0** brought the whole build down at twenty minutes, never reaching the exit-code check written three lines below precisely to decide that.

**The verdict could be green without having looked inside.** Every content check lives inside a loop over the image's editions. If none could be read, the loop never ran, no check executed, and the verdict came out green over an image nobody had opened. Two locks now: a readable edition is mandatory, and a minimum number of checks must actually have run.

**And then the mirror of that defect appeared.** Checking the freshly built English ISO, the verdict came out **red**: *MISSING `C:\WPI\WPI_Moderno.ps1`: nothing would be applied* — 5/8, do not burn. The image was perfect; mounted by hand, everything was inside. The checker's mount folder had been left in a **corrupt DISM mount state** by an earlier run that was interrupted. Windows leaves it that way: the folder looks empty and `Get-WindowsImage -Mounted` does not list it, but DISM refuses to mount there. The mount call checked nothing, so the failure was invisible and the checks below looked at an empty folder.

> There the verdict could come out **green without having looked inside**. Here it came out **red without having managed to look inside**. The second is less dangerous — nobody burns a bad image — but it makes you throw away a good 8 GB image and repeat twenty-five minutes of work, and it teaches you to distrust the checker, which is the opposite of what it is for.

---

## 🟠 Language

**The translation table ignored capitalisation.** It was a plain hashtable, and PowerShell hashtables are case-insensitive: `['APARIENCIA']` and `['Apariencia']` were the same key, the second silently overwriting the first. Three section headers that read in capitals in Spanish came out in lower case in English.

**Spanish text still reaching an English console — twenty-six messages, in two rounds.** The second sixteen appeared only after widening the scan to Spanish **verb endings** (*-ando, -iendo, -ado, -ción*), which cover whole families instead of the words somebody remembered to list. Among them, the exported diagnosis report, in Spanish from top to bottom.

**Spanish file names inside an English install.** The report was `Informe_Primer_Arranque.html` in a folder called `Informes`; now `First_Boot_Report.html` in `Reports`. And on the desktop, next to `Winzard.lnk`, sat **`WPI (carpeta).lnk`** — which no text scan could ever have caught, because it is a file name, not a message. Both shortcut tooltips were untranslated as well.

**`(Tr 'Idioma')` had no dictionary key**, so the ISO summary card showed the row "Idioma" in the English window. `Tr` returns the original without complaining when a key is missing, so there was no symptom other than the word on screen.

**Twenty-nine messages printed the status marker twice** — `[OK  ] [OK] OneDrive uninstalled.` — because the message repeated the marker the helper already adds.

---

## 🟠 Everywhere else

**Winzard lost its settings when its folder had brackets in the name.** In a folder such as `D:\Programs [portable]\Winzard`, `Test-Path` treats brackets as a wildcard and returns false for a file that exists, with no error. You picked a language, it looked saved, and the next launch asked again. Every time. Same for the theme, the window position and the last selection; and the log folder was never created.

**The repair Suite could lose its whole diagnosis in silence.** Its state functions handled `estado.json` with an empty `catch`. If the file got corrupted — a power cut mid-phase, which is exactly when this tool gets used — the Suite carried on with a blank state and the final report said *no problems found* on a machine that had just failed badly.

---

## 🔴 Four defects were in the tests, not the product

The 43 test batteries were audited first, on the grounds that a hollow measuring instrument makes every green result a lie.

- **A quota of five untranslated messages.** The check tolerated five Spanish console messages *by count*, not by name — a slack fund any new message could slip into. Its "this looks like a path" filter accepted **any Spanish sentence without accents**, which is how this codebase writes them.
- **The timer that fixed the covered notice could be set to zero.** The check demanded `= \d+`, and zero is a digit. Setting it to 0 disables the wait entirely, and all 43 batteries stayed green.
- **Two batteries tested a hand-written copy of the product**, with a comment asking whoever changed one to remember to change the other.
- **A brand-new public document was invisible** to the link checker until after it had been published, because the list came from `git ls-files`.

The bench is now **51 batteries** and the project verifier **32 checks**. Every fix in this release has one that fails without it.

---

## An honest note on method

The first sweep for leftover Spanish in the English install **reported zero, and was wrong.** It matched a list of Spanish words written from memory, and `Sistema` and `Fecha` sat on line 13 of the console dump, outside that list.

It was replaced by a sweep that cannot invent anything: it takes the **Spanish half of every translation pair in the source** and looks for it verbatim in the English output. 521 strings in one direction, 1,228 in the other. That is what found the last three. The final English install came back at **zero**.

If a check tells you a number, ask what it was able to look at.

---

## Verified

Four full installs in clean virtual machines — two Spanish, two English — built, booted, installed, and read line by line from the disk afterwards. Final English run: 4/4 apps installed, 0 failed, zero Spanish leaks, zero errors.

- **51 / 51** test batteries
- **32 / 32** project checks
- ISO checker: **8 / 8**, green verdict

**Full changelog:** [CHANGELOG.md](CHANGELOG.md)
