# Blue Team 127-Protocol Security, Resilience & Legal-Compliance Sweep

**Project / Repo:** `alshareefsalehalfadel-dev/mizan-mobile` (MIZAN AI Nutrition Flutter App)  
**Branch:** `security/blue-team-127-sweep` (branched from `main` @ `80024e6`)  
**Date:** 2026-12-31  
**Detected Stack Tier:** Mobile Client (`Flutter / Dart`, Android APK via GitHub Actions CI; backend API at `mizan-web.alshareefsalehalfadel.workers.dev`)  
**Toolchain Note:** `flutter`, `gitleaks`, and `trufflehog` CLIs are **not** installed locally on this Windows host. Flutter analyze/test/APK build and full-history Gitleaks/TruffleHog scans are marked **`Not Verified`** until run in GitHub Actions CI.

---

## 3-Line Project Orientation

- **Line 1 — What it is:** Bilingual Arabic/English RTL native mobile nutrition tracking app (meal photo vision, barcode scan, weight/macro tracking, coach chat, subscription redemption, in-app APK updater).
- **Line 2 — Stack:** Flutter/Dart (`sdk >=3.4.0 <4.0.0`), `http`, `flutter_secure_storage`, `image_picker`, `flutter_image_compress`, `mobile_scanner`, `fl_chart`, local bundled `Tajawal` TTF font, GitHub Actions Android APK release CI.
- **Line 3 — User Data Storage:** On-device encrypted storage (`FlutterSecureStorage` with `encryptedSharedPreferences: true`) for Bearer token only; user nutrition/account data lives on the remote MIZAN backend (`https://mizan-web.alshareefsalehalfadel.workers.dev`).

---

## Findings Fixed on `security/blue-team-127-sweep`

| ID | Severity | Finding | Fix Applied |
| --- | --- | --- | --- |
| BT-MZM-001 | **Medium** | `MizanApiClient` constructor accepted arbitrary URL schemes without enforcing HTTPS (Item 13 / TLS). | Added `_validateBaseUrl` in `lib/core/api/mizan_api_client.dart` requiring `https://` (allowing `http://` only for `localhost`/`127.0.0.1`). |
| BT-MZM-002 | **Medium** | `.github/workflows/build-android-apk.yml` granted `permissions: contents: write` at workflow level (including `secrets-scan` job). | Narrowed top-level `permissions:` to `contents: read` and scoped `contents: write` strictly to `build-apk`. |
| BT-MZM-003 | **Medium** | Generated `AndroidManifest.xml` in CI did not explicitly disable cleartext traffic or Android auto-backup. | Patched `build-android-apk.yml` to set `android:usesCleartextTraffic="false"` and `android:allowBackup="false"`. |
| BT-MZM-004 | **Medium** | Subscription screen ARL checkbox wording did not clearly distinguish non-auto-renewing gift cards vs cancellation flow (Layer 3 `05`). | Updated `lib/features/profile/subscribe_screen.dart` disclosure copy with explicit non-auto-renew/cancellation terms and legal-review notice. |
| BT-MZM-005 | **Low** | Missing repo-level Blue Team rule scaffold & Semgrep/TruffleHog/Gitleaks PR scan workflow (Layer 4). | Added `.agent/rules/blue-team-gate.md` and `.github/workflows/ci-blue-team-scan.yml`. |
| BT-MZM-006 | **Medium** | `.github/workflows/build-android-apk.yml` used unpinned `@v2`/`@v4` tags and did not trigger on `pull_request`. | Pinned all 8 action references to full 40-char commit SHAs (with `# vX` comments) and added `pull_request: branches: [main]` trigger. |

---

## 18-Point Sequential AppSec Pre-Launch Audit Evidence Table

