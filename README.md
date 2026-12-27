# Norm: Open Source Habit Tracker for Android

<p>
  <a href="https://github.com/tusharonly/norm/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/tusharonly/norm" /></a>
  <a href="LICENSE"><img alt="License: GPLv3" src="https://img.shields.io/badge/License-GPLv3-blue.svg" /></a>
  <img alt="Downloads" src="https://img.shields.io/github/downloads/tusharonly/norm/total" />
  <img alt="GitHub stars" src="https://img.shields.io/github/stars/tusharonly/norm" />
</p>

Norm is a simple, open source habit tracker for Android. Tick off your daily habits in one tap, keep your streaks going and see your progress from a home screen widget. It works offline, with no ads and no account.

**Website:** [norm.tusharghige.com](https://norm.tusharghige.com)

<p align="center">
  <a href="https://play.google.com/store/apps/details?id=com.tusharghige.norm"><img alt="Get Norm habit tracker on Google Play" height="70" src="public/get-it-on-google-play.png" /></a>
  <a href="https://github.com/tusharonly/norm/releases/latest"><img alt="Download the Norm APK from GitHub" height="70" src="public/get-it-on-github.png" /></a>
</p>

## Screenshots

<p align="center">
  <img src="public/play-store/1.png" width="24%" alt="Norm habit tracker in dark mode, showing a week of habits" /><img src="public/play-store/2.png" width="24%" alt="Daily habit list where each habit is ticked off with one tap" /><img src="public/play-store/3.png" width="24%" alt="A 48-day streak and a monthly calendar for a reading habit" /><img src="public/play-store/4.png" width="24%" alt="History view showing months of progress for each habit" />
</p>

<p align="center">
  <img src="public/play-store/5.png" width="24%" alt="Home screen widget showing the last seven days of four habits" /><img src="public/play-store/6.png" width="24%" alt="Picking a color and a shape for a habit" /><img src="public/play-store/7.png" width="24%" alt="Setting an 8:00 AM reminder for every day of the week" /><img src="public/play-store/8.png" width="24%" alt="Norm has no ads and no account, is open source and works offline" />
</p>

## Features

- **One-tap habit tracking:** tick off habits in a day, week or history view, and fill in days you missed.
- **Home screen widget:** pick which habits each widget shows, and tick them off without opening the app.
- **Streaks:** see your current and best streak, and look back at each habit on a calendar.
- **Flexible goals:** track daily, weekly or monthly habits, such as going to the gym 3 times a week.
- **Reminders:** get a notification at the time and on the days you choose.
- **Your order:** press and hold a habit to drag it where you want it.
- **Your style:** give each habit a color and a shape, in light or dark mode with Material 3 Expressive.
- **Haptics:** feel each tick and drag, or turn it off in the settings.
- **Import and export:** save your habits to a JSON file and restore them on another phone.

## Privacy

Your habits stay on your phone. Norm has no ads, analytics or accounts, and collects no data. Read the [privacy policy](PRIVACY_POLICY.md).

## Install

Norm needs Android 9 or later.

- **Google Play:** [install Norm](https://play.google.com/store/apps/details?id=com.tusharghige.norm) and get updates automatically.
- **APK:** download it from the [latest release](https://github.com/tusharonly/norm/releases/latest). Most phones need `app-arm64-v8a-release.apk`.

## Build from source

Norm is built with [Flutter](https://flutter.dev/), and its widget with [Jetpack Glance](https://developer.android.com/develop/ui/compose/glance). With Flutter installed and a phone or emulator connected:

```sh
git clone https://github.com/tusharonly/norm.git
cd norm
flutter pub get
flutter run
```

Run the tests with `flutter test`.

## Contributing

Found a bug or have an idea? [Open an issue](https://github.com/tusharonly/norm/issues). Pull requests are welcome too.

## License

Norm is free software under the [GNU General Public License v3.0](LICENSE).
