# My Medical History — Sehat App

A Flutter app to keep your medical history in one place — vitals, medications,
lab reports, blood records and appointments. Demo app with sample data.

## Features

- **Overview** — greeting, emergency medical ID (blood type, allergies), vitals (weight, temperature, heart rate, blood pressure), next appointment, recent activity
- **Timeline** — your medical history in order
- **Meds** — medications with doses, schedule and progress, pharmacy details
- **Labs** — lab reports with biomarkers, results and trends
- **Blood** — blood group, blood tests and donation history

## Screenshots

Screenshots on a real phone (demo data):

| Overview | Overview | Medications |
| --- | --- | --- |
| <img src="screenshots/overview-top.jpg" width="150"> | <img src="screenshots/overview.jpg" width="150"> | <img src="screenshots/meds.jpg" width="150"> |

| Blood | Lab Reports |
| --- | --- |
| <img src="screenshots/blood.jpg" width="150"> | <img src="screenshots/labs.jpg" width="150"> |

## Tech

- Flutter (Dart)

## Run

```bash
flutter pub get
flutter run            # phone / emulator
flutter run -d chrome  # browser
flutter test
flutter build apk --release
```

## License

MIT — see [LICENSE](LICENSE).
