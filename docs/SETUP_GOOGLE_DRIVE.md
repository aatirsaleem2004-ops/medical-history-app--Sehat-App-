# Google Drive Setup Guide

This app stores **all** medical data in your own Google Drive account — there
is no other backend. Follow these steps once; afterwards, signing in from the
app is all it takes.

## What the app requests

- **Scope:** `https://www.googleapis.com/auth/drive.file`
  ("See, edit, create, and delete only the specific Google Drive files you
  use with this app"). The app can only see files **it created** — never your
  whole Drive.
- **Why this scope:** it is the narrowest scope that allows full document
  management. Your existing Drive files stay invisible to the app.

## 1. Create a Google Cloud project

1. Go to [Google Cloud Console](https://console.cloud.google.com/) and sign
   in with the Google account you want to use for storage.
2. Create a new project (any name, e.g. `medical-history-app`).
3. Open **APIs & Services → Library**, search for **Google Drive API**, and
   click **Enable**.

## 2. Configure the OAuth consent screen

1. Go to **APIs & Services → OAuth consent screen**.
2. Choose **External** user type → Create.
3. Fill in app name, user support email, and developer contact email.
4. On the **Scopes** step, add `.../auth/drive.file` (or type it manually).
5. On the **Test users** step, add your own Gmail address while the app is
   in testing mode. (Publishing the app removes this limit but requires
   Google verification for sensitive scopes.)
6. Save. You do **not** need to add any scopes beyond `drive.file`.

## 3. Create OAuth clients

### Android

1. **APIs & Services → Credentials → Create Credentials → OAuth client ID**
   → choose **Android**.
2. Package name: your `applicationId` (default from `flutter create` is
   `com.example.medical_history_app` — check
   `android/app/build.gradle.kts`; change it to your own id before release).
3. SHA-1 certificate fingerprint of your signing key:
   ```bash
   # debug key (development)
   keytool -list -v -keystore ~/.android/debug.keystore \
     -alias androiddebugkey -storepass android -keypass android
   ```
   For release, use the SHA-1 of your upload/play signing key and create a
   **separate** Android OAuth client for it.
4. No client secret is needed on Android — and none is stored in the app.

### iOS

1. Create Credentials → OAuth client ID → **iOS**.
2. Bundle ID: match `ios/Runner.xcodeproj` (default `com.example.medicalHistoryApp`).
3. Google provides a **reversed client ID**
   (`com.googleusercontent.apps.<id>`). Add it to
   `ios/Runner/Info.plist` under `CFBundleURLTypes` so sign-in can return
   to the app:
   ```xml
   <key>CFBundleURLTypes</key>
   <array>
     <dict>
       <key>CFBundleURLSchemes</key>
       <array>
         <string>com.googleusercontent.apps.YOUR_IOS_CLIENT_ID</string>
       </array>
     </dict>
   </array>
   ```

### Web

1. Create Credentials → OAuth client ID → **Web application**.
2. Add your hosting origins to **Authorized JavaScript origins**
   (e.g. `http://localhost:8080` for local testing, plus your production
   domain). Note: `flutter run -d chrome` picks a **random port** by
   default, so either add the exact origin it prints, or pin the port with
   `flutter run -d chrome --web-port 8080` and whitelist that origin.
3. Copy the **Client ID** and paste it into `web/index.html`, replacing the
   entire value `PASTE_YOUR_FULL_WEB_CLIENT_ID_HERE`. Paste it **exactly as
   copied** — it already ends in `.apps.googleusercontent.com`; do not
   append anything, or web sign-in will fail with an invalid-client error:
   ```html
   <meta name="google-signin-client_id"
         content="1234567890-abcdefgh.apps.googleusercontent.com">
   ```

## 4. Connect from the app

1. Run the app and tap **Connect Google Drive** (or open Profile → Google
   Drive section).
2. Choose your Google account and grant the Drive permission when asked.
3. The app automatically creates this folder structure on first connect:
   ```
   MedicalHistoryApp/
     PatientProfiles/  profile.json
     MedicalRecords/   records.json
     Medications/      medications.json
     LabReports/      reports.json
     BloodDonations/  donations.json
     Appointments/    appointments.json
     Vitals/          vitals.json
     Attachments/     attachments.json + uploaded files
   ```
4. Tap **Verify access** in Profile → Google Drive to confirm the folder is
   reachable (it reports how many section folders were found).

## 5. Disconnect / revoke

- **Sign out** (Profile → Google Drive): ends the session on this device.
  Your data stays in Drive; signing in again restores it.
- **Disconnect** (Profile → Google Drive): revokes the app's Drive access
  entirely. You can also revoke anytime at
  https://myaccount.google.com/permissions.

## Deletion policy

- Deleting a **record** removes its entry from the JSON collection file.
- Deleting a **document** moves the Drive file to **trash** *and* removes
  its metadata entry and record reference. Trashed files are recoverable
  from Google Drive trash for 30 days, then permanently deleted by Google.

## Security notes

- No OAuth client secrets, service-account keys, tokens, or folder IDs are
  embedded in the source code. Tokens are held by the `google_sign_in`
  plugin and are never logged.
- Uploaded documents are **never** made public — no share links are
  created.
- Destructive actions always ask for confirmation.
- Error messages shown in the UI never include tokens, file contents, or
  backend details.

## Limitations (honest)

- An internet connection is required: there is no offline mode. If you are
  offline, the app tells you instead of pretending to save.
- The first sync requires an interactive sign-in.
- `drive.file` scope means the app only sees files it created. If you
  manually delete or rename the `MedicalHistoryApp` folder in Drive, the
  app recreates it on next connect (previous data is then unreachable to
  the app — restore from Drive trash if needed).
- Concurrent edits from two devices: last write wins per collection file.
  The app does not merge conflicting edits.
- This app is a personal health companion, not a certified medical device,
  and is not audited for healthcare privacy regulations (e.g. HIPAA).