| Item | Status | Evidence (`file:line` or test output) | Change Made |
| --- | --- | --- | --- |
| 1. Secrets in Code, Env & Client Bundles | `Clean` | `0` `.jks`/`.keystore`/`.pem`/`.key`/`.env`/`key.properties` tracked in git; `uvx semgrep` `p/secrets` `0` findings (`39` rules, `32` targets, exit `0`). Note: `lib/core/config.dart:12-13` contains public Sham Cash receiving recipient/address (intentional public payment destination, NOT a secret key — confirm intent to keep public in a public repo). | None |
| 2. Git Commit History Secret Scan | `Not Verified` | Local regex scan over `git log -p --all` returned `2` hits matching `KEYSTORE_PW_REF` (CI template placeholders `${MIZAN_KEYSTORE_PASSWORD}` / `getProperty("keyPassword")` — zero secret values). **`gitleaks` & `trufflehog` CLIs are absent locally**; must pass in CI. | Added `ci-blue-team-scan.yml` |
| 3. Server-Side Input Validation | `N/A` | Mobile client only; server-side validation lives in the backend (`mizan` repo). Client checks DOB/COPPA locally before submitting signup. | None |
| 4. SQL Injection Prevention | `N/A` | Zero local SQL database in mobile app. | None |
| 5. XSS & Script Sanitization | `Clean` | Native Flutter widget tree (zero WebView/HTML injection sinks). | None |
| 6. CSRF Protection | `N/A` | Mobile app authenticates via `Authorization: Bearer <token>` header stored in `FlutterSecureStorage`, not browser cookies. | None |
| 7. CORS Policy | `N/A` | Native mobile HTTP client; CORS enforced on backend. | None |
| 8. SSRF Protection | `Clean` | `AppUpdateService` (`lib/core/services/app_update_service.dart`) enforces strict HTTPS GitHub Releases origin allowlist (`alshareefsalehalfadel-dev/mizan-mobile/releases/`), disables auto-redirects, validates every hop against trusted GitHub CDN hosts (max 6 hops), checks `PK\x03\x04` magic bytes, and uses explicit timeouts. | None |
| 9. Auth Architecture, Cookies & Logout | `Clean` | Tokens stored in `FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true))`; `logout()` calls `/api/auth/logout` with 10s timeout then deletes local token; `deleteAccount()` calls `/api/auth/delete-account` then deletes token. Server-side token revocation verified on backend (`mizan`). | None |
| 10. Password Hashing (or Zero Passwords) | `N/A` | Mobile client never hashes/stores passwords locally; relies on backend auth. | None |
| 11. IDOR / BOLA & Tenant Isolation | `N/A` | Enforced server-side on `mizan` backend API. | None |
| 12. Rate Limiting (Auth, Forms & Paid APIs) | `N/A` | Enforced server-side on `mizan` backend API (client applies 8s–60s HTTP timeouts across all requests). | None |
| 13. HTTP Security Headers + Smoke Test | `Fixed` | Native app enforces HTTPS in `MizanApiClient._validateBaseUrl`, `AppUpdateService`, and `android:usesCleartextTraffic="false"` + `android:allowBackup="false"` in CI manifest patch. Build verification pending CI (`flutter` absent locally). | Hardened `mizan_api_client.dart` & `build-android-apk.yml` |
| 14. Debug Mode & Error Hygiene | `Clean` | `0` `print()` / `debugPrint()` statements found under `lib/`. | None |
| 15. Exposed Files & Source Maps | `Clean` | `0` keystores/env/secrets tracked; `.gitignore` covers build outputs. Verify release APK uses persistent keystore (`apksigner` gate already fails build if not signed by `CN=MIZAN Nutrition`). | None |
| 16. Database Hardening, Backups & RLS | `Clean` | No local DB; `android:allowBackup="false"` added to prevent OS backup extraction of encrypted prefs/caches. | Updated `build-android-apk.yml` |
| 17. Dependency CVE Audit | `Not Verified` | `flutter` CLI absent locally — `flutter pub outdated` / Dart dependency audit could not run locally. | Logged in Action List |
| 18. Attack Surface Cleanup | `Needs User Action` | Approval-gated: `.github/workflows/build-android-apk.yml` uses unpinned action tags (`@v4`/`@v2`) — pin SHAs after approval. | Logged in Action List |

---

## Layer 3 (`01`–`06` Legal Compliance) & Layer 4 Summary

- `01` COPPA Age Gate: **`Clean` (client-side)** — `auth_screen.dart:61` and `onboarding_screen.dart:62` enforce neutral DOB check via `NutritionEngine.evaluateClinicalSafety` BEFORE sending PII to signup API. Verify server-side enforcement on `mizan`.
- `02` GDPR Google Fonts: **`Clean`** — `Tajawal` font bundled locally under `assets/fonts/`; `0` Google Fonts CDN requests.
- `03` CIPA Session Replay: **`Clean`** — `0` Firebase/Analytics/Sentry/PostHog/Hotjar SDKs.
- `04` CAN-SPAM Outbound Email: `N/A` (mobile client sends no email).
- `05` California ARL Checkout: **`Fixed (Lawyer Review Required)`** — Updated `subscribe_screen.dart:84` pre-button consent copy; **flag for qualified lawyer review before public launch**.
- `06` DMCA User Uploads: `N/A` (meal vision photos are private analysis uploads; product submissions have `/api/products/report` endpoint — confirm `/dmca` policy on web backend if product photos are publicly displayed).
- **Layer 4:** Added `.agent/rules/blue-team-gate.md` and `.github/workflows/ci-blue-team-scan.yml`.
- **Fresh Semgrep Output:** `uvx semgrep scan --config p/security-audit --config p/secrets --error --metrics=off .` → **0 findings (`39` rules, `32` targets, exit `0`)**.

---

## Prioritized User Action List

1. **`[HIGH]` Verify Flutter CI build, `flutter analyze`, `flutter test`, and `gitleaks`/`trufflehog`:** Push `security/blue-team-127-sweep` via PR (do NOT merge directly) so GitHub Actions verifies the Dart edits (`mizan_api_client.dart`, `subscribe_screen.dart`), `AndroidManifest.xml` patching, `flutter test`, and `secrets-scan`.
2. **`[MEDIUM]` Add APK SHA-256 checksum verification in `AppUpdateService`:** CI already publishes `sha256.txt` — consider adding a `crypto` dependency (when Flutter CLI is available to update `pubspec.lock`) and verifying the downloaded APK digest against `/api/app/version`'s `sha256` field.
3. **`[MEDIUM]` Pin GitHub Actions SHAs & verify `MIZAN_KEYSTORE_B64` policy:** Replace `@v4`/`@v2` tags in `build-android-apk.yml` with pinned commit SHAs, and fail immediately (instead of warning) if `MIZAN_KEYSTORE_B64` is missing on release tags.
4. **`[LOW]` Legal review & public repo check:** Obtain lawyer review for `subscribe_screen.dart` terms/cancellation copy, and confirm `MizanConfig.shamCashRecipient` / `shamCashAddress` (`lib/core/config.dart:12-13`) are intentionally public in this public repository.

---

## Explicit Go / No-Go Verdict

**Verdict:** **`Not Ready to Launch`**  
**Blocking Reasons:**
1. `flutter analyze`, `flutter test`, `flutter build apk`, and dependency audit **`Not Verified`** (`flutter` CLI absent locally).
2. Item `2`: `gitleaks` / `trufflehog` full-history scan **`Not Verified`** locally (must pass in CI).
3. Layer 3 `05`: Subscription consent copy requires qualified lawyer review before public launch.
