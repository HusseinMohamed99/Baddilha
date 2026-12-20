# Silent sign-in (passkey) — server setup, not yet live

Status: **client code exists, hidden and disabled.** No button or
wording appears in any auth screen. It activates only when a free
verification server is deployed and the build passes
`--dart-define=PASSKEY_WORKER_URL=https://<worker-host>`.

Why a server is required: Firebase Auth cannot verify WebAuthn
assertions by itself. A small free-tier worker (e.g. Cloudflare
Workers free plan) must:

1. `POST /passkey/register/options` — verify the Firebase ID token
   (Bearer), return WebAuthn registration options (RP id = the
   domain hosting `/.well-known/assetlinks.json` for Android and
   `apple-app-site-association` for iOS, user = Firebase uid).
2. `POST /passkey/register/verify` — verify the attestation, store
   credential id + public key + counter against the uid.
3. `POST /passkey/login/options` — return authentication options
   for a discoverable credential.
4. `POST /passkey/login/verify` — verify the assertion + counter,
   then mint a Firebase custom token (service-account key stays on
   the server only, never in the app/repo) and return
   `{customToken, uid}`.

Owner steps when ready: create the free worker account, deploy the
worker, publish assetlinks/AASA on the portfolio domain, add the
Android release SHA-256 fingerprint, then build with the define
above and trial on a real device before showing any UI.
