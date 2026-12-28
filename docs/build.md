# MathTok development

This repository contains the shared Flutter source and the original Hebrew lessons. The media, practice questions and progress tracking work offline. There is no server or user account. The share sheet exports one selected video.

## Run locally

The iOS version was built with Flutter 3.50.4 and Xcode 27.3. The application targets iOS 15 and newer. In a fresh checkout run the following commands.

```sh
flutter pub get
flutter analyze
flutter test
flutter devices
```

For the simulator, boot an iPhone simulator, then use `flutter run -d <simulator-id>`. For an iPhone, open `ios/Runner.xcworkspace` in Xcode, select your own development team and a unique bundle identifier under Signing & Capabilities. Connect your iPhone and run `flutter run --release -d <device-id>`. Use a local checkout outside synced folders if signing rejects Finder metadata.

A personal development build needs periodic signing through Xcode. See [Apple membership comparison](https://developer.apple.com/support/compare-memberships/) and [iOS setup](https://docs.flutter.dev/platform-integration/ios/setup). Do not publish signed personal builds or account details.

## Content

Each entry in `Media/lessons.json` has matching numbered MP4 and JPG files. Odd IDs are calculus and even IDs are discrete mathematics. `answer` is a zero-based option index. Each video is 720 × 1280 and lasts 20 seconds.

Rubik is bundled under the SIL Open Font License. See [OFL.txt](../assets/OFL.txt).
