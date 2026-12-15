# Notice 101

A one-screen school notice board in Flutter. Students see notices in English or Bangla, unread ones stand out, and opening a notice marks it read at once. A failed save rolls back and offers Retry.

## How to run

Needs the latest stable Flutter (Dart 3).

```bash
flutter pub get
dart run build_runner build
flutter run
```

Use a phone or an emulator for the real experience. In a browser, run `flutter run -d web-server --web-port 8080` and open http://localhost:8080.

Run the tests with `flutter test`. `flutter analyze` is clean and the code is formatted with `dart format .`.

## Trying every state

Long-press the **Notices** title to open a small menu with the language switch, dark mode and (in debug builds) two failure switches.

| State | How to see it |
| --- | --- |
| Loading | Start the app. The mock API waits 5 seconds, so the skeletons stay up. |
| Empty | In `lib/features/notices/data/mock_api.dart`, comment out the 4 lines of the `'notices': [...]` entry and uncomment `// 'notices': [],` under them. |
| Error | Turn on airplane mode, then pull to refresh or restart. Retry works after you reconnect. In a browser, use **Fail next load** instead. |
| Save failed | Tap **Fail next save**, then open an unread notice. It closes, turns unread again, and the snackbar offers RETRY. |
| All caught up | Mark everything read, then pick the **Unread** pill. |
| Swipe | Swipe a card either way to mark it read or unread. The snackbar offers UNDO. |

## Project structure

```
lib/
  main.dart                     Dio + mock adapter, providers, router, app
  core/theme.dart               Palette, spacing tokens, light and dark themes
  core/debug.dart               "Fail next load / save" switches
  features/notices/
    domain/                     Notice (freezed) and the repository interface
    data/                       Mock API (Dio adapter) and the repository
    presentation/               Controller (Riverpod), screen and widgets
assets/mock/notices.json        12 fictional notices in English and Bangla
assets/translations/            en.json and bn.json
```

## Key decisions

- **Mock API as a Dio adapter.** The app talks to Dio like it would to a real server, and `MockApi` answers the brief's four calls from the JSON file. Swapping in a real backend means removing one line in `main.dart`. I added `POST /notices/{id}/unread` for swipe and undo.
- **Screens never import the data layer.** The repository interface and its provider live in `domain/`. `main.dart` overrides the provider with the real implementation.
- **Optimistic updates with rollback.** The controller flips the read flag first, saves, and flips it back if the save fails. A map of saves in flight blocks double taps and stops a refresh that lands mid-save from undoing the change.
- **Read state survives restarts.** Read ids are kept in `shared_preferences` and win over the server's flags when the list loads.
- **Matching the wireframe.** Same layout, pills, emoji icons, "New" label, faded read cards and snackbar wording. On wide windows the screen keeps a phone width.
- **Unread without colour alone.** Unread cards have a bold title and a "New" label. Read cards fade back.
- **Light by default.** The wireframe is light, so the app opens light. Dark mode is one tap away in the long-press menu.
- **Delays.** The brief asks for a 5-second load in one place and about half a second in another. Loads wait 5 seconds so the skeletons can be checked. Saves wait 0.6 seconds.
- **Offline check.** On phones the mock does a quick DNS lookup, so turning off the internet shows the error state. Browsers can't do that lookup, so there the debug switch stands in.
- **Generated files are committed** (`*.g.dart`, `*.freezed.dart`), so the project runs without a code-generation step.

## What I cut

- Only the controller has tests. There are no widget or golden tests yet.
- The mock data has only a time of day, so "2 h ago" and "Yesterday" are worked out from it. A time later than now counts as yesterday.
- The Unread pill filters on the device. The mock still answers `GET /notices?filter=unread`.
- Events and Fees have no pills, because the wireframe shows only Exams and Classes.
- The attachment chip copies the link instead of opening it.
- The theme choice isn't saved between launches. The language is.

## With more time

- Widget and golden tests for every state, plus an integration test for the rollback.
- Open attachments in the browser with `url_launcher`.
- Save the theme choice, and follow the device theme as an option.
- Full dates from the server, with Bangla digits in Bangla mode.
- A screen reader pass on Android and iOS.
- Paging and a real backend behind the same repository.

## AI usage

I used Claude (Anthropic) as a coding assistant. Every prompt is in [AI_PROMPTS.md](AI_PROMPTS.md), in order.
