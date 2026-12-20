# Social sign-in setup (owner steps — not done yet)

Code is in place; nothing below was performed by the agent (no live
browser/console access). Until these steps are done, Google sign-in
in a build without the client-id define says honestly that it is
not enabled yet, and Apple stays hidden.

## Google (Firebase Auth)
1. Firebase Console → Authentication → Sign-in method → enable
   **Google**, set the support email, save. This creates the Web
   OAuth client automatically.
2. Project settings → Your apps → Android app
   `com.hsmsoftware.baddilha`: add the **debug and release SHA-1**
   (and SHA-256) fingerprints; download the refreshed
   `google-services.json` if prompted.
3. Google Cloud Console (same project): enable nothing extra for
   sign-in itself; for Drive backup see docs/BACKUP_SETUP.md.
4. Build with the Web client id from step 1:
   `--dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id>`.
5. Trial on a real Android phone: new Google account (profile doc
   created), returning account, and an email already registered
   with password (must show the conflict guidance, then linking
   from Profile → Link Google account works).

## Apple
Hidden/disabled until an Apple Developer account exists: enable
Sign in with Apple capability + App ID, create a Services ID + key
for Firebase, add the Apple provider in Firebase Console, then set
`appleSignInEnabled = true` and trial on a real iPhone.
