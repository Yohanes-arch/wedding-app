# Wedding Planner

A lightweight SwiftUI iOS app for wedding planning and expense tracking. The MVP is Indonesian-first and tailored for a 12 December 2026 wedding, with editable templates so it can be reused for other weddings later.

## Features

- One active wedding profile with couple names, wedding date, city, guest estimate, currency, and optional total cost target.
- Editable cost categories and `Rincian Biaya`.
- Starter templates:
  - General Indonesian
  - Batak Toba
- Expense recording by category, optional rincian biaya, vendor, payment schedule, notes, and receipt photo.
- Vendor list with category links and payment schedules.
- Checklist with priority, status, date filters, and local reminders.
- Profile sidebar with reset tools and CSV/PDF export.
- Local-only storage using SwiftData.

## Requirements

- Xcode 26.5 or newer recommended for the current project setup.
- iOS 17+ deployment target.
- macOS with iOS Simulator, or a physical iPhone with a configured Apple Developer Team.

## Running Locally

1. Open `WeddingPlanner.xcodeproj` in Xcode.
2. Select the `WeddingPlanner` scheme.
3. Select an iOS Simulator, or connect an iPhone.
4. Press `Run`.

For a physical iPhone or TestFlight archive, set your team in:

`WeddingPlanner target -> Signing & Capabilities -> Team`

## Testing From Fresh Install

To reset the app completely:

- Simulator: delete the app from the Simulator home screen, then run again from Xcode.
- In app: open the profile sidebar and use `Reset App ke Awal`.

If template data looks stale during testing, deleting the app from Simulator is the cleanest reset because SwiftData local storage is removed.

## Privacy & Data

- No backend.
- No login.
- No iCloud sync in MVP.
- No network calls.
- Data is stored locally on the device with SwiftData.
- Receipt photos are copied into local app support storage and removed when related data is deleted or reset.
- CSV/PDF exports are created locally and shared only when the user chooses to share them.

## Release Notes

Current scope is personal/TestFlight MVP, not App Store public launch. Before a public App Store release, consider adding:

- Automated tests.
- iCloud or backup strategy.
- Multi-wedding support.
- Privacy Nutrition Labels and App Privacy review.
- Better migration handling for future SwiftData model changes.

## License

MIT
