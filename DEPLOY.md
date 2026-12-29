# CricPulse — Deployment & Store Release Guide

## 1. Run Immediately (Zero-Config MockLocalBackend)

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run --dart-define=USE_MOCK_BACKEND=true
```

## 2. Connect Free Supabase Backend (Optional — 5 Minutes)

1. Create a free project at https://supabase.com.
2. Open **SQL Editor** and run [`supabase/schema.sql`](supabase/schema.sql).
3. Copy your **Project URL** and **Anon Public Key** from **Project Settings → API**.
4. Run or build with:

```bash
flutter run \
  --dart-define=USE_MOCK_BACKEND=false \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY \
  --dart-define=PUBLIC_WEB_URL=https://your-domain.web.app
```

## 3. Deploy Live Public Web Portal & OBS Overlay (Zero Cost)

### Build Production Bundle
```bash
flutter build web --release \
  --dart-define=USE_MOCK_BACKEND=true
```

### Option A: Firebase Hosting (Free Spark Plan)
```bash
npm install -g firebase-tools
firebase login
firebase init hosting   # select existing firebase.json (public: build/web)
firebase deploy --only hosting
```

### Option B: Vercel (Free Hobby Plan)
```bash
npm install -g vercel
vercel --prod
```

### Option C: Cloudflare Pages (Free Tier)
```bash
npx wrangler pages deploy build/web --project-name=cricpulse
```

### OBS Studio / YouTube Live Ticker Source
Add a **Browser Source** pointing to:
- Transparent overlay: `https://<your-domain>/#/overlay/<matchId>`
- Green-screen chroma overlay: `https://<your-domain>/#/overlay/<matchId>?chroma=1`
Set width `1280`, height `140` (or `1920x180`).

## 4. Build Google Play Store Artifact (`.aab`)

```bash
# 1. Generate release keystore once:
keytool -genkey -v -keystore android/app/upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias cricpulse-release

# 2. Copy template and fill credentials:
cp android/key.properties.example android/key.properties

# 3. Build signed App Bundle with R8 shrinking:
flutter build appbundle --release \
  --dart-define=USE_MOCK_BACKEND=false \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```
Output: `build/app/outputs/bundle/release/app-release.aab`

## 5. Build Apple App Store Artifact (`.ipa`)

```bash
# Unsigned CI archive (works on macOS without signing certs):
flutter build ipa --release --no-codesign \
  --dart-define=USE_MOCK_BACKEND=false \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY

# Signed App Store Connect upload (with Apple Developer Team configured in Xcode):
flutter build ipa --release \
  --export-options-plist=ios/ExportOptions.plist
```
Output: `build/ios/ipa/*.ipa`
