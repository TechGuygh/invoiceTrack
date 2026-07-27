# Invoice Tracker GH 🇬🇭

A complete Flutter invoicing app for small businesses in Ghana — built for a retail
laptop accessories shop, and easily adapted to any SME. It is the mobile version of the
"SME Ghana Invoice & Quotation Tracker" spreadsheet, with the same structure,
sample data, and a one-tap export back to the same 6-sheet Excel workbook.

## Features

- **Dashboard** — monthly revenue, cash collected, outstanding balances, VAT collected
  (for GRA filing), overdue alerts, and low-stock warnings.
- **Invoices** — create, edit, search, and filter invoices. Per-line discounts,
  automatic 15% VAT (rate editable in Settings), payment tracking (MoMo, Cash, Bank
  Transfer, POS/Card), and automatic status: Paid / Partial / Unpaid / Overdue.
- **Quotations** — send quotes, track Pending / Accepted / Rejected / Expired, and
  convert accepted quotes to invoices in one tap.
- **Products** — laptop accessories catalog with cost/selling price, markup, stock
  levels, and reorder alerts. Stock automatically decreases when you invoice items.
- **Customers** — saved customers with lifetime purchase totals.
- **Excel export** — share a full 6-sheet workbook (Instructions, Invoice Tracker,
  Quotation Tracker, Product Catalog, Customer List, Monthly Summary) via WhatsApp,
  email, or any app on your phone.
- **Offline-first** — everything is stored on the phone in SQLite. No internet needed.

## Requirements

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.19 or newer (Dart ≥ 3.3)
- Android Studio (for Android builds) and/or Xcode on macOS (for iOS builds)

## Getting started

```bash
cd flutter_invoice_app

# 1. Fetch packages
flutter pub get

# 2. Run on a connected device or emulator
flutter run
```

The app seeds the 18-product laptop accessories catalog on first launch.
To explore with example invoices and customers, open **More → Load Sample Data**.

## Building for release

### Android (APK you can share directly)

```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

For the Google Play Store, build an app bundle instead:

```bash
flutter build appbundle --release
```

### iOS (requires a Mac with Xcode)

```bash
flutter build ios --release
```

Then open `ios/Runner.xcworkspace` in Xcode to sign and upload with your
Apple Developer account.

> If the `android/` and `ios/` folders are missing (e.g. you copied only `lib/`),
> regenerate them with:
> `flutter create . --project-name invoice_tracker_gh`

## Customising for your business

- **Business details & VAT rate**: More → Business Settings (name, owner, location,
  phone, email, GRA TIN, VAT %). These appear in the Excel export.
- **Products**: replace the seeded laptop accessories with your own items.
- **Currency**: amounts are formatted as GH₵ in `lib/utils/formatters.dart`.

## Project structure

```
lib/
├── main.dart                  # Entry point
├── app.dart                   # Theme + providers
├── models/                    # Product, Customer, Invoice, Quotation, LineItem
├── data/
│   ├── app_database.dart      # SQLite schema, CRUD, stock management
│   └── seed_data.dart         # 18-product catalog + sample data
├── providers/                 # State management (Provider package)
├── services/
│   └── excel_export_service.dart  # 6-sheet Excel workbook builder
├── screens/                   # Dashboard, invoices, quotations, products,
│   ...                        # customers, settings, more
├── widgets/                   # Shared UI components
└── utils/                     # Constants, colors, formatters
```

## Notes

- VAT defaults to 15% and is snapshotted on each document — changing the rate in
  Settings only affects new invoices/quotes, keeping old records accurate.
- Invoice numbers (INV-001…) and quotation numbers (QUO-001…) increment
  automatically.
- Deleting an invoice restores the stock of catalog items on it.
