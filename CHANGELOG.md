# Changelog

## v1.3.0 — 2026-12-05

### Features

- **Email an invoice from the app (macOS).** A new Email button on the
  invoice panel exports the PDF and opens a Mail.app draft with the PDF
  attached; subject and body come from an editable template. Falls back to
  a mailto draft (without the attachment) when Mail.app cannot be
  scripted.
- **Settings → Email Template screen (macOS).** TO, CC, From, Subject and
  Body fields plus a selectable legend of placeholders, in a scrollable
  column. Placeholders ({{invoiceId}}, {{date}}, {{dueDate}}, {{total}},
  {{period}}, {{contractor}}, {{company}}) render into Subject and Body;
  TO/CC accept several recipients and the `Name <email>` form; From picks
  the sender identity when Mail has several accounts.

### Fixes

- **Backup import no longer drops invoice items.** Whole-number amounts
  arrive as int literals; the `as double` cast threw and the items were
  silently skipped, leaving imported invoices with zero rows. The import
  now accepts any numeric encoding and the snackbar reports counts and
  errors.
- **macOS window size and position survive relaunches.**

### Internal

- Regression tests for backup import, template rendering, period rules
  and recipient parsing.

## v1.2.0 — 2026-12-05

### Features

- **macOS app identity.** Product name and bundle identifier are now
  `Invoice Manager` / `com.alexgarbarev.InvoiceManager`; the window got a
  green title bar (#4A7C59) with a white title, and the startup background
  matches the app instead of the engine's black flash. **Note:** the new
  bundle ID means a new sandbox container — export a backup from the old
  app and import it in the new one (Settings → Backup & Restore).
- **Invoice folder setting (macOS).** Settings → General: pick (or reset)
  the folder exported PDFs go to; the choice persists in a JSON store next
  to the database. Security-scoped bookmarks (flutter_secure_bookmarks, now
  with SPM support) keep sandbox access across restarts.
- **Native save dialog for backups (macOS).** file_saver's save dialog hangs
  on macOS without ever presenting the panel; backup export now goes through
  a small native NSSavePanel channel, and exported invoices are revealed in
  Finder after saving.

### Fixes

- **PDF export actually saves on macOS.** Exports silently landed in the
  invisible sandbox container; they now write to the configured folder (or
  Downloads), granted by the `files.downloads.read-write` and
  `files.user-selected.read-write` entitlements — the latter also unblocks
  file_picker's folder panel, which checks it via SecTask.
- **Switching invoices no longer flashes a spinner.** The details panel
  swaps content in place while the new invoice loads.
- **Web downloads keep their extensions.** Invoice and backup downloads now
  carry `.pdf` / `.zip`.

### Internal

- `NativeActionsPlugin` (reveal-in-Finder, save dialog), a JSON settings
  store with conditional imports (the web build stays free of the bookmark
  plugin's `dart:io` API), and regression tests for export paths,
  reveal/save channels and bookmark grant/restore/revoke.

## v1.1.1 — 2026-12-05

- **macOS app icon.** The macOS build ships the project icon (the same one
  as the PWA) instead of the default Flutter template icon.
- **macOS display name.** Dock, menu bar and window title show
  "Invoice Manager", matching the installed PWA name from the web manifest
  (was `invoice_manager`).
- **Version metadata.** The macOS bundle reports the real app version; the
  v1.1.0 zip reported `1.0.0+1` internally because it was built before the
  version bump.

## v1.1.0 — 2026-12-05

### Features

- **The installed PWA works fully offline.** Flutter 3.35+ ships a no-op,
  self-unregistering service worker and loads CanvasKit/Roboto from
  gstatic.com at runtime, so an installed PWA died without a network.
  Now `tool/build_web.sh` builds with `--no-web-resources-cdn` (CanvasKit
  bundled locally), Roboto fonts are bundled as assets, and
  `tool/generate_service_worker.py` writes a real precaching service worker
  after the build. (PR #1, Dmitriy Pomazunovskiy)
- **Fractional quantities in invoice items.** Entering e.g. `2.5` in the Qty
  field silently fell back to `1` because quantity was an int end to end.
  Quantity is now a `double` through model, parsing and backups; the SQLite
  column migrates `INTEGER → REAL` (schema v2); display hides a trailing
  `.0`; the Qty field opens the decimal keyboard. (PR #1)
- **macOS builds, ad-hoc signed.** `tool/build_macos.sh` produces a release
  `.app` (ARM64-only, ~30 MB) and a distribution zip: deterministic ad-hoc
  re-signing inside-out (dylibs → frameworks → app) with sandbox
  entitlements preserved, `codesign --verify --deep --strict`, then `ditto`
  packaging. No Apple Developer account needed; recipients launch via
  right-click → Open or `xattr -dr com.apple.quarantine`.

### Performance & fixes

- **Contract list loading: N+1 → 3 queries.** `ContractRepository.getAll()`
  used to fetch contractor and company rows one-by-one per contract
  (2N+1 queries per reload); it now loads all three tables once and joins
  in memory.
- **No more spinner flashes.** Lists and the invoice details panel keep
  showing the previous data while reloading after a save, instead of
  resetting to a spinner on every repository notification. Reloads also got
  `mounted` guards against async gaps.
- **Faster typing in search.** `DateFormat` instances are cached (contract
  display IDs, list rows, date fields) instead of being constructed per row
  and per keystroke — ~30% faster per keystroke on large contract lists.
- **Select fields no longer overflow.** Long option labels (e.g. the 82
  locale names) no longer push past the dropdown button in narrow forms
  (`isExpanded` + ellipsis), which also stopped the repeated RenderFlex
  overflow error dumps in debug builds.
- **Removed dead provider subscriptions.** `AppRepository` is not a
  `Listenable`, so `context.watch<AppRepository>()` never fired; all six
  call sites now use `context.read`. Reactivity is unchanged — the
  sub-repositories are `ChangeNotifier`s observed by the list/detail
  builders directly.

## v1.0.0 — 2026-09-07

- Initial release: invoice management for freelancers and contractors —
  invoices with items, contractors/companies/contracts, status tracking,
  PDF export, ZIP backup & restore, dark mode. Runs locally in the browser
  (PWA on GitHub Pages), no tracking, no accounts.
