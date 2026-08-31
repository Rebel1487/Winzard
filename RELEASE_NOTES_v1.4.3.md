# Winzard v1.4.3 — *the wizard that blocked itself*

**Date:** 30 August 2026 · **App build:** v7.4 · **19 fixes on top of v1.4.2**

> 🇪🇸 Estas notas [en español](RELEASE_NOTES_v1.4.3_ES.md).

---

## Where this release comes from

The whole codebase was audited block by block by a second, independent AI, told to **look and report, nothing else** — no edits, no "I'll fix that while I'm here". A SHA-256 fingerprint of all 269 files was taken before it started and compared afterwards, so *"don't touch anything"* stopped being a promise in a prompt and became a fact that was measured. It came back clean: not one byte.

It reported 298 confirmed findings. **Nineteen were acted on.** The rest were read, judged and discarded on purpose — mostly empty `catch` blocks that lose a diagnostic without changing behaviour, and six thousand indentation warnings. Every one of the nineteen was re-verified against the code before anything was touched.

Nothing here is a new feature.

---

## 🔴 The ISO wizard could not be finished

**The account step blocked itself.** Since v1.4.0 the wizard no longer asks for an account: the step deliberately blanks it so nothing of yours is written into the image. But the check for that same step was left over from the previous version and still demanded the name **not** be empty.

Next runs `Save-IsoStep` and then `Test-IsoStep`. The save blanked the name, and the check — two lines later — rejected it for being blank. In Normal mode, the default, **you could never get past that step**: no summary, no create button. The whole feature was unusable from the window.

It survived every test in v1.4.2 because the ISOs were built with the `.bat` files, which go through the command line and never touch the wizard.

---

## 🔴 Removing OneDrive could delete your documents

`%UserProfile%\OneDrive` is not installer leftovers: it is your synced folder, with your files in it. It was deleted recursively, exactly like the two folders that really are program leftovers.

It is now only removed **if it is empty**. If there is anything inside, you are told — in both languages — and it stays where it is.

**And the trigger was wrong too.** Any token that *contained* the word `onedrive` started the cleanup, so `notonedrive` — which says the opposite — uninstalled it and deleted folders. It is now an exact match. For something that deletes, resembling is not enough.

---

## 🔴 Three checks that could not fail

This is the project's own recurring lesson, found three more times:

- **`t_consola_traducida.ps1` contained six real U+0008 control characters** where `\b` was meant. The regex matched nothing at all. And it was not just any check: it was the **second pass**, added precisely because the first one let compound `-f` texts through. Fixing it surfaced **four genuinely untranslated messages**, now translated.
- **`t_duplicados.ps1` checked `100 * $total / $total`.** A number divided by itself is always 100. It now checks what actually matters: that the total is counted **after** duplicates are removed — which was the original bug, where the bar stopped at 66.7%.
- **`t_resumen_iso_completo.ps1` ended its condition in `-or $idxResumen -gt 0`.** `-and` binds tighter than `-or`, so everything before it was void. It now uses the syntax tree to check the real guarantee: building an ISO requires pressing a button.

**And the harness itself passed batteries that crashed halfway.** Zero cases was already a failure; the middle case was not. A battery that broke partway reported *"10 of 10 correct"* having written twelve. Found while writing a new battery that did exactly that.

---

## 🔴 A silent security downgrade on Discord

Winzard rewrote Discord's shortcuts to launch it with `--no-sandbox`, disabling its process isolation. It was **documented nowhere** — not the README, not the changelog, not the manuals — and the user was never told. It also wiped out any arguments they had set themselves.

Worse, in the deferred retry script the block sat **outside** the loop over package IDs, so installing anything at all could reach in and modify an already-installed Discord nobody had asked it to touch.

Removed. A post-installer should not quietly lower the security of somebody else's application.

---

## 🟠 Smaller, but real

