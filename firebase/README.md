# Local Firebase acceptance

Verified 12 December 2026: both Firestore/Storage rules tests and both authenticated
visual-search HTTP journeys pass. Firebase Admin verifies genuine Auth emulator
tokens; production middleware and the persistent request limiter remain active.
No rules deployment or production cloud writes occur.

From the project root:

```powershell
& tool/test_firebase.ps1
```

The runner reuses the installed Firebase CLI and portable Java 21 under
`.tooling/firebase-java21` (or Java 21+ already on PATH). Node 22 is used. Local test
packages are locked: rules-unit-testing 5.0.2, Firebase 12.19.0 and patched gRPC
1.13.6. `npm audit` reports zero vulnerabilities. On a clean checkout only, resolve
missing Node test packages with `npm ci` in this directory. Existing Python
packages and Flutter toolchains need no reinstall.

Emulators use `demo-roaye-rules` and loopback ports 19099 (Auth), 18080 (Firestore),
19199 (Storage), 14400 (hub) and 14500 (logging). These avoid an occupied default
Firestore port without stopping existing services. The acceptance runner stops
its owned emulators/backend and removes its temporary emulator account.

Evidence under `../reports/acceptance/`: `firebase_emulators_final.log`,
`emulator_visual_http.json`, `firebase_npm_audit.json`. Emulator success does not
establish production credentials, live account lifecycle or cloud persistence.
Cloud deployment still requires its separate production prerequisites.
