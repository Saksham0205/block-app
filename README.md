# Block

A Flutter app that blocks distracting apps and websites on a schedule. It runs on **Android** and **Windows**. Rules are stored on your device.

## Features

- **Scheduled blocks:** choose apps and websites, a time slot and the days it repeats. Overnight slots work too.
- **Whole-site blocking:** paste a link and its domain is blocked. When a site has a matching app (such as X or YouTube), the editor offers to block that too.
- **Focus sessions:** switch on a saved block right away for a set time.
- **Pause:** suspend all blocking temporarily; it resumes on its own.
- **Strict mode:** protect changes to your blocks with a 4–8 digit PIN.

## How blocking works

| | Android | Windows |
|---|---|---|
| Apps | An accessibility service shows a block screen over the app | Running processes are closed |
| Websites | The service reads the browser’s address bar; subdomains are included | Entries are added to the system `hosts` file (`www.`, `m.` and `mobile.` only) |
| Requirement | Accessibility service turned on | Block must stay open; website blocking needs administrator rights |

## Getting started

### Prerequisites

- Flutter with Dart 3.13.2 or newer
- JDK 17 and the Android SDK (for Android)
- Visual Studio with “Desktop development with C++” (for Windows)

### Run

```bash
git clone https://github.com/Saksham0205/block-app.git
cd block-app
flutter pub get
flutter run
```

### Build

```bash
flutter build apk       # build/app/outputs/flutter-apk/app-release.apk
flutter build windows
```

The release APK is currently signed with debug keys. Add your own signing config and change the application ID (`com.example.block`) before distributing it.

If the build reports `JAVA_HOME is not set`, point Flutter to your JDK:

```bash
flutter config --jdk-dir="<path-to-jdk-17>"
```

### Android setup

1. Open Block and tap **Turn on**.
2. Enable **Block** in Accessibility settings.
3. If Android marks the setting as restricted (common for sideloaded APKs), open Block’s app info, allow restricted settings from the menu, then try again.

## Privacy

The accessibility service checks which app or website is open, on the device. Nothing on screen is stored or sent anywhere.

## Limitations

- Strict mode protects the Block interface only. It does not stop someone from uninstalling the app or turning off the accessibility service.
- Website blocking on Android depends on the browser exposing its address bar, so some browsers may not be covered.
- iOS and web have no blocking implementation.

## Project structure

```
lib/
  models/     Block rules and installed apps
  screens/    Home, rule editor, app picker, security
  services/   Native bridge and Windows blocker
  state/      Riverpod providers, status, strict mode
  widgets/    Shared UI components
android/app/src/main/kotlin/   Accessibility service and block screen
test/                          Flutter tests
```

## Tests

```bash
flutter test
```