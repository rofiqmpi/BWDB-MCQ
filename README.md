# BWDB MCQ — native Android app (Flutter)

প্রতিদিন ২০টা প্রশ্ন। ব্যস। বাংলা, ইংরেজি, গণিত, সাধারণ জ্ঞান — ৫টা করে।
Real native Android app (not a web wrapper), recreating the approved
website design (https://rofiqmpi.github.io/bwdb-mcq/, v43) exactly:
7-colour rainbow gradients, a different gradient style per screen
(home diagonal, Bangla circular, English horizontal, maths swirl,
general-knowledge slanted, result wave), medium-light white veil,
no card boxes, colourful floating text, big translucent `?` texture
on home/quiz and `✓` on result, exact splash image, slim fully-round
glossy 3D pill buttons, round 3D back buttons with centred chevron.

- Package: `com.rofiqmpi.bwdbmcq` · App name: **BWDB MCQ**
- Dependencies: only `shared_preferences` and `http`.

## Offline + daily auto-update architecture

1. **Bundled data** — `assets/days.json` ships inside the APK, so the
   app works fully offline from the first install.
2. **Online refresh** — on launch the app silently fetches
   `https://rofiqmpi.github.io/bwdb-mcq/days.json` (10s timeout).
   New days published there appear with **no reinstall, no app update**.
3. **Cache** — the merged day list is cached in shared_preferences, so
   fetched days stay available offline afterwards.
4. **Failure is silent** — offline/timeout/bad payload simply keeps the
   bundled + cached data.

Progress (answers, flags, best score per day) is stored on-device only.

### Daily cron contract (important)

The daily job that adds a new day must update **both** files in the
`rofiqmpi/bwdb-mcq` repo and publish them:

- `index.html` — the `DAYS` array (website), and
- `days.json` — the same array as plain JSON (this app fetches it).

`days.json` shape: `[{"day":1,"date":"২৯ ডিসেম্বর ২০২৬","questions":
[{"s":"বাংলা","q":"...","o":["...","...","...","..."],"a":1,"e":"..."}]}]`
(`a` = index of the correct option, `e` = Bengali explanation.)

## Build

Flutter is not installed on the dev VM, so the APK is built by GitHub
Actions: `.github/workflows/build-apk.yml` runs on push to `main` or
manual dispatch — `flutter analyze`, `flutter test`, then
`flutter build apk --release --target-platform android-arm64`, uploads
the APK as a workflow artifact and publishes `bwdb-mcq.apk` to the
`v1.0.0` GitHub release for direct download.

The workflow first runs `flutter create --platforms=android` to fill in
generated scaffolding (Gradle wrapper etc.) without overwriting the
committed source/manifest/icons, then removes the duplicate generated
`MainActivity` package.

Release builds currently use debug signing so the APK installs
directly; add a real keystore before any Play Store upload.

## Layout

- `lib/main.dart` — app entry, exact-image splash, silent refresh
- `lib/home_screen.dart` — home + all-days screen
- `lib/quiz_screen.dart` — অনুশীলন/পরীক্ষা modes, dots, flag, streak,
  exam timer, swipe, instant feedback + auto-advance
- `lib/result_screen.dart` — score ring, subject breakdown, wrong review
- `lib/widgets.dart` — rainbow backgrounds, 3D pill/back buttons
- `lib/data_service.dart` — offline-first data + progress store
- `lib/models.dart` — DayData/Question JSON models, Bengali digits
- `assets/` — days.json, splash.png, logo.png
- `android/` — manifest (INTERNET only), launcher icons, splash drawable
