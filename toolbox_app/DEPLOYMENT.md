# Toolbox — Setup & Play Store Deployment Guide

## 0. Reality check on Termux

Flutter's Android build toolchain (Gradle + Android SDK + NDK) is heavy and
**not officially supported inside Termux**. People have gotten partial builds
working with workarounds, but it's fragile and not worth the pain for a
release build. Recommended: build this on a laptop/desktop (Windows, Mac, or
Linux) or in **GitHub Codespaces / Gitpod** (free cloud dev environments you
can reach from your phone's browser) if you don't have a PC available.

## 1. Install prerequisites (one-time, on your build machine)

1. Install Flutter SDK: https://docs.flutter.dev/get-started/install
2. Install Android Studio (gives you the Android SDK + an emulator):
   https://developer.android.com/studio
3. Run `flutter doctor` in a terminal and fix anything it flags red.
4. Accept Android licenses: `flutter doctor --android-licenses`

## 2. Get the project onto your machine

Copy all the files I generated into a folder called `toolbox_app` preserving
the exact folder structure (`lib/`, `android/`, `pubspec.yaml`, etc). Then:

```bash
cd toolbox_app
flutter create . --platforms=android   # regenerates missing scaffold files
                                        # (gradle wrapper, icons, etc) —
                                        # safe to run, it won't overwrite
                                        # the files I already wrote
flutter pub get
```

**Before continuing**, open `android/app/build.gradle` and change every
occurrence of `com.yourcompany.toolbox_app` to your own reverse-domain app
ID, e.g. `com.johndoe.toolbox`. This ID is **permanent** once published —
you cannot change it later without publishing as a brand new app.

## 3. Add an app icon (Play Store requires a real one, not the default)

Easiest: use https://icon.kitchen or https://appicon.co — upload one image,
download the generated Android icon set, and drop the files into
`android/app/src/main/res/mipmap-*/` (replacing the defaults `flutter create`
generated).

## 4. Run it on your own phone first (sideload, no store needed yet)

1. On your Android phone: Settings → About Phone → tap "Build number" 7
   times to enable Developer Options → enable "USB debugging."
2. Plug phone into your build machine via USB, accept the debugging prompt.
3. Run:
   ```bash
   flutter devices        # confirm your phone shows up
   flutter run --release
   ```
   This installs a real release-mode build directly onto your phone — you
   can use it immediately without any store. Good for testing everything
   works before you bother with Play Store submission.

## 5. Test checklist before release (do this for real, on a physical device)

- [ ] Compress a large photo — confirm output is smaller and opens correctly
- [ ] Compress a video — confirm it plays and file size dropped
- [ ] Convert an MP4 with audio to MP3 — confirm the MP3 plays
- [ ] Convert a JPG to PDF — confirm PDF opens and image isn't distorted
- [ ] Convert a .txt file to PDF — confirm text is legible
- [ ] Speech-to-text: tap mic, speak, confirm words appear and Copy works
- [ ] Text-to-speech: type text, tap Play, confirm audio plays; tap Save,
      confirm a file appears and opens
- [ ] Deny microphone permission when prompted — confirm the app shows a
      clear message instead of crashing
- [ ] Test on Android 13+ device/emulator specifically (scoped storage
      behaves differently than older Android)
- [ ] Rotate the phone during a long video compression — confirm it doesn't
      crash or lose progress

## 6. Create a signing key (required — Play Store will not accept unsigned
   or debug-signed APKs)

```bash
keytool -genkey -v -keystore ~/toolbox-release-key.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias toolbox
```

You'll be prompted for passwords and identity info. **Save the keystore
file and passwords somewhere safe and permanent** — if you lose this, you
can never update your app again; you'd have to publish as a new app from
scratch.

Create `android/key.properties` (do NOT commit this to any public git repo):

```
storePassword=<your keystore password>
keyPassword=<your key password>
keyAlias=toolbox
storeFile=/absolute/path/to/toolbox-release-key.jks
```

That's it — `android/app/build.gradle` already reads `key.properties`
automatically and signs release builds with it. Before you create this
file, `flutter run --release` still works fine using debug signing;
once `key.properties` exists, release builds switch to your real key.

## 7. Build the release bundle

Play Store requires an **AAB** (Android App Bundle), not a raw APK:

```bash
flutter build appbundle --release
```

Output lands at `build/app/outputs/bundle/release/app-release.aab`.

## 8. Play Console setup (one-time)

1. Go to https://play.google.com/console, pay the one-time $25 registration
   fee, verify your identity (Google now requires this — can take a few
   days, start it early).
2. Create a new app → fill in name, description, category.
3. **Privacy Policy (mandatory)**: your app requests microphone access, so
   Google requires a published, publicly-accessible privacy policy URL.
   Even a simple static page works — GitHub Pages is free. It must state
   what data you collect (for this app: none is transmitted anywhere,
   everything is on-device — say exactly that).
4. Fill out the **Data Safety** form truthfully: since this app does
   everything on-device and sends nothing to a server, you'll mark
   "No data collected" for most categories — but you must still list mic
   access and explain it's used locally for transcription only.
5. Upload the `.aab`, screenshots (take these from your phone during
   testing — Play Store requires at least 2), a feature graphic (1024x500
   image, make one in Canva), and app icon (512x512).
6. Submit for review. First-time app reviews can take a few days to ~2
   weeks.

## 9. Common rejection reasons to avoid

- Missing/invalid privacy policy → rejected instantly if you request mic
  permission (which this app does).
- Requesting `MANAGE_EXTERNAL_STORAGE` without strong justification → this
  app deliberately avoids that permission, don't add it.
- Crashes on Android 13+ due to scoped storage assumptions → tested for in
  the checklist above, but re-verify on a real API 33+ device.
- App icon still the default Flutter icon → will get flagged in review.

## 10. Updating the app later

Bump `version:` in `pubspec.yaml` (e.g. `1.0.0+1` → `1.0.1+2` — the number
after `+` must always increase), rebuild the `.aab`, upload it as a new
release in Play Console. It reuses your existing signing key automatically
as long as you kept `key.properties` and the `.jks` file.
