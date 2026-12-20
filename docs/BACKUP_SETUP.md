# Backup setup (owner steps)

File export/import works with no setup. Google Drive backup needs
one-time setup in the owner's Google account — until then the app
says honestly that Drive is not enabled in this build.

1. Google Cloud Console (same project as Firebase): enable the
   **Google Drive API**.
2. OAuth consent screen: External, app name بدّلها / Baddilha, add
   only the scope `https://www.googleapis.com/auth/drive.appdata`.
   While in Testing, add the owner's Google account as a test user.
3. Credentials: create/confirm an **Android** OAuth client with
   package `com.hsmsoftware.baddilha` (verify against
   android/app/build.gradle) and the release + debug SHA-1
   fingerprints, an **iOS** OAuth client with the bundle id, and a
   **Web** OAuth client.
4. Build with the Web client id (public identifier, not a secret):
   `--dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id>`.
   Never put any client secret in the app or the repo.
5. iOS: add the reversed iOS client id URL scheme to Info.plist
   (needs the iOS OAuth client from step 3; do it on the Mac).

Background upload is off by default; the user enables it in
Profile → Backup. It uploads only when a Google account is already
signed in with the appData scope authorized.
