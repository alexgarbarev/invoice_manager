# Changelog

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
