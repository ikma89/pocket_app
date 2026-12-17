# pocket_app

A personal finance app built with Flutter — track expenses and income,
set budgets, manage multiple wallets, and save toward goals, all stored
locally on your device.

## Features

- **Expenses & income** — log transactions with categories and a calendar view
- **Wallets** — keep separate balances (e.g. Main Account, cash, savings)
- **Budgets** — set spending limits and see how you're tracking
- **Savings goals** — save toward something specific
- **Recurring items & reminders** — bills and regular income, with notifications
- **Backup & export** — back up your data, export to CSV or PDF
- **Voice parsing** — add entries by speaking
- **PIN lock** — keep your finances private when the app opens

## Tech

- Flutter / Dart
- Hive for local storage
- Provider for state management
- Currency: AED

## Getting Started

```bash
flutter pub get
flutter run
```

## Status

Actively being improved — recent work includes safer backup restore,
a startup fix, and safer wallet deletion.