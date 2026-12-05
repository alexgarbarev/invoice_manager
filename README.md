# <img src="assets/icons/icon-192x192.png" alt="Invoice Manager Icon" width="30"> [Invoice Manager](https://alexgarbarev.github.io/invoice_manager/)

Simple invoice management app that works locally in your browser or as a native
macOS app. For freelancers, independent
contractors, and professionals working
on contract.

- No tracking
- No ads
- No account / registration - all in your browser

---

## 📸 Screenshots

![Main Window](screenshots/main_window.png)
![Invoice Example](screenshots/invoice_example.png)
![Settings Modal](screenshots/settings_modal.png)

---

## ✨ Features

### Core

- **Create invoices** - Quick creation with form validation
- **Search & filter** - Instant search across all invoices
- **Status tracking** - Draft, Sent, Paid, Cancelled with visual indicators
- **PDF export** - Professional PDFs with full details
- **Dark mode** - for comfortable working
- **Duplicate invoices** - Copy existing invoices to use as templates
- **Backup / Restore** - Can export to ZIP archive, and then import it back

### Data Models

- **Contractors** - Contractor info (full name, abbreviation, bank details)
- **Companies** - Client/company data
- **Contracts** - Work agreements with hourly or fixed-rate settings

### Two Invoice Modes

1. **Hourly** - Rate × quantity with hours/days labels
2. **Fixed** - Fixed amount per milestone/phase

---

## 🔒 Snapshots & History

**Important:** When creating an invoice, Contractor, Company, and Contract data are saved as a
snapshot inside the Invoice.

This means:

- ✅ Old invoices can be regenerated to PDF even after Contractor/Company/Contract changes
- ✅ Actual data at the time of invoicing is always preserved
- ✅ No discrepancies between old and new invoices

**Sync:**
If you need to update an invoice with current Contractor/Company/Contract data - press the
**Refresh** button on the invoice (it appears when the snapshot is outdated) and the snapshot
is updated in place.

---

## 📋 PDF Template

Currently using one PDF template (see screenshot above).

**Customizable:**

- Almost all text in the template
- Field labels and names
- Multilingual support for date format (but always `YYYY MMM DD`)

---

## 🚀 Quick Start

### Installation

```bash
git clone https://github.com/alexgarbarev/invoice_manager.git
cd invoice_manager
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
flutter run -d chrome   # web / PWA
flutter run -d macos    # native macOS app
```

### Deployment (GitHub Pages)

```bash
# 1. Build the web app (bundles CanvasKit locally and generates
#    the offline-first service worker — required for PWA/offline use)
tool/build_web.sh

# 2. Publish build/web to the gh-pages branch
#    (use `flutter pub run`: a bare `dart run` cannot resolve the flutter sdk deps)
flutter pub run github_pages -d build/web
```

The site updates at `https://alexgarbarev.github.io/invoice_manager/` a minute or two later.
Installed PWAs pick up the new version on the next online launch.

To test the offline build locally without deploying:

```bash
tool/build_web.sh "/"                       # base href "/" for local serving
python3 -m http.server 8080 -d build/web    # open http://localhost:8080/
```

### First Run

**Demo data included:** On first launch, sample data is automatically loaded (1 contractor, 1
company, 2 contracts, 2 invoices). Use them to explore the app or delete them to start fresh.

1. **Explore demo data** - see how contractors, companies, contracts, and invoices work together
2. **Delete demo data** - clear everything and start with your own data
3. **Create Contractor** - your info as a contractor
4. **Create Company** - client/company
5. **Create Contract** - work terms (hourly or fixed)
6. **Create Invoice** - add line items and export PDF

---

## 💾 Import / Export

**Why this matters:** data never leaves your machine.
On web it lives in a local database (IndexedDB) inside the browser; on macOS
it is a SQLite file inside the app's sandbox container.

### Export

- Settings → Backup & Restore → **Export Backup**
- Downloads ZIP with full backup (on macOS a native save dialog opens, and
  the file is revealed in Finder after saving)

### Import

- Settings → Backup & Restore → **Import Backup**
- Restores data from ZIP
- ⚠️ **Warning:** replaces all current data!

**What gets exported:**

- Contractors, Companies, Contracts, Invoices

---

## 🖥 macOS App

The same Flutter codebase ships as a native macOS app (Apple Silicon, arm64):

```bash
tool/build_macos.sh   # builds, ad-hoc signs and zips into build/invoice_manager_macos.zip
```

- **Signed ad-hoc, not notarized.** On another Mac the first launch is
  blocked by Gatekeeper: right-click the app → **Open**, or run
  `xattr -dr com.apple.quarantine "/Applications/Invoice Manager.app"`.
  Ready-made zips live in [GitHub releases](https://github.com/alexgarbarev/invoice_manager/releases).
- **Data location:** SQLite file inside the app's sandbox container
  (`~/Library/Containers/com.alexgarbarev.InvoiceManager`), migrated between
  installs via Backup & Restore.
- **Settings → General:** pick the folder exported PDFs go to (default:
  Downloads). The choice survives restarts thanks to security-scoped
  bookmarks (`flutter_secure_bookmarks`).
- **Exported invoices** are revealed in Finder right after saving; backup
  export uses a native save dialog.

---

## 📦 ZIP Export

The app supports data import/export via ZIP archive:

- All data encoded in storable format
- ZIP created via `archive` package
- Includes all entities and relationships
- Import validates data integrity

---

## 💻 Tech Stack

| Technology | Description       |
|------------|-------------------|
| Flutter    | UI framework      |
| Drift      | SQLite database   |
| Provider   | State management  |
| PDF        | PDF generation    |
| Archive    | ZIP import/export |
| file_picker / file_saver | file & folder dialogs |
| flutter_secure_bookmarks | sandbox access persistence (macOS) |

---

## 📝 Data Structure

```
Contractor ──┐
             ├─── Contract ─── Invoice (with data snapshot)
Company ─────┘
```

---

## 👨‍💻 Author

Built with Flutter for freelancers and contractors.

**By Aleksey Garbarev and local Qwen3.5 LLM**

---

**Simple. Effective. For work.**
