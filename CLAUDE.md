# CLAUDE.md

This repository holds the code for an idle mobile game inspired by Idle Obelisk
Miner.

- **Engine:** Flutter with Flame
- **Platforms:** Android, iOS and web. Web is mainly for testing.
- **Goal:** a released game

- Work directly in `main` for now, as the shared rules say.
- The shared rules, `PLANNING.md`, `TODO.md` and `QUESTIONS.md` live in
  `../idle_mobile_dev`. Do not create copies of them here.

Shared rules: @../idle_mobile_dev/CLAUDE.md

## Specific to this repository

| Task | Command |
| --- | --- |
| Install dependencies | `flutter pub get` |
| Run in the browser | `flutter run -d chrome` |
| Static analysis | `flutter analyze` |
| Tests | `flutter test` |
| Format | `dart format lib test` |

- `lib/main.dart` only starts the app. Game code goes in `lib/game/`:
  - `balance.dart`: every number that affects difficulty or pacing.
  - `model/`: the rules, in plain Dart without Flame, so they can be tested alone.
    Monsters are in `model/monster.dart`: each kind in four colours, with its
    own 13 stages. What they drop are materials, in `model/game_material.dart`.
    Each kind of monster drops its own material, such as gel from slimes.
    A new kind needs its monsters, materials, stats in `balance.dart`, art in
    `pixel_art.dart` and drawing in `components/monster_component.dart`,
    and four new ores with their names, colours and digging times.
  - `components/`: how things are drawn. Pixel art is text in `pixel_art.dart`.
  - `model/transmuter.dart` and `ui/transmutationist_view.dart`: the
    transmutationist, which turns each material into orbs of that material.
    Orbs unlock in the order of `GameMaterial`, and prices follow that order,
    so a new kind of monster adds its materials at the end.
    It was the blacksmith, with smelting, furnaces and bars, before save
    versions 8 and 9; old saves still load. Prices are a `Price`: one or more
    `Cost`s paid together.
  - `model/mine.dart` and `ui/mine_view.dart`: the mine, where miners
    dig ore at depths. Ores are in `model/ore.dart`, one for each material
    and in the same order, so a new kind of monster adds four ores too. Its
    button is where the blacksmith's was. The blacksmith opens from inside
    the mine: `model/forge.dart` and `ui/blacksmith_view.dart`. Its forges smelt
    bars from ore and orbs, and bars pay for smithing upgrades in `Progress`.
    The first depth of each ore after copper needs a lantern from the
    blacksmith. Rich veins and events are in `Mine` too; their small games are
    in `ui/mine_event_panel.dart`, and the banner in `ui/mine_banner.dart`. Upgrade rows shared by the sub-games are in `ui/upgrade_row.dart`.
  - `ui/`: popups, built as Flutter widgets and shown as Flame overlays. They
    are registered in `IdleGame.widgetFor`. Menus with many options go here,
    not on the main screen.
  - New things that open at a player level go in `model/unlock.dart`, with
    their popup text and destination in `unlockInfo` in `ui/unlock_popup.dart`.
  - `idle_game.dart`: connects the two. The view is always 360 x 640.
  - `save_store.dart`: saves to the device with `shared_preferences`, every
    2 seconds and when the app is put away. The save format is in
    `model/game_save.dart`. Change its version when the format changes.
- Debug builds, which `flutter run` makes, have testing tools that release
  builds never show: a speed button in the top bar (x1, x5, x20), a
  "+1h" button that plays one hour away, as if the app had been closed, and
  an "Ev" button that starts a rich vein or any event in the mine. See
  `IdleGame.testingTools`.
- Run the formatter, analysis and tests before committing.
- The app ID uses the placeholder `com.example`. It must be replaced before the
  first app store upload.
