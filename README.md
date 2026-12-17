# Chronos

A Flutter news reader built with Dart and Riverpod. Browse a category, search for a story and save it to a reading list for the current session.

**[Source code](https://github.com/Srujann31/News-app) · [Feed and state](https://github.com/Srujann31/News-app/blob/main/lib/main.dart) · [Screens and interactions](https://github.com/Srujann31/News-app/blob/main/lib/screens.dart)**

## Run locally

Use a Flutter SDK with Dart 3.3 or later in the 3.x series and a configured device or emulator.

```sh
git clone https://github.com/Srujann31/News-app.git
cd News-app
flutter pub get
flutter run
```

The app includes eight sample articles, so you can explore it without a news API key. Images and fonts may need an internet connection.

## Try it

1. Open **Home** and switch categories to filter the feed.
2. Search for `Mars` and open the matching article.
3. Tap the bookmark icon, then find the story under **Saved**. Tap the icon again to remove it.

## How the feed works

`NewsApi` filters the sample stories by category and returns up to five per page after a simulated network delay. Search checks the title, description and category. Riverpod keeps the feed and bookmarks in separate providers, so changing categories preserves the reading list. Restarting the app clears the bookmarks.

Run `flutter analyze` to check the source. The current [test file](https://github.com/Srujann31/News-app/blob/main/test/widget_test.dart) contains a placeholder, so the steps above are the useful checks for the reader flow.
