# My Medical History — Flutter App

A calm, Sage Green + White personal health companion. All medical data — records, medications, lab reports, vitals, appointments, blood donations, and documents — is stored in **your own Google Drive** via the official Drive API. There is no other backend.

| Tab | Screen |
| --- | --- |
| Overview | Greeting, emergency medical ID, quick actions, vitals, next appointment, recent activity |
| Timeline | Searchable, filterable chronological history grouped by year, with document attachments |
| Meds | Real dose logging with today's progress ring, category filter, dose log, pharmacy card |
| Lab Reports | Reports with metric editor, PDF/image upload, download/open, metric trends |
| Blood | Red-accented blood section: blood group card, blood tests, donation history |
| Profile & Settings | Patient profile editor, Google Drive connect/verify/sign-out, setup checklist |

## Screenshots

Screenshots on a real phone (demo data):

| Overview | Overview | Medications |
| --- | --- | --- |
| <img src="screenshots/overview-top.jpg" width="150"> | <img src="screenshots/overview.jpg" width="150"> | <img src="screenshots/meds.jpg" width="150"> |

| Blood | Lab Reports |
| --- | --- |
| <img src="screenshots/blood.jpg" width="150"> | <img src="screenshots/labs.jpg" width="150"> |

## Design system

- **Font:** Plus Jakarta Sans (bundled in `assets/fonts`, no network needed)
- **Palette:** Sage Green `#4D7C5B` primary / deep sage `#355E43` on a `#F8FAF8` canvas with white cards; blood red `#B42332` reserved for the blood section and genuine alerts; semantic success/warning/info/error tokens in `lib/theme/app_colors.dart`
- **Shapes:** 24px cards, 16px inputs/buttons, full-pill chips/badges
- **Theme:** centralized `ThemeData` in `lib/theme/app_theme.dart` — app bars, navigation, cards, buttons, inputs, dialogs, chips, snackbars

## Architecture

```
UI (screens/, widgets/, screens/forms/)
  → repositories/ (typed CRUD per domain)
    → services/DriveService (JSON collections + file ops on Drive)
      → services/GoogleAuthService (google_sign_in, drive.file scope)
        → Google Drive: MedicalHistoryApp/ folder tree
state/AppState (ChangeNotifier) holds auth + repositories + connection
status and is exposed via the AppScope InheritedNotifier in main.dart.
```

- Medical data lives **only** in Google Drive (+ in-memory after load).
- `SharedPreferences` holds only the folder-ID cache and last account email.
- One JSON array file per collection (`records.json`, `medications.json`, …); each record has a stable uuid `id`; updates match by id (no duplicates).
- Uploaded documents are real Drive files in `Attachments/`; the `attachments.json` index maps Drive file ids to records.
- Delete policy: records are removed from their collection file; documents are moved to Drive trash **and** unlinked (recoverable for 30 days).
- Typed errors in `lib/core/app_error.dart` with user-safe messages; tokens are never logged.

## Project structure

```
lib/
  main.dart                 # MedicalHistoryApp + AppScope + HomeShell
                            # (bottom nav on mobile, NavigationRail on web ≥800px)
  theme/                    # app_colors, app_text_styles, app_theme
  core/                     # uuid, app_error, file_download (web/mobile)
  models/                   # patient_profile, medical_record, medication,
                            # lab_report, appointment, vital, blood_donation,
                            # attachment (JSON-serializable, uuid ids)
  services/                 # google_auth_service, drive_service
  repositories/             # one typed repository per domain
  state/                    # app_state (ChangeNotifier)
  widgets/                  # app_header, bottom_nav, chips, painters,
                            # state_views, attachment_row, form_fields
  screens/
    overview_screen.dart
    timeline_screen.dart
    medications_screen.dart
    lab_reports_screen.dart
    blood_screen.dart
    profile_settings_screen.dart
    forms/                  # validated create/edit dialogs per domain
docs/
  SETUP_GOOGLE_DRIVE.md     # Google Cloud Console + OAuth setup (required)
test/
  models_test.dart          # JSON round-trip unit tests
assets/fonts/               # Plus Jakarta Sans 400–800
```

## Setup

1. Follow **`docs/SETUP_GOOGLE_DRIVE.md`** — create a Google Cloud project, enable the Drive API, configure the OAuth consent screen, create Android/iOS/Web OAuth clients, and set the web client ID meta tag.
2. Install and verify:
   ```
   flutter pub get
   flutter analyze
   flutter test
   flutter run
   ```
3. In the app, tap **Connect Google Drive**, grant access, then use **Verify access** in Profile → Google Drive to confirm the folder.

No credentials, tokens, or folder IDs are hardcoded — the app creates the `MedicalHistoryApp` folder tree automatically on first connect.

## Commands

| Command | Purpose |
| --- | --- |
| `flutter pub get` | install dependencies |
| `flutter analyze` | static analysis (must be clean) |
| `dart analyze lib` | analyzer on lib only |
| `flutter test` | model JSON round-trip tests |
| `flutter run` | run on a connected device / emulator / browser |

## Notes

- Internet is required — there is no offline mode; the app says so instead of pretending to save.
- Every button and form performs a real Drive operation; when Drive is not connected, screens show an honest "Connect Google Drive" state.
- Not a certified medical device and not audited for healthcare privacy regulations.

## License

MIT — see [LICENSE](LICENSE).