- Typing **`[`** in the search box **threw an exception** and broke the filter; `*` and `?` widened the search instead of being searched for. User text is now escaped.
- **Six places in Tweaks** — presets, personas, "None", recommended, load profile — refreshed the **Apps** counter instead of their own.
- **Loading a Tweaks profile ticked the boxes and then ran detection**, which unticked exactly the pending tweaks the profile wanted to apply — while the message still reported how many it had ticked.
- **Applying the IPv6 tweak twice destroyed the original backup**, so undo returned the tweak's own value instead of yours.
- **"Continue without drivers" let you through but left injection on**: the summary kept promising drivers from a folder we already knew was empty.
- **The remote catalog overwrote the current one even when its backup failed**, silently. Without a backup there is no way back, so now it stops.
- **The Ultimate Performance plan created a new duplicate on every apply** and never deleted it, and undo forced Balanced regardless of what you came from. It now remembers your previous plan, reuses the one it made, and deletes it.
- **The disk-wiping ISO warning was Spanish-only, including in English kits.** It is the most important notice this project produces. Now bilingual.

---

## 🔵 Three promises that were bigger than the behaviour

Not code changes — text that claimed more than the program does:

- **DNS tweaks said "reversible".** Undo returns the adapter to **DHCP**; it does not restore a fixed DNS you had set.
- **Disabling folder-type discovery deletes saved views and grouping**, and reverting does not bring them back.
- **Reverting the services tweak applies typical Windows startup values**, not necessarily the ones your machine had.

All three now say so.

---

## Found by using it (30 August)

The wizard reached the summary for the first time — and the build then failed on a path that existed.

### 🔴 A folder with an `ñ` broke the ISO build

`kit-config.json` is written as UTF-8 without BOM and was read back **without saying so**. Windows PowerShell 5.1 then uses the system ANSI code page and splits every non-ASCII character in two: `...\ido español\` arrived with the `ñ` split into two separate characters, and the engine reported *"source ISO not found"* about a file that was right there.

Fixed here and in **nine other JSON reads** carrying the same oversight.

### 🔴 Saving a Tweaks profile did not save your selection

It saved what each tweak's **detector** said — whether it was already applied on that machine — and loading only ticked the ones marked `applied`.

So: tick ten tweaks you have not applied yet, save the profile, restart, load it, and **nothing happens**. Because none of them were applied when you saved.

The profile now records your ticks as well. The "replicate one machine on another" use still works, and profiles in the old format load exactly as before.

### 🟠 The English wizard proposed a Spanish image

The locale was hard-wired to `es-ES` regardless of interface language. It now follows the window, and an empty field falls back to the matching locale instead of always Spanish.

### 🔵 The version on screen matches the release

The internal engine number was `7.4`, showing in three visible places per language: launcher banner, window title, sidebar. GitHub meanwhile said `v1.4.2`. Anyone reading *"Winzard v7.4"* had no way to tell which release they had. All six now read **v1.4.3**, from a single line.

### 🔵 "17 phases" is gone

*Repair in 17 phases* was a claim that sounded made up. Replaced wherever it was a selling point — GitHub description, both READMEs, manuals, program text, promotional drafts — with **deep repair**. The documentation that lists the phases keeps its table; it just no longer leads with the number.

Historical changelog entries and old release notes are left untouched: they record what was said at the time.

### 🟠 The project verifier was grading Microsoft's files

The ISO builder mounts the source image under `ISO\_work\`, and the verifier walked into it: `credits.txt` from Windows itself was reported as mojibake, and generated kit copies as having wrong line endings. Those paths are now excluded, and `ISO/_work/` is gitignored — it reaches several GB.

---

## Verified

- **58 / 58** test batteries (up from 55 — three more, each with its bite control)
- **32 / 32** project checks, zero warnings
- 64 PowerShell files parsed under 5.1: **0 syntax errors**

**Full changelog:** [CHANGELOG.md](CHANGELOG.md)
