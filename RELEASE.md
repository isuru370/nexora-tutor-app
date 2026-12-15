# Nexora Tutor: putting the app on Google Play

The release build talks to **https://tutor.nexorait.lk** by itself
(`lib/core/config/api_config.dart`). Put the server live first (`DEPLOY.md`
in the server repo).

---

## 1. Make the upload key (once, keep it safe)

Windows PowerShell, in the app folder:

```powershell
keytool -genkey -v -keystore $env:USERPROFILE\nexora-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias nexora
```

(`keytool` comes with Android Studio: `C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe`)

Then make `android\key.properties` (it is in `.gitignore`, never commit it):

```properties
storePassword=THE_PASSWORD
keyPassword=THE_PASSWORD
keyAlias=nexora
storeFile=C:\\Users\\Hp\\nexora-upload.jks
```

**Back up `nexora-upload.jks` and the password** (Google Drive / a USB). If they
are lost you need Google support to reset the upload key.

## 2. Build

Raise the number in `pubspec.yaml` for every upload (`version: 1.0.0+1` →
`1.0.1+2`; the number after `+` must always go up).

```powershell
flutter clean
flutter pub get
flutter build appbundle --release
```

The file to upload: `build\app\outputs\bundle\release\app-release.aab`

To try the release build on your phone first:

```powershell
flutter build apk --release
flutter install --release
```

## 3. Before uploading, on the live server

- `https://tutor.nexorait.lk/privacy` and `https://tutor.nexorait.lk/delete-account` open.
- A **review login** for Google: in the server `.env` set a number that is not a
  real tutor and a fixed code, e.g.

  ```
  OTP_TEST_NUMBERS=0700000001
  OTP_TEST_CODE=246810
  ```

  then `php artisan optimize`. Approve that tutor in `/admin` and add a few demo
  classes and students. Remove it after the review if you like.

## 4. Google Play Console

Create the app: **Nexora Tutor**, App, Free.

### Store listing
| Field | What to put |
|---|---|
| App name | Nexora Tutor |
| Short description | Classes, students, QR attendance and class fees for private tutors. |
| Full description | Nexora Tutor helps private tutors run their classes: students with QR ID cards, attendance by scanning the card (works without internet), monthly or per-day class fees with receipts, SMS to parents, schedule, expenses and reports (PDF / Excel). |
| App icon (512×512) | `assets/icon/play_store_512.png` |
| Feature graphic (1024×500) | `assets/icon/play_feature_1024x500.png` |
| Phone screenshots | at least 2 (dashboard, attendance scan, class fees, class report) |
| Category | Education |
| Email / website | your NexoraIT email, https://tutor.nexorait.lk |
| Privacy policy | https://tutor.nexorait.lk/privacy |

### App content
- **App access:** "All or some functionality is restricted" → give the review
  number and code from step 3 ("Log in: mobile 0700000001, code 246810").
- **Ads:** No ads.
- **Content rating:** questionnaire → Education / reference, no violence etc.
- **Target audience:** 18 and over (the app is for tutors, not children).
- **Data safety:**
  - Collects data: **Yes**. Encrypted in transit: **Yes**. Users can ask to delete: **Yes**
    (https://tutor.nexorait.lk/delete-account).
  - Personal info: Name, Email, Phone number, Address (tutor's and students') →
    *App functionality*, *Account management*. Not shared, not optional for the account.
  - Photos: Photos (student / profile photos, optional) → *App functionality*.
  - Financial info: "Other financial info" (class fee payments and receipts) → *App functionality*.
  - App activity / other: none. Location: none. Not sold. No ads.
  - Data shared with third parties: **No** (SMS / email providers work for us: "service providers" are not "sharing").
- **Account deletion:** In the app (My profile → Delete my account) and the web
  link https://tutor.nexorait.lk/delete-account.
- **Government / financial features:** none.

### Release
1. **Testing → Internal testing** → create a release → upload the `.aab` → add your
   own Gmail as a tester → install from the Play link and check everything.
2. A new personal developer account must run a **closed test with 12+ testers for
   14 days** before production. Add tutors you know as testers.
3. **Production** → create a release with the same `.aab` → send for review.

## 5. Updating later

1. Change the code, raise `version` in `pubspec.yaml`.
2. `flutter build appbundle --release`
3. Play Console → Production → Create new release → upload → roll out.

## Check list

- [ ] `android/key.properties` and the `.jks` backed up (not in git)
- [ ] Release build logs in to https://tutor.nexorait.lk
- [ ] Attendance scan, class fees, receipt, reports (Share PDF) work on the release build
- [ ] Privacy and delete-account links open
- [ ] Review login works, and its tutor is approved
