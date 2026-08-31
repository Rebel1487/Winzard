# Changelog

All notable changes to **Winzard** are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)
and the project uses [Semantic Versioning](https://semver.org/).

---

## [1.4.3] — 2026-08-30  *(app build v7.4)*

An external, block-by-block audit of the whole codebase. Every finding below
was **verified against the code before anything was touched**; the ones that
turned out to be noise were discarded, not fixed.

### Fixed — the ISO wizard could not be finished

The account step **blocked itself**. Since v1.4.0 the wizard no longer asks for
an account — step 7 deliberately blanks it so nothing of yours is written into
the image. But the check for that same step was left over from the previous
version and still demanded the name **not** be empty.

Next does `Save-IsoStep` and then `Test-IsoStep`. The save blanked the name and
the check, two lines later, rejected it for being blank. In Normal mode — the
default — **you could never get past step 7**: no summary, no create button.

It survived the v1.4.2 testing because the ISOs were built with the `.bat`
files, which go through the command line and never touch the wizard.

### Fixed — removing OneDrive could delete your documents

`%UserProfile%\OneDrive` is not installer leftovers: it is your synced folder.
It was deleted recursively, exactly like the two that really are program
leftovers. It is now only removed **if it is empty**; if there is anything
inside, you are told, in both languages, and it stays.

And the trigger was wrong too: any token that **contained** `onedrive` started
the cleanup, so `notonedrive` — which says the opposite — uninstalled and
deleted. It is now an exact match. For something that deletes, resembling is
not enough.

### Fixed — three checks that could not fail

- `t_consola_traducida.ps1` had **six real U+0008 control characters** where
  `` was meant. The second pass — the one added precisely because the first
  let compound `-f` texts through — matched nothing at all. Fixing it surfaced
  **four genuinely untranslated messages**, now translated.
- `t_duplicados.ps1` checked `100 * $total / $total`. A number divided by
  itself is always 100. It now checks what actually matters: that the total is
  counted **after** duplicates are removed, which was the original bug.
- `t_resumen_iso_completo.ps1` ended its condition in `-or $idxResumen -gt 0`.
  `-and` binds tighter than `-or`, so everything before it was void. It now
  uses the syntax tree to check the real guarantee: building an ISO requires
  pressing a button.

### Fixed — the test harness passed batteries that crashed halfway

Zero cases was already treated as failure. The middle case was not: a battery
that broke partway reported **"10 of 10 correct"** having written twelve. Found
while writing a new battery that did exactly that. `Resumen` now takes how many
cases were written.

### Fixed — silent security downgrade on Discord

Winzard rewrote Discord's shortcuts to launch it with `--no-sandbox`, disabling
its process isolation. It was **documented nowhere** and the user was never
told, and it wiped out any arguments they had set themselves. In the deferred
retry script the block sat **outside** the ID loop, so installing anything else
could touch an already-installed Discord nobody asked it to touch. Removed.

### Fixed — smaller, but real

- Typing `[` in the search box **threw an exception** and broke the filter; `*`
  and `?` widened the search instead of being searched for. User text is now
  escaped.
- Six places in Tweaks — presets, personas, "None", recommended, load profile —
  refreshed the **Apps** counter instead of their own.
- Loading a Tweaks profile ticked the boxes and **then** ran detection, which
  unticked exactly the pending tweaks the profile wanted to apply, while the
  message still reported how many it had ticked.
- Applying the IPv6 tweak twice **destroyed the original backup**, so undo
  returned the tweak's own value instead of yours.
- "Continue without drivers" let you through but left injection **on**: the
  summary kept promising drivers from a folder we already knew was empty.
- The remote catalog overwrote the current one **even when the backup failed**,
  silently. Without a backup there is no way back, so now it stops.
- The Ultimate Performance plan created a new duplicate on **every** apply and
  never deleted it, and undo forced Balanced regardless of what you came from.
  It now remembers your previous plan, reuses the one it made, and deletes it.
- The disk-wiping ISO warning was **Spanish-only, including in English kits**.
  It is the most important notice this project produces. Now bilingual.

### Fixed — found by using it (30/08)

The ISO wizard reached the summary for the first time, and the build then
failed on a path that existed:

- **A folder with an `ñ` broke the ISO build.** `kit-config.json` is written as
  UTF-8 without BOM and was read back **without saying so**, so Windows
  PowerShell 5.1 used the system ANSI code page and split every non-ASCII
  character in two. `...\ido español\` arrived with the `ñ` split into two characters, and the
  engine reported *"source ISO not found"* about a file that was right there.
  Fixed here and in **nine other JSON reads** with the same oversight.
- **Saving a Tweaks profile did not save your selection.** It saved what each
  tweak's *detector* said — whether it was already applied on that machine —
  and loading only ticked the ones marked `applied`. So: tick ten tweaks you
  have not applied yet, save, restart, load, and **nothing happens**. The
  profile now records your ticks as well; profiles in the old format still
  load exactly as before.
- **The English wizard proposed a Spanish image.** The locale was hard-wired to
  `es-ES` regardless of the interface language. It now follows the window, and
  an empty field falls back to the matching locale instead of always Spanish.

### Changed — the version on screen matches the release

The internal engine number was `7.4` and it showed in three visible places per
language: the launcher banner, the window title and the sidebar. Meanwhile
GitHub said `v1.4.2`. Anyone reading *"Winzard v7.4"* had no way to tell which
release they were on. All six now read **v1.4.3**, from a single line.

### Changed — "17 phases" is gone

*Repair in 17 phases* was a claim that sounded made up. Replaced everywhere it
was a selling point — GitHub description, both READMEs, manuals, program text,
promotional drafts — with **deep repair** / **reparación profunda**. The
documentation that lists the phases keeps the table; it just no longer leads
with the number. Historical changelog entries and old release notes are left
untouched: they are a record of what was said at the time.

### Fixed — the project verifier was grading Microsoft's files

The ISO builder mounts the source image under `ISO\_work\`, and the verifier
walked into it: `credits.txt` from Windows itself was being reported as
mojibake, and generated kit copies as having wrong line endings. Those paths
are now excluded, and `ISO/_work/` is gitignored — it reaches several GB.

### Changed — three promises that were bigger than the behaviour

- DNS tweaks said "reversible". Undo returns the adapter to **DHCP**; it does
  not restore a fixed DNS you had set. Now it says so.
- Disabling folder-type discovery **deletes** saved views and grouping, and
  reverting does not bring them back. Now it says so.
- Reverting the services tweak applies **typical** Windows startup values, not
  necessarily the ones your machine had. Now it says so.

---

## [1.4.2] — 2026-08-28  *(app build v7.4)*

The release that found **the advertised feature had never once run** — and then found that fixing it once was not enough.

v1.4.0 announced a confirmation notice on the first boot — thirty seconds, ENTER to start now, ESC to skip. It is in the README, in the release notes and in three manuals, in both languages. It had **never been shown. In any version. To anyone.**

Nothing here is a new feature. Almost everything below was written, translated, documented and shipped — and did not reach the screen.

### Fixed — found by installing for real, in English (27/08)

- 🔴 **The translator did not exist during the first boot.** Every tweak applied printed a six-line red block — `Tr : The term Tr is not recognized as the name of a cmdlet` — and the tweak's name never printed. `Tr` was defined 4,500 lines *after* the unattended block, and in PowerShell a function must exist **when the call executes**, not merely earlier in the file. The first boot finishes its work long before reaching that point. In the window it worked, because there the definition is passed before anything is clicked — so the defect existed **only on the path nobody watches**. It was introduced by an earlier fix: the one that translated the tweak name at print time.

- 🔴 **Waiting for the console to be visible was not enough: the Start menu covered it.** In both real installs — Spanish and English — Windows leaves the **Start menu open** on top of everything when the desktop is first reached, and it stays until someone clicks. With it open Windows **denies the foreground to everybody**: `SetForegroundWindow` returns without error and does nothing, so the console asked for the foreground every two seconds for three minutes and Windows silently said no, ninety times. Two fixes: `AttachThreadInput`, so the foreground can actually be won, and an ESC keystroke that closes the menu. The ESC is sent **only during the initial wait**, before anything is installed — on phase changes no key is sent at all, because by then installers are open and a stray ESC could cancel one.

- 🔴 **The ISO checker finished without saying whether the image was usable.** The two scripts Winzard *writes* — the engine that builds the image and the checker that validates it — called `L2`, a helper that exists only in the main script and never reaches inside them. With `SilentlyContinue` the "not recognized" error was swallowed and **the whole line simply did not print**. Six lines were lost in the checker, two of them the verdict banners: neither the green *ISO ready to burn* nor — the serious one — the red *do NOT burn until you fix this*. A defective image ended its check saying nothing at all. And in the engine, the **last line**: `ISO created: <path>`, after twenty-five minutes of work. Both shipped checkers had it.

- 🔴 **The ISO build could be killed by a step that had gone well.** The engine runs with `$ErrorActionPreference = 'Stop'` and regenerated `autounattend.xml` with `2>&1` on a child PowerShell. In 5.1 that redirection turns a program's stderr into PowerShell errors, and under `Stop` the first one aborts. Verified: a child that prints a warning to stderr and **exits 0** brought the whole build down — at twenty minutes, never reaching the exit-code check written three lines below precisely to decide that.

- 🟠 **The translation table ignored capitalisation.** It was a plain hashtable, and PowerShell hashtables are case-insensitive: `['APARIENCIA']` and `['Apariencia']` were **the same key**, the second silently overwriting the first. Three section headers that read in CAPS in Spanish came out in lower case in English. The two versions did not look alike.

- 🟠 **Winzard lost its settings when its folder had brackets in the name.** In a folder such as `D:\Programas [portátiles]\Winzard`, `Test-Path` treats brackets as a wildcard and returns false for a file that exists — without any error. You picked a language, it looked saved, and the next launch asked again. Every time. Same for the theme, the window position and the last selection; and the log folder was never created.

- 🟠 **The verdict could be green without having looked inside.** Every content check in the ISO checker lives inside a loop over the image's editions. If none could be read, the loop never ran, no check executed, and the verdict came out green over an image nobody had opened. Two locks now: a readable edition is mandatory, and a minimum number of checks must actually have run.

- 🟠 **The repair Suite could lose its whole diagnosis in silence.** Its state functions handled `estado.json` with an empty `catch`. If the file got corrupted — a power cut mid-phase, which is exactly when this tool gets used — the Suite carried on with a blank state and the final report said *no problems found* on a machine that had just failed badly.

- 🟠 **Spanish text still reaching an English console.** Twenty-six messages, in two rounds. The first ten included *Perfil maestro aplicado* and *ejecutando desinstalador*. The other sixteen appeared only after widening the scan's word list to Spanish **verb endings** — *ando, iendo, ado, ción* — which cover whole families instead of the words somebody remembered to list. Among them, the exported diagnosis report, in Spanish from top to bottom.

- 🟠 **File names in Spanish inside an English install.** The log already came out as `first_boot_*.log`, but the report did not: `Informe_Primer_Arranque.html` and the `<WPI>\Informes` folder. Now `First_Boot_Report.html` and `<WPI>\Reports`.

### Fixed — from the two final virtual-machine tests (28/08)

Both ISOs were installed end to end in clean virtual machines, Spanish and English, and the first-boot log, the HTML report and the full console dump were pulled out of each disk and read.

The first sweep for leftover Spanish in the English install **reported zero** — and was wrong. It matched a list of Spanish words written from memory, and `Sistema` and `Fecha` sat on line 13 of the dump, outside that list. The sweep was replaced by one that cannot invent anything: it takes the **Spanish half of every translation pair in the source** (`L2`, `TrI`, `TrV` and the dictionary) and looks for it verbatim in the English output. 517 strings searched in one direction, 1,228 in the other.

- 🟠 **The desktop shortcut to the WPI folder was named in Spanish.** On an English install the desktop showed `Winzard.lnk` next to `WPI (carpeta).lnk`. No text sweep could ever have caught it: it is a **file name**, not a message. It now goes through the translator, and the other language's variant is removed so the desktop never ends up with two shortcuts to the same folder. Both shortcut tooltips were untranslated as well.

- 🟠 **`(Tr 'Idioma')` had no dictionary key.** The ISO-creation summary card showed the row **"Idioma"** in the English window. There were keys for `'Idioma / cuenta'`, `'Idioma / locale'` and four longer phrases, but none for `'Idioma'` on its own — and `Tr` returns the original without complaining when a key is missing, so there was no symptom other than the word on screen.

- 🟡 **Twenty-nine messages printed the status marker twice.** The `W` helper prints its own marker, so a message that also began with one produced `[OK  ] [OK] OneDrive uninstalled.` Fixed where the helper's type and the embedded marker agree; left alone where the marker is a deliberate list bullet.

- 🟠 **The first-boot console did not say what it was until it had almost finished.** The title bar read `Administrator:` and nothing else while the console was already painting its whole panel — the window title was only set at the *end* of the install loop. That is backwards. Somebody who has just installed Windows reaches the desktop, finds a console working on its own on their machine, and the first thing they look at to decide whether to trust it is the title. The minutes when it matters most were exactly the minutes without one. It is now set before the first line is printed, in the right language.

- 🔴 **The ISO checker called a good image defective.** Checking the freshly built English ISO, the verdict came out **red**: *MISSING `C:\WPI\WPI_Moderno.ps1`: nothing would be applied* — 5/8, do not burn. The image was perfect; mounted by hand, everything was inside. The checker's mount folder had been left in a **corrupt DISM mount state** by an earlier run that was interrupted. Windows leaves it that way: the folder looks empty and `Get-WindowsImage -Mounted` does not list it, but DISM refuses to mount there. The checker runs under `SilentlyContinue` and its `Mount-WindowsImage` call checked nothing, so the mount failure was invisible — the `Test-Path` calls below looked at an empty folder and everything came out "missing". This is the **mirror** of the guard added earlier in this release: there the verdict could come out green without having looked inside; here it came out red without having *managed* to look inside. Less dangerous — nobody burns a bad image — but it makes you throw away a good 8 GB image and repeat twenty-five minutes of work. Corrupt mount points are now cleared first, the mount runs with `-ErrorAction Stop` inside a `try`/`catch`, and a failure says exactly that instead of declaring the contents absent.

- 🟢 **No English leaked into the Spanish install.** The English words visible in the Spanish console are winget's own output and Windows product names (`Game Mode`, `Find My Device`, `Click to Do`), which are left untranslated on purpose.

The dictionary battery only checked strings passed as an **argument to a dialog**. It now also checks every bare `(Tr 'text')` call in the source — the route `'Idioma'` came in through — with a control that plants a keyless call and must catch it.

### Fixed — from auditing the test bench itself

The 43 test batteries were audited before anything else, on the grounds that a hollow measuring instrument makes every green result a lie. Four defects, all in the checks rather than the product:

- 🔴 **A quota of five untranslated messages.** The check tolerated five Spanish console messages *by count*, not by name — a slack fund any new message could slip into. And its "this looks like a path" filter accepted **any Spanish sentence without accents**, which is how this codebase writes them.

- 🔴 **The timer that fixed the covered notice could be set to zero.** The check demanded `= \d+`, and zero is a digit. Setting it to 0 disables the wait entirely, and all 43 batteries stayed green.

- 🔴 **Two batteries tested a hand-written copy of the product**, with a comment asking whoever changed one to remember to change the other. They now extract and run the real code.

- 🟠 **A brand-new public document was invisible** to the emoji check until after it had been published, because the list came from `git ls-files`.

### Earlier in this release

- 🔴 **And once it did display, Windows covered it.** Fixing the countdown was not enough. On Windows 11 25H2, *after* the first sign-in, Windows keeps showing its **own** full-screen pages one after another — "Let's customise your experience", "Use your phone from your PC", the Edge import page. The first-boot console starts **behind all of them**, so the thirty seconds ran out hidden behind Microsoft's screens and the automation began without anyone ever seeing the question. This affects every real install, not just virtual machines. The countdown now waits until the console is genuinely in the foreground before it starts counting — with a **180-second cap**, because the main use case is leaving a PC to install itself and walking away, and waiting forever for someone who is not there would be worse than the defect being fixed. Where there is no console window at all — a scheduled task, a session with no desktop — it does not wait.

- 🔴 **The 30-second first-boot notice was never displayed.** The countdown read a setting named `FirstBootCountdown` that **does not exist** anywhere in the configuration — it was only ever read, never written. In PowerShell `[int]$null` is **zero**, and zero satisfies `>= 0`, so the default of 30 was overwritten with 0 on every single run and the notice was skipped entirely. It took **four complete installations** looking for it on screen before it was found by reading the first-boot log inside the machine: it jumps straight from the plan to `PHASE 1/2`, with no notice in between. Setting it to `0` on purpose — for people imaging machines in bulk — still skips the notice; that is a legitimate choice and the fix does not take it away.

- 🔴 **Both long guides existed only in Spanish.** The "create an ISO" guide (5,778 characters) and the "test it in a virtual machine" guide (5,351) are shown by the program's own window and copied into every kit. They came out in Spanish for everyone — including inside an image built with `-IsoLocale en-US`. And the virtual-machine one is the guide that explains the most common problem of all, the VirtualBox black screen: the person who needs it most is precisely the one who is stuck. They were invisible to every translation check because they are not console messages or dictionary keys, but two whole texts returned by a function. On top of that, the image's language was worked out **after** the guides were written into the kit — so even if the translation had existed, it would not have arrived in time. The same shape as the language defect v1.4.1 fixed: decided too late for what had already been printed.

- 🟠 **The black-screen advice inside the window was still the old, wrong one.** v1.4.1 corrected it in the dictionary and in the guide that travels inside the kit, but not in the line the window itself passes to the info panel. Spanish readers got the outdated advice — *disable UEFI and Secure Boot*, which does not fix the hang and leaves Windows 11 unable to boot properly — and English readers got that same outdated advice **untranslated**, because the literal no longer matched any dictionary key.

### Added

- 🆕 **Eight new checks (43 → 51).** The ones worth naming: a check that follows the call chain from the unattended entry point and demands everything it reaches is already defined; one that parses the scripts Winzard *writes* and demands every command they call actually exists — **it does not search for `L2`**, which is why it found the second case, in the engine, after the first was already closed; one that runs the real settings code inside a folder with brackets in its name; and one that audits the dictionary itself for duplicates, capitalisation collisions and translations that are still Spanish.

- 🆕 **A check that looks for the pattern instead of the defect.** Two of the eleven defects found by installing had the same exact shape: *an absent setting counting as a user's choice* — the language (`Lang` never written → Spanish for everyone) and the countdown (`FirstBootCountdown` never written → zero seconds → no notice). The new check walks every setting the program reads and demands that **something, somewhere, writes it**. Verified against the pre-fix commit: it flags `FirstBootCountdown`. It would have found the defect four installations earlier.

- 🆕 **A check that every long text the window shows is in the dictionary.** It cross-references the 1,408 dictionary keys against every info panel in the window. It found one — the black-screen advice above. Both new checks carry their own proof that they can still fail: three checks in this project have reported zero while looking at the wrong place.

- 🆕 **Four new test batteries** (35 → 39).

### Documentation

- The virtual-machine guide now separates **three** states, not two: writing to disk (working), no disk but a moving screen (waiting for input), and no disk with a frozen screen (hung). Measured: a Windows setup screen produces a **12.6 KB** screenshot and a genuinely black one **2.5 KB** — the size alone cannot tell them apart, and treating any small screenshot as "black" powers off machines that are installing perfectly.

---

## [1.4.1] — 2026-08-24  *(app build v7.4)*

The **first real install release**. v1.4.0 shipped with everything verified in isolation and a section saying plainly what had *not* been tested: installing for real, booting a built image, the window seen in English.

That test finally happened — twice, end to end, in VirtualBox: a Spanish image and an English one, built, booted, installed and watched screen by screen. **Nine defects came out of it.** Every one of them had survived every static check, because every one of them only exists while a real machine is running.

Nothing here is a new feature. It is the difference between *"verified"* and *"seen working"*.

### Fixed — things the ISO promised and did not do

- 🔴 **Editing `kit-config.json` never reached the built image.** The kit's engine only **copied** the answer file frozen at kit-generation time; it never regenerated it. Six fields live only inside that XML — tweaks, apps, install mode, language, the Windows 11 bypass and the account — so editing them in the JSON produced no error and no effect. Measured: with `InstallApps` set to true, the generated first-logon command still had no `-Preset`, so **not a single app would have been installed**. Worse, the v1.4.0 release notes tell technicians to enable the zero-keystroke mode by putting `"InstallMode": "Auto"` in that very file — **that instruction did not work**. The engine now regenerates the answer file from the configuration, using the same function the wizard uses, and **stops** if it cannot.

- 🔴 **An English image ran entirely in Spanish.** Two separate causes. First, 139 console messages never entered the dictionary at all — they went straight to the screen, hardcoded. The verifier confirmed all 1434 dictionary strings were translated, and they were: it was measuring the dictionary, not the screen. Second, the language was decided in two different places and **both ran too late** — by then `Resolve-Winget` had already printed half a screen. **126 messages are now translated**, the language is decided once, next to the translator itself, and a new check refuses any untranslated console text below that line — in both forms it can take, plain and composed. The first version of that check reported "zero pending" while a real install was still showing half the screen in Spanish: it only knew how to look for plain literals, and 77 messages were built with formatting. Five remain untranslated on purpose: they print before the program can know which language you want.

- 🟠 **An English image carried the Spanish repair suite.** The suite folder was chosen by the language of *whoever builds the image*, not the language *of the image*. Someone would have opened the repair suite — exactly when their PC is broken — and found it in a language they do not read.

- 🟠 **The windowless kit could not be built in any language but Spanish.** `es-ES` was hardcoded. New `-IsoLocale` parameter, validated, defaulting to `es-ES` so nobody's existing automation changes behaviour.

- 🟠 **`kit-config.json` advertised an account that is never created.** It kept writing `"AccountName": "Usuario"` even in Normal mode, where the person installing creates their own account. Nothing broke — the generator ignores those fields — but the file lied to anyone who opened it, and that file is the one the help tells you to edit.

### Fixed — things you only see on a real desktop

- 🟠 **The desktop ended up with six duplicated icons.** Three places wrote to both the user's Desktop and the Public Desktop "as a backup". Windows merges the two, so the user saw everything twice — immediately after the program announced *"clean desktop"*. It now writes to one, falling back to the other only if the first is unusable. The one place that legitimately touches both (removing Edge shortcuts) is untouched.

- 🟠 **"Could not detect editions" never said why.** The function ended in an empty `catch`, so missing administrator rights, an already-mounted ISO and a file that is not a Windows image all produced the same unhelpful sentence — in front of a freshly downloaded official ISO. It now reports the reason, no longer tries to mount without rights, reuses an already-mounted image instead of failing on it, and waits properly for the drive letter.

- 🟠 **Opening a manual printed a red error.** Introduced by v1.4.0's own square-brackets fix: `Split-Path -LiteralPath … -Parent` is a combination PowerShell 5.1 rejects. A new check now sweeps every cmdlet call in the project for parameter combinations that exist in no parameter set — 192 calls, one defect.

### Added

- 🆕 **A warning when the requested language is not inside the source ISO.** Asking for `en-US` on a Spanish ISO makes Windows show the language and keyboard pages that should have been answered. The rest of the unattended install still works. Nobody used to say so; you found out after twenty minutes of building and twenty of installing. The builder now tells you while it builds, and lists which languages the image actually contains.

- 🆕 **Nine new test batteries** (26 → 35), each written from a defect that had just escaped every existing check.

### Documentation

- 🚨 **The black-screen advice was backwards.** The guides said *"if the VM's CPU is high, that is normal, wait"*. Measured across both installs: the **hung** machine sat at two cores pegged at 100 % for an hour. What actually distinguishes working from hung is **disk writes**, not CPU. The confirmed fix — a full power off and restart — is now documented, along with the fact that it recurs on every guest restart. This is a known VirtualBox 7.2.x bug with Windows 11 24H2/25H2, not a Winzard defect, but it is the first thing anyone testing an image will hit.
- The virtual machine testing guide gained a troubleshooting section with the four problems that actually occur, how to tell them apart, and the exact command to measure disk activity. Its recommended disk size was **below Microsoft's own 64 GB minimum**; corrected to the numbers used in the real tests.

### Still not tested

Said plainly, as in v1.4.0: **Windows 10**, in either language. The two runs behind this release were both Windows 11 25H2.

---

## [1.4.0] — 2026-08-23  *(app build v7.4)*

The **community review release**. On 18 August Winzard was posted to r/PowerShell. The reception was rough: several people pointed at things nobody here knew, and some of them stung. **Eight of the nine points they raised are implemented**, credited by name below.

Going in to fix them turned up a second wave nobody had spotted — including a check that had **never once run** since it was written. And a comparative audit against the published v1.3.1 surfaced four more.

No new features in the usual sense. This is a release about **the ISO no longer deciding for you**, and about everything that was already there working for real and not lying about it.

### Changed

- 💿 **The custom ISO installs like any other Windows.** Until now the generated image took every decision away from you: it created an account, gave it the password typed into the wizard, signed in on its own and started installing. Zero keystrokes. Impressive — but that password travelled **in plain text inside the image**, readable by anyone who opened the ISO. And an image that creates an account for you, with a password baked in, is precisely what makes someone else's ISO feel untrustworthy. Now whoever uses the ISO picks **their** language, region, account type and password, exactly as with an official Microsoft image. **The account name and password fields are gone from the wizard** — not blank, *gone* — because nothing of yours needs to live inside the image any more. What was already right stays: **bloatware is stripped offline, from the image itself**, so it never even reaches the disk. The zero-keystroke mode still exists for bulk deployment, enabled by setting `"InstallMode": "Auto"` in `kit-config.json`; it is a technician's switch, not a wizard question, and the summary spells out the password consequence when it is on.
- ⏱️ **The first boot tells you what it is about to do.** Reaching the desktop used to mean things simply started happening, with no way to see or stop them. Winzard now prints the plan and waits **30 seconds**: ENTER starts now, ESC leaves it for later, and doing nothing starts it anyway. The countdown is deliberate — a prompt that waits forever would break the whole point of an unattended install. It gives control to whoever is present without taking it from whoever is not.
- 🔀 **`-WhatIf` and `-Confirm` are now the native PowerShell ones.** The hand-rolled `-DryRun` switch was the most-upvoted criticism, raised independently by three people — and it explained the root cause of the v1.3.1 dry-run defect: with a custom switch, *every* function has to remember to check it. `-DryRun` still works, marked obsolete, because third-party scripts and scheduled tasks use it.
- 📖 **Public texts stopped leading with "17 phases"** and stopped assuming you know what CBS, OOBE, WU or GUI mean. The number describes how the files are organised; it does not measure anything. Where an acronym is genuinely needed it is now explained the first time.

### Fixed — things that claimed success without checking

- 🔴 **The post-update verification had never run.** The function that warns *"this app reported success but the version did not change"* always returned empty, and because the guard required two non-empty values, the check **never executed once** since it was written. Found by comparing two different ways of reading the installed version — no audit caught it.
- 🔴 **"winget: NOT available" was written without checking.** In several modes the program assumed winget was missing without ever looking, and recorded that in a diagnostic file. A false NO is as dishonest as a false OK. There are now three states: *not checked*, available, not available.
- 🔴 **Mixing a checking mode with one that changes the machine.** `-SelfTestGui -Debloat all` removed the bloatware **for real**, never reached the self-test, and exited with code 0 — telling any automation that the check had passed. It now rejects the command, does nothing, and exits with an error.
- 🔴 **The diagnostic log finder could never return a result.** Its collection was named `$matches`, which PowerShell overwrites through the `-match` operator; the resulting exception was swallowed by an empty `catch`, making it indistinguishable from *"no log found"*.
- 🔴 **A search with exactly one result showed nothing.** PowerShell unwraps collections on return, and with a single element it unwraps twice, so the caller received loose strings instead of a row. The same trap had already caused two defects here; all five exits of the table parser are now protected.
- 🔴 **`HASHES.sha256` was lying.** The manifest still carried the v1.3.1 hash of a script that had changed considerably, and `SECURITY.md` tells people to verify against it — so verification would have failed and looked like tampering. The project verifier only checked the Repair Suites' manifests, never the root one, which is why it read 29/29 while the file was wrong.
- 🔴 **And once regenerated, it only matched on the author’s machine.** Caught while building the release package, after the manifest had already been fixed. `HASHES.sha256` declared the hash of `WPI_Moderno.ps1` **as it sat in the working folder**; everyone else — cloning the repository or extracting the zip — got a different one. Same file: only the line endings differed, because `.gitattributes` mandates `*.ps1 text eol=crlf` and git converts them on delivery. **Every single person following `SECURITY.md` would have got a mismatch**, which in a tool that runs as administrator does not read as an oversight but as tampering. The verifier still said 30/30, because it compared the working file against a manifest generated from that same file — both sides of the exam carried the same error. It only surfaced by cloning the repository elsewhere and running the verifier there. A new check now counts stray line endings and fails when the bytes on disk are not the bytes shipped.

### Fixed — things that could do real damage

- 🔴 **`-Tweaks "a"` applied 86 tweaks out of 86.** A word fragment matched anything, so a single letter selected the entire catalogue. A fragment must now identify something specific, or nothing is applied.
- 🔴 **`-BuildIsoKit` could overwrite your source Windows ISO.** The wizard prevented it; the windowless path — the one used from scripts — checked nothing. A wrong output name in an automation could destroy an image you would have to download again.
- 🔴 **A catalogue from elsewhere could alter the install command.** Package identifiers end up inside winget's command line between quotes and were never validated; one containing a double quote escapes them and everything after becomes extra options. Whoever controlled the catalogue could change not just *what* was installed but *how*. Both paths — local file and remote catalogue — now validate the format, and the remote one is rejected outright if any entry is suspicious.
- 🟠 **Winzard could vanish when changing theme or language.** An empty parameter killed the relaunched process, and the old one closed regardless. It now verifies the new process survived before closing.
- 🟠 **The same app could be installed twice** if it appeared more than once in the list, and the progress bar never reached 100 %.
- 🟠 **Paths containing square brackets** reported *"does not exist"* about files that were there — PowerShell treats `[ ]` as wildcards. Twelve call sites corrected.
- 🟠 **Simulation created a real restore point.** `Checkpoint-Computer` does not honour `-WhatIf`, and the report was written through a .NET API that `-WhatIf` cannot stop.
- 🟠 **The reboot notice never appeared in English.** It was decided by searching for a Spanish word inside an already-translated message. It is now decided by the exit code — no status counter depends on translated text any more.

### Fixed — same-day, after publishing

- 🟠 **Opening a manual printed a red error in the console.** Introduced by this release’s own square-brackets fix: swapping `-Path` for `-LiteralPath` left one call reading `Split-Path -LiteralPath $Path -Parent`, a combination PowerShell 5.1 rejects — `-Parent` belongs to the `-Path` parameter set. It was also redundant, since returning the parent folder is what `Split-Path` does by default. The visible damage was the error itself plus the *"Open the manuals folder"* button losing track of which folder to open. Reported by the author within ten minutes of downloading the release. **The package was rebuilt and re-uploaded under the same version**, which was only reasonable because nobody outside had downloaded it yet.
  A new check now sweeps every call to a PowerShell cmdlet in the project and fails when the combination of named parameters exists in none of that cmdlet’s parameter sets — 192 calls across six scripts, one defect, this one. Neither the syntax check nor any of the 26 tests could see it: the line parses fine, it is not a translated string, and no test opened that window.

### Fixed — traps waiting to happen

- 🟠 **Two functions shared a name** with incompatible signatures. PowerShell keeps the last one, so part of the program called something that no longer existed — inside an empty `catch` that hid it. Invisible today; broken the day that notice is re-enabled.
- 🟡 **The consent gate could abort the program** in a host with no input, such as a scheduled task. It now fails closed: denies, warns, and carries on.
- 🟡 **`-Confirm` opened a console prompt from inside the graphical interface**, freezing the window while waiting for an answer in a console the user was probably not looking at.
- 🟡 **Declining an action said nothing at all** — no status, no log line — so the button looked broken.
- 🟡 **Four texts appeared in Spanish in the English build**, including an entire dialog: they were assembled first and translated afterwards, so the result never matched a dictionary key. The project verifier cannot see this class of leak by design, which is why they survived.
- 🟡 **The Windows 11 requirement bypass never appeared in the confirmation summary**, despite being on by default. An option that is enabled by default and absent from the final summary is not a choice.
- 🟡 Nine consent prompts, and the built-in `Get-Help` for all 16 parameters, were **Spanish-only**. The 15 index links in the manuals were broken, in both languages.
- 🟡 Memory held by the shared collections **was not released until the next run**, a dead launcher generator was removed, and a diagnostic path could touch the environment before consent.

### Added

- ✅ **A versioned test suite: 25 files.** They do not run winget, install anything or touch the registry — they extract the real function from the source and exercise it in isolation. One command, exit code 0 or 1. This closes a finding that had been open since the first review.
- ✅ **Two new checks in the project verifier** (30, up from 28): one inspects consent texts through the syntax tree, the other validates the root hash manifest. Both were proven by deliberately breaking something and confirming they caught it — and the first one immediately found nine prompts that had been Spanish-only from day one, while the verifier still read 28/28.
- 🔑 **`Generar_Hashes.ps1`** regenerates the root manifest in one command, so it can never go stale silently again.
- 🔍 **winget's own detailed logging is now used**, with one log per application matched by process id — which is the only way to tell which install failed when several run at once.

### Credits

Raised by, and implemented for: **BlackV** (native `-WhatIf`/`-Confirm`, and the official winget module instead of parsing text), **MonkeyNin** (winget's built-in logging, and per-application logs), **MechaCola** (releasing collections on completion), **JSChronicles** (dropping "17 phases" as a headline), **Veriosity** (removing the acronym barrier) and **ninmonkey / Jake Bolton**, who sent the project's first pull request and flagged two emoji that do not render on Windows 10 — precisely this program's audience.

**zeroOn3** proposed a thin 5.1 shim with the bulk on PowerShell 7. It is a good idea and remains **open**: it depends on splitting the program into modules first.

### Still not proven

Said plainly, because hiding it would be the same false OK this release exists to remove: installing for real end to end, building an image and **booting it**, real reboot codes, and the interface **seen in English**. All of that needs a dedicated test machine. What is verified here is verified in isolation — the logic, not its final effect on a real Windows.

---

## [1.3.1] — 2026-08-18  *(app build v7.4)*

The **honest results release**. An external audit of the published v1.3.0 found that Winzard claimed success in several places without having verified it — which is precisely the opposite of what the project says about itself. Every finding below was reproduced in the code before being fixed, and each fix was tested against the specific failure it addresses.

No new features. Nothing was rewritten. Roughly fifty lines, all in the direction of *not saying things that aren't true*.

### Fixed

- 🔴 **An incomplete ISO could be declared ready to burn.** Two separate defects formed one chain. `Verificar_ISO.ps1` reported a missing `autounattend.xml` through a function that only prints, so it never counted as fatal and the verdict still read *"ISO LISTA PARA GRABAR EN RUFUS"* for an image that would never install unattended. Meanwhile all **five** `robocopy` calls piped to `Out-Null` without reading `$LASTEXITCODE`, so a failed copy of the WPI payload passed unnoticed. A copy could fail silently, and the verifier would then green-light the result. Both ends are now checked, and the same two defects were fixed in the verifier copy embedded in every generated kit.
- 🔴 **The ISO verifier never set an exit code** on its content checks, returning 0 even with critical problems, so no automation could detect a defective image. It now exits 1, and skips its final keypress when stdin is redirected instead of hanging under a scheduler.
- 🔴 **`-DryRun` was not dry.** Startup ran the self-update path and `winget source update` before any mode guard, so a run advertised as *"nothing changes"* still used the network and mutated the winget source state. Now skipped for `-DryRun`, `-SelfTestGui` and `-ExportCatalog`, guarded both at the call site and inside the function itself.
- 🔴 **A typo could trigger a real repair.** The suites parsed arguments as bare `if` statements with no validation, so `/auto /drry` silently ignored the typo and ran an actual repair while the user believed they had asked for a simulation. Unknown arguments now stop the suite with exit code 2, listing what is valid, without running anything.
- 🟠 **A typo could update every program on the machine.** `-Update` was a free string dispatching *"recommended → Windows Update, anything else → `winget upgrade --all`"*. It now has a closed `ValidateSet`, so an invalid value is rejected before anything executes.
- 🟠 **Self-update disabled.** It downloaded text, overwrote `WPI_Moderno.ps1` with it and relaunched — no hash, no signature, no host allowlist, no downgrade protection. Dormant, since the URL ships empty, but one config string away from being armed. Re-enabling it requires artifact verification first.
- 🟡 **Temp files accumulated forever.** Each suite run left three files in `WPI_Suite` and never removed them; 96 had piled up in normal use. They are now swept on the next run, deleting only entries older than a day so a run in progress is never disturbed.

### Added

- 🏷️ **A destructive ISO now identifies itself.** The wizard already guarded VM Mode heavily, but all of it vanished once the image existed and the file looked like any other. The filename now carries `_BORRA-DISCO0` and the ISO root gets a `LEEME-ATENCION-BORRA-DISCO-0.txt`. The option itself is deliberately kept: it is what makes the zero-keystroke install possible, and it is off by default.
- 🔑 **The unattended password is no longer silently stored in clear text.** It always was — in `kit-config.json` and in the `autounattend.xml` that travels inside the ISO — and nothing said so. The wizard now spells it out.

---

## [1.3.0] — 2026-08-16  *(app build v7.4)*

The **minimum-privilege release**. Winzard no longer asks for administrator rights just to open, and the integrity manifests of both Repair Suites are correct again. This is a **security and trust release**: no new features, everything you already had, asked for more honestly.

### Changed
- 🔐 **Winzard starts as a standard user.** The two global pre-emptive elevation points have been removed: `Iniciar_WPI.bat` no longer relaunches itself with `Start-Process -Verb RunAs`, and `WPI_Moderno.ps1` no longer re-spawns elevated and exits at boot. You can now browse the full app catalog, search, read the manuals, inspect hardware, view the system summary and read logs **without granting any permissions at all**.
- 🧾 **No permission warning at startup at all.** The old alarm dialog that told you to *"close and reopen accepting the permission prompt"* is gone. (Those prompts are Windows User Account Control, often shortened to UAC.) Winzard now says nothing about permissions when it opens: the **window title** shows whether you are a *Standard user* or an *Administrator*, and each operation asks for elevation when it actually needs it. One less window between you and the app.
- 🌍 **Language picker on launch.** Winzard used to start in Spanish on a first run regardless of your system, so an English speaker opened it and found an interface they couldn't read. A quick one-click card now lets you choose English or Spanish every time you launch, with your previous choice (or your Windows language, on a first run) already highlighted. Everything — interface, manuals, logs and the startup splash — loads in that language.
- 🎨 **Premium dialogs instead of Windows message boxes.** Winzard's own WPF dialog: rounded card, accent gradient, large buttons, draggable, Escape to dismiss. Because the language is known from the start, **no dialog needs to be duplicated in two languages any more**.
- 📖 **README installation instructions** updated: there is no permission prompt on launch any more.

### Added
- 🆕 **`Request-WpiElevation`**: elevation now happens **only** on an explicit user request. Refusing the permission prompt (exception 1223) is handled calmly instead of breaking the app.
- 📄 **`SECURITY.md` now documents the full privilege model**: what works without admin, what asks for it and why, **every scheduled task Winzard can create** (`WPI_ReintentoApps`, `WPI_ReintentoManual`, `WPI_Mantenimiento_Mensual` — with the fact that the first one deletes itself), the justification for `ExecutionPolicy Bypass`, and an explicit list of what Winzard **never** does: it never modifies your User Account Control settings, never uses techniques to get around those permission prompts, never installs services or background agents, never sends telemetry.
- 🏷️ **Authorship and attribution files**: `NOTICE`, `AUTHORS`, `CITATION.cff` (enables GitHub's "Cite this repository"), `TRADEMARK.md` (bilingual trademark policy) and `THIRD_PARTY_NOTICES.md` (documents that Winzard bundles no third-party code, and credits the projects that inspired it).
- ✍️ **SPDX headers** (`SPDX-License-Identifier`) on 100 % of the project's own PowerShell sources.

### Fixed
- 🧪 **`/dry` really touches nothing now.** The dry-run mode is documented as *"shows what it would do, touching nothing"*, yet phase 16 still wrote an HTML report to disk **and opened it in your browser** — in four separate code paths, in both suites. A simulation that writes files and pops up windows is not a simulation. It now prints what it *would* have generated and writes nothing.
- 🔏 **Integrity of 8 distributed files.** `Suite_Reparacion_ES/HASHES.sha256` and `Suite_Reparacion_EN/HASHES.sha256` declared stale hashes for 4 + 4 shipped `.bat` files (`Suite_Reparacion_TodoEnUno` / `Repair_Suite_AllInOne`, phases 01, 05 and 14). A user verifying integrity as the README instructs would have got a mismatch. **Both manifests regenerated from the real files.**
- 🧱 **36 stale build artifacts.** The `build/out` `.bat` files of both suites carried LIBRARY and BRAIN blocks out of sync with the canonical `src/` — they were missing the v3.2 `set "SELF=%~f0"` fix. The shipped root files were always correct, but anyone regenerating from `build/out` would have reintroduced the bug. **Both suites fully regenerated.**
- 🔤 **`Manuales/generar_manual_completo.ps1`** contained non-ASCII characters **without a BOM**, so Windows PowerShell 5.1 read it as ANSI and mangled the accents. BOM added, per the project's own encoding rule.
- 🔤 **BOM removed** from `Manuales/en/00_COMPLETE_MANUAL.md` and `Manuales/es/00_MANUAL_COMPLETO.md` (data files must not carry one).
- 🕵️ **Developer paths removed** from `docs/lanzamiento/PASOS_PUBLICAR.md`, which exposed the developer's Windows username in public documentation.

### Verification
- ✅ `Verificar_Proyecto.ps1`: **28/28 OK, 0 warnings, 0 failures** (v1.2.0 shipped with **5 failures**).
- ✅ `Verificar_Proyecto.ps1 -ConsoleSmoke`: **38 OK, 0 failures** — including `/help`, `/version`, `/selftest` and `/dry` on both suites and the window self-test.
- ✅ Full parse of `WPI_Moderno.ps1` clean after every change.

---

## [1.2.0] — 2026-07-11  *(app build v7.4)*

The **polish release**: everything new was battle-tested in two more live-fire installs (Windows 11 **and** Windows 10 ISOs built by Winzard itself, installed 100 % unattended in VMs) plus runtime verification on a real PC.

### Added
- 🛡️ **Premium unattended first boot**: the console is pinned **always-on-top** so nothing covers it; the **screen never sleeps and the PC never suspends** while it works (process-level `SetThreadExecutionState` — it evaporates on reboot and never touches your power settings); a **framed premium status panel** tells you exactly what is happening and what not to touch; the window is **centered and sized for 1080p/1440p/4K** at any DPI.
- ⚡ **Premium app opening**: installed-app detection now runs **under the startup splash** with its own stage texts — the window appears only when everything is truly loaded, ready to click instantly (measured: interactive in ~25 ms after reveal).
- 💿 **Rufus with the ISO preloaded**: the "Write to USB" button now launches Rufus with `-i <iso>` so your ISO is already selected (clipboard fallback for older Rufus builds).
- 🍫 **Chocolatey fallback that actually lands**: winget IDs are mapped to a derived choco candidate (`7zip.7zip` → `7zip`) confirmed with `choco search --exact` before installing, and the whole fallback has a **20-minute cap with process-tree kill** so a stuck choco can never hang the batch.
- 💜 **Optional donations**: `FUNDING.yml` (GitHub Sponsors) and a support section in both READMEs. Everything stays free, always.

### Fixed
- 🚑 **Corrupted winget cache on freshly installed Windows (`0x8A15003F`)**: now classified as retryable — Winzard runs `winget source update` and retries those apps once, in the first-boot engine, the app's own worker and the deferred retry script alike.
- 🖥️ **Window geometry on small screens**: saved (or default) window size is now clamped to the real screen — moving from a big monitor to a smaller display can no longer leave buttons unreachable off-screen (two-part fix, including the XAML minimum width).
- 🎮 **Xbox debloat protects `Microsoft.Xbox.TCUI`**: the framework was retired from the Store and cannot be reinstalled, so Winzard refuses to remove it (honest notice instead of an irreversible loss).
- 🧘 **Calm desktop after deferred installs**: the deferred first-sign-in installer (e.g. Discord) now runs the same "serene experience" cleanup, so the desktop ends clean too.

### Docs
- 📸 **Seven fresh README screenshots** (hero, apps, tweaks, repair, ISO wizard, ES/EN side-by-side) captured at high resolution with this exact build.

---

## [1.1.0] — 2026-07-10  *(app build v7.4)*

The **verified release**: every section, every button, both languages, exercised one by one on a real PC **twice** (two full verification passes), plus a live-fire test — a custom ISO installed 100 % unattended in a VM with **18/18 apps installing themselves** on first boot. Every bug found on the way was fixed and re-verified.

### Added
- 📖 **In-app manual viewer**: every manual now has its own small button on Quick start (plus a highlighted **Complete manual**) and opens in a **premium reading window inside Winzard** — no folders, no browser. Bilingual, all 3 themes.
- 📚 **Manuals, doubled down**: 16 manuals per language rewritten with button-by-button detail and **practical examples** ("I want X → press Y") so any user can follow them.
- ⏳ **Startup splash with progress bar**: Winzard shows a loading screen from the first second and reveals the app fully ready (it also warms up the async install engine, killing the first-action lag).
- 🛠️ **Quick system tools** in Repair: 14 one-click repairs (system file check with `sfc`, Windows image repair with `DISM`, network reset, Windows Update cache, Store, search index, winget, monthly task, DNS presets, silence Edge) wired to the async engine with full logging and Cancel.
- 🥇 **Premium first boot** (custom ISO): per-app progress bar + live window title + per-app timing; **anti-hang watchdog** (a stuck winget can't freeze the batch); **automatic network retry** (apps that failed due to a network drop are retried once connectivity returns); problematic apps deferred to first sign-in via an **elevated task — zero permission prompts**; `Reintentar_apps_fallidas.cmd` also runs **without them**; apps resolve from the winget source directly (immune to an uninitialized msstore).
- 🤖 **Truly 100 % unattended installs**: the 25H2 region/keyboard pages of the Windows welcome screens are suppressed and a generic setup key is embedded — from booting the ISO to the desktop, **not a single keystroke**.
- 🧰 **CLI, expanded**: documented `-Preset` / `-Update`; global **fail-closed `-DryRun`** with an unmistakable banner; `-BuildIsoKit` now neutral by default with `-IsoTweaksAll` / `-IsoDebloatAll` opt-ins; the unattended console respects the saved language and never blocks waiting for Enter under automation.
- 💿 **ISO wizard niceties**: output/work folder proposed on the disk with the most free space; honest summary row when the unattended password is empty; multi-partition ISOs mount correctly; single-edition WIMs get the right autounattend image index.

### Fixed
- 💾 Saving an app preset as `.txt` never wrote the file (silent data loss) — fixed and verified in Spanish and English runs of the app.
- 🧹 Five debloat-panel bugs (stale label readers + missing count refresh + master profile marking installed apps for removal) — fixed and validated in real passes with the window open.
- 🗔 **Dialogs now center over Winzard** (they could open at a screen corner on 4K/DPI setups and go unnoticed).
- 🐌 **winget exit codes read reliably** (a PS 5.1 quirk could turn real failures into fake `[OK]`s) and inner-installer failures always surface as failures, in the app, on the command line and at first boot.
- 🧵 `Update ALL` got a Windows Update services preflight, an inactivity watchdog and a content-based verdict; busy-state now also covers theme/language switching and the verify/undo buttons.
- 🌐 i18n: theme labels, search-result buttons, debloat catalog entries and the whole unattended console honor the selected language; translation audit stays at zero leaks.
- 🖥️ Window geometry restores correctly on multi-monitor setups with negative coordinates; scope/threads/choco preferences persist across sessions.
- 🚑 **Repair Suite works from folders with spaces** (unquoted `for /f` paths broke phase verdicts) — fixed across ES/EN and sources, re-verified with full 17-phase runs.
- ⏎ The unattended console no longer hangs on a final `Read-Host` when stdin is redirected (automation-safe).

### Quality
- ✅ Two complete verification passes (every section, every button, ES+EN, 3 themes) on a real PC, with forensic evidence for each check, plus a VM fire test: unattended install → first boot → **18/18 apps OK**.

---

## [1.0.0] — 2026-06-29

First stable public release.

### Added
- 🛒 **360+ app catalog** organized in 22 categories, installable with winget.
- 🔍 **Automatic detection** of installed apps, current version and latest available.
- 🔄 **Update center** based on `winget upgrade`, with **real post-update verification** (checks the actual installed version and warns if it didn't change).
- 🌐 **Global winget search** to install any package outside the catalog.
- 🧬 **Clone PC / Snapshot** (export/import of installed apps).
- ⚙️ **40+ tweaks** for privacy, performance and experience, with state detection and reversal.
- 🎚️ **Graduated tweak presets** (Safe 🟢 / Balanced 🟠 / Aggressive 🔴), by real risk level, color-coded and counted — they only mark; you review and apply.
- 🧹 **Appx debloat** for the current user and the system image, with per-app state detection.
- 🛡️ **Windows Update control** (defer / pause / restore defaults / fully disable: services + SoftwareDistribution + scheduled tasks).
- 🚑 **Bilingual 17-phase Repair Suite** with an anti-false-OK philosophy and multiple modes (`/triage`, `/auto`, `/dry`, `/fases`, `/manual`, `/plan`, `/selftest`…).
- 💿 **Custom ISO builder** with a guided 8-step wizard (offline debloat, driver injection, WPI + offline winget, `autounattend.xml`, reassembly with oscdimg).
- 🖥️ **Drivers & hardware panel** with spec detection and driver backup; GPU drivers for NVIDIA/AMD/Intel always available.
- 🧩 **Windows features management** (Hyper-V, WSL2, .NET…).
- 🌍 **Bilingual EN/ES interface** and **3 themes** (Light, Dark, Blue).
- 💬 **Descriptive tooltip system** on every control.
- 📋 **Log viewer** and per-session forensic logging.
- ✅ **Full project verifier** (`Verificar_Proyecto.ps1`) with checks for parsing, hashes, encoding (mojibake/BOM) and translation coverage.
- 🔎 **ISO verifier** (`Verificar_ISO.ps1`).

### Quality
- 🔡 **Correct encoding policy for PowerShell 5.1**: `.ps1` scripts with non-ASCII characters carry a **BOM** (so 5.1 reads them as UTF-8 and doesn't corrupt accents/symbols); **data** files (json/settings) are written **without BOM** for interoperability. The verifier enforces both rules.
- 🖥️ **Repair Suite console** left clean and legible (default Consolas) in ES and EN.
- 🌎 **Translation coverage** verified automatically: zero Spanish text leaking into the English version.
- 🔢 **Per-language number formatting** (correct decimal separator for ES/EN).
- 🧪 **GitHub Actions CI** that runs the full verifier on every push/PR.

---

## Versioning notes

- **MAJOR** (1.x.x): incompatible changes or large rewrites.
- **MINOR** (x.1.x): new backward-compatible features.
- **PATCH** (x.x.1): fixes and minor improvements.

[1.0.0]: https://github.com/Rebel1487/Winzard/releases/tag/v1.0.0
