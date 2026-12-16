# Google Play Console Submission Checklist — Biashara Festival (`tz.co.biasharafestival.tbf_mobile`)

## 1. Signed Release Artifacts
- **Play Store Bundle (.aab):** `mobile/build/app/outputs/bundle/release/app-release.aab`
- **Shareable Release APK (.apk):** `mobile/build/app/outputs/flutter-apk/app-release.apk`
- **Upload Keystore (KEEP BACKED UP SECURELY, NEVER COMMIT TO GIT):** `mobile/android/tbf-upload-keystore.jks` + `mobile/android/key.properties`
- **SHA-256 Certificate Fingerprint:** `1B:CD:60:D8:38:C2:92:DD:67:F1:60:71:7D:32:45:79:73:44:8A:CF:80:E1:E8:2B:21:B5:7D:20:C9:89:53:4E`

## 2. Store Listing Graphics Ready (`mobile/play_store_assets/`)
- **App Icon (512x512 PNG):** `icon_512x512.png`
- **Feature Graphic (1024x500 PNG):** `feature_graphic_1024x500.png`

## 3. Store Content & Legal URLs
- **Privacy Policy URL:** `https://biasharafestival.co.tz/privacy.html`
- **Account / Data Deletion URL:** `https://biasharafestival.co.tz/privacy.html` (and in-app: `Account -> Delete Profile & Data`)
- **Support Email / Phone:** `info@biasharafestival.co.tz` / `+255 767 053 250`

## 4. App Content Declarations
- **App Access:** Select *"All or some functionality in my app is restricted"* and enter **one live exhibitor account** registered on `https://biasharafestival.co.tz` (Email/Phone + Password) so Google's reviewer can sign in and test Home, Ticket, and Account.
- **Data Safety:**
  - Data collected: Name (Contact Person), Email Address, Phone Number, Company Info, App/Device Identifier (`tbf_device_id`).
  - Camera permission: Requested strictly at runtime when tapping `Scan QR` (`Booking Ref`); images/videos are never collected, stored, or uploaded.
  - Encrypted in transit (`HTTPS/TLS 1.2+`) and encrypted at rest (`Android Keystore AES-256-GCM`).
  - Users can delete profile & local data in-app or request full deletion via `info@biasharafestival.co.tz`.
  - No third-party ad tracking or data selling.
- **Target Audience:** 18+ Business Exhibitors & Visitors.
