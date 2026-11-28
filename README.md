# Calculator

Flutter app for Android 8.0+ and iOS 15+. The offline calculator includes basic and scientific keypads, history, and English and Hindi localization.

## Run locally

Install Flutter 3.50.1, Java 17 and the Android SDK. Use a full Xcode installation for iOS builds.

```sh
flutter pub get
flutter run --flavor dev -t lib/main_dev.dart
```

| Flavor | Android application ID and iOS bundle ID |
| --- | --- |
| dev | `io.github.rahulsh21.calculator.dev` |
| staging | `io.github.rahulsh21.calculator.staging` |
| prod | `io.github.rahulsh21.calculator` |

Each flavor uses the same launcher name and a separate application identity. The entrypoint must match the native flavor.

The files in [env](env) are templates for three independent Supabase projects. After provisioning those projects, copy each example to its corresponding ignored `env/<flavor>.json` file. Pass it via `--dart-define-from-file=env/<flavor>.json` once the backend is integrated. The calculator runs offline without those values.

## Use the calculator

Use the function button to show the scientific keypad in portrait, or rotate to landscape. The scientific keypad includes degree and radian modes and a memory register. History keeps the latest 100 calculations on the device. Settings controls theme and digit grouping.

The engine keeps decimal arithmetic, integer powers, and division exact using BigInt fractions. The display rounds repeating fractions, and trigonometric, logarithmic, and other non-rational calculations use floating-point approximation. Percent is a postfix operator that divides the preceding value by 100.

## Use the converter

Open Converter from the calculator toolbar. Pick a category and two units, then enter an amount. Swap reverses the unit pair. Use the star to save the current pair for quick access.

Physical unit conversions work offline. Currency uses [Frankfurter reference rates](https://frankfurter.dev/), displays the rate date, and reuses a previously fetched rate for that pair when the network is unavailable.

## Verify and build

```sh
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --fatal-infos
flutter test
flutter test integration_test/startup_test.dart --flavor dev -d <device-id>
flutter build apk --release --flavor prod -t lib/main_prod.dart
flutter build ios --release --no-codesign --flavor prod -t lib/main_prod.dart
```

The CI builds are for verification. Android uses debug signing and iOS is unsigned. Store signing is configured before distribution.

Open milestone pull requests into `develop` with Conventional Commit titles. Release commits and milestone tags go on `main`. See the [roadmap](docs/MILESTONES.md) and [architecture](docs/ARCHITECTURE.md).
