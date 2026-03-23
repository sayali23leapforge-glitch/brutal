DREAM FLOW FLUTTER - QUICK START GUIDE
=====================================

## ⚡ Get Running in 5 Minutes

### Step 1: Open Terminal/Command Prompt

Navigate to the project:
```
cd "d:\Design Dream Flow Mobile UI\dreamflow_flutter"
```

### Step 2: Install Dependencies (1 minute)

```
flutter pub get
```

This downloads all required packages (get, intl, cupertino_icons).

### Step 3: Run the App (2 minutes)

**On Emulator:**
```
flutter run
```

**On Physical Device (connected via USB):**
```
flutter run --release
```

### Step 4: Test the App (2 minutes)

You should see:
1. **Splash Screen** - Black background with animated logo (3 seconds)
2. **Auth Screen** - Sign up or log in
3. **Create Profile** - Add 6+ photos, info
4. **Main App** - Tab navigation with all features

---

## 📱 What to Test

### Splash Screen
- [ ] Logo animates smoothly
- [ ] Auto-transitions after 3 seconds

### Auth Screen
- [ ] Toggle between Email/Phone
- [ ] Enter email + password
- [ ] OTP screen appears for phone
- [ ] Form validation works

### Create Profile
- [ ] Add 6 photos to grid
- [ ] Enter username
- [ ] Pick birthdate
- [ ] Age displays correctly
- [ ] Submit works

### Rate Screen
- [ ] Profile card displays
- [ ] Swipe through photos
- [ ] Rating slider works
- [ ] Submit button works
- [ ] Daily count updates

### Chat Screen
- [ ] List of followers shows
- [ ] Search filters results
- [ ] Tap to open chat
- [ ] Messages appear
- [ ] Send button works

### Settings
- [ ] All menu items visible
- [ ] Delete profile works (logs out)

---

## 🏗️ Project Structure

```
dreamflow_flutter/
├── lib/
│   ├── screens/          ← All 11 screens
│   ├── controllers/      ← State management
│   ├── models/           ← Data classes
│   ├── theme/            ← Colors & fonts
│   └── main.dart         ← App entry
├── assets/images/        ← Add images here
├── pubspec.yaml          ← Dependencies
└── README.md             ← Full docs
```

---

## 🎨 Design Details

**Colors:**
- Black: #030213
- Grays: #F3F3F5 → #717182
- Red (delete): #D4183D

**Fonts:**
- All Material Design
- Weights: Regular, Semibold, Bold

---

## 🚀 Build for Distribution

### Build APK (for Android):
```
flutter build apk --release
```
Output: `build/app/outputs/apk/release/app-release.apk`

### Install on Device:
```
adb install build/app/outputs/apk/release/app-release.apk
```

### Build for iOS:
```
flutter build ios --release
```

---

## 🔧 Troubleshooting

**Flutter not found:**
- Add Flutter to PATH or use full path: `C:\flutter\bin\flutter`

**Pub get fails:**
- Check internet connection
- Run `flutter clean && flutter pub get`

**App crashes:**
- Run `flutter run` (debug) to see error messages
- Check device/emulator is compatible (API 21+)

**No devices:**
- `flutter devices` to list available devices
- Start emulator or connect physical device

---

## 📚 Key Files to Know

- `lib/main.dart` - App startup
- `lib/controllers/app_controller.dart` - State management
- `lib/screens/*/` - Each screen file
- `lib/theme/app_theme.dart` - Colors & styling
- `pubspec.yaml` - Dependencies

---

## ✅ Verification

Run analysis to check code quality:
```
flutter analyze
```

---

## 📞 Need Help?

- Flutter Docs: https://flutter.dev/
- GetX Docs: https://github.com/jonataslaw/getx
- Material Design: https://material.io/

---

## 🎯 Next Steps

1. ✅ Run the app
2. ✅ Test all screens
3. ✅ Build APK for your device
4. ✅ Customize as needed
5. ✅ Deploy to Play Store

---

**Status:** ✅ Ready to Run
**Time to First App:** ~5 minutes
**Device Support:** Android 5.0+, iOS 11+

Happy coding! 🚀
