import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/widgets.dart' show AppLifecycleState, Widget;

import 'balance.dart';
import 'components/character_component.dart';
import 'components/finger_area.dart';
import 'components/floating_text.dart';
import 'components/game_button.dart';
import 'components/health_bar.dart';
import 'components/pixel_art.dart';
import 'components/monster_component.dart';
import 'components/stage_background.dart';
import 'format.dart';
import 'model/battle.dart';
import 'model/game_save.dart';
import 'model/level.dart';
import 'model/mine.dart';
import 'model/offline.dart';
import 'model/progress.dart';
import 'model/slime_color.dart';
import 'model/unlock.dart';
import 'model/upgrade.dart';
import 'save_store.dart';
import 'ui/blacksmith_view.dart';
import 'ui/mine_banner.dart';
import 'ui/mine_view.dart';
import 'ui/transmutationist_view.dart';
import 'ui/resources_popup.dart';
import 'ui/stats_popup.dart';
import 'ui/testing_popup.dart';
import 'ui/unlock_popup.dart';
import 'ui/upgrades_popup.dart';
import 'ui/welcome_back_popup.dart';

/// Draws a [Battle], lets the player control it, and saves the game.
class IdleGame extends FlameGame {
  IdleGame({
    GameSave? save,
    this._store,
    Battle? battle,
    Random? random,
    bool? testingTools,
    DateTime Function()? clock,
  }) : testingTools = testingTools ?? kDebugMode,
       _clock = clock ?? DateTime.now,
       progress = save?.progress ?? Progress(),
       battle = battle ?? Battle(),
       _save = save,
       _random = random ?? Random(),
       super(
         // The same portrait view on every screen, with bars around it if needed.
         camera: CameraComponent.withFixedResolution(
           width: _width,
           height: _height,
         ),
       );

  /// The game with its popups, ready to be shown.
  static Widget widgetFor(IdleGame game) => GameWidget<IdleGame>(
    game: game,
    overlayBuilderMap: {
      UpgradesPopup.id: (context, game) => UpgradesPopup(game: game),
      ResourcesPopup.id: (context, game) => ResourcesPopup(game: game),
      StatsPopup.id: (context, game) => StatsPopup(game: game),
      UnlockPopup.id: (context, game) => UnlockPopup(game: game),
      WelcomeBackPopup.id: (context, game) => WelcomeBackPopup(game: game),
      TransmutationistView.id: (context, game) =>
          TransmutationistView(game: game),
      ResourcesPopup.transmutationistId: (context, game) =>
          ResourcesPopup(game: game, withOrbs: true),
      MineView.id: (context, game) => MineView(game: game),
      ResourcesPopup.mineId: (context, game) =>
          ResourcesPopup(game: game, withOres: true),
      BlacksmithView.id: (context, game) => BlacksmithView(game: game),
      ResourcesPopup.blacksmithId: (context, game) => ResourcesPopup(
        game: game,
        withOrbs: true,
        withOres: true,
        withBars: true,
      ),
      // Last, so it shows over everything else.
      MineBanner.id: (context, game) => MineBanner(game: game),
      TestingPopup.id: (context, game) => TestingPopup(game: game),
    },
  );

  static const double _width = 360;
  static const double _height = 640;
  static const double _topBar = 34;
  static const double _bottomBar = 594;
  static const double _saveInterval = 2;

  /// Longer frames are cut short, so the game does not race ahead after the
  /// app was in the background. Offline progress comes later.
  static const double _maxFrame = 0.25;

  static const Color _ink = Color(0xFF4A3A34);
  static const Color _goldInk = Color(0xFFA8740A);

  final Progress progress;
  final Battle battle;
  final GameSave? _save;
  final SaveStore? _store;
  final Random _random;

  /// The time now. Tests give their own.
  final DateTime Function() _clock;

  /// The time of the last frame, to notice when the app was away.
  DateTime? _lastFrame;

  /// What was earned the last time the game was away.
  OfflineReport? offlineReport;

  /// Tools for testing, such as the speed button. On in debug builds, which
  /// `flutter run` makes, and never in release builds for the stores.
  final bool testingTools;

  /// How many times faster than normal the battle runs. Only the speed button
  /// changes it.
  int speed = 1;
  static const List<int> testingSpeeds = [1, 5, 20];

  final Map<Enemy, MonsterComponent> _slimes = {};
  late final CharacterComponent _character;
  late final FingerArea _finger;
  late final TextComponent _stageText;
  late final TextComponent _playerLevelText;
  late final TextComponent _healthText;
  late final TextComponent _defeatText;
  late final TextComponent _goldText;
  double _saveTimer = _saveInterval;

  /// The player level last shown, to notice a level up.
  int _playerLevel = 1;

  /// What opened and has not been shown yet, oldest first.
  final List<Unlock> _pendingUnlocks = [];

  /// The unlock in the unlock popup.
  Unlock? get shownUnlock => _pendingUnlocks.firstOrNull;

  /// The event the mine banner tells about.
  MineEvent? bannerEvent;

  /// For chance in the popups, such as which eyes are the lost kitten's.
  Random get random => _random;

  @override
  Color backgroundColor() => _ink;

  @override
  Future<void> onLoad() async {
    camera.viewfinder.anchor = Anchor.topLeft;

    _applyProgress();
    final save = _save;
    if (save != null) {
      battle.restoreRun(
        level: save.level,
        highestLevel: save.highestLevel,
        health: save.health,
        auto: save.auto,
      );
      final savedAt = save.savedAt;
      if (savedAt != null) {
        catchUp(_clock().difference(savedAt));
      }
    }

    progress.mine.onEvent = _showMineBanner;

    _character = CharacterComponent(battle, position: Vector2(_width / 2, 530));
    _finger = FingerArea(
      radius: () => progress.heroValueOf(HeroUpgrade.fingerSize),
      position: Vector2(0, _topBar),
      size: Vector2(_width, _bottomBar - _topBar),
    )..priority = 5;
    _healthText = _text(13, Vector2(_width / 2, 562));
    _defeatText = _text(32, Vector2(_width / 2, 200));
    _goldText = _text(16, Vector2(34, _topBar / 2), anchor: Anchor.centerLeft);
    _playerLevelText = _text(14, Vector2(_width / 2, 11));
    const barMiddle = (_bottomBar + _height) / 2;
    _stageText = _text(13, Vector2(63, barMiddle));
    _playerLevel = progress.playerLevel.level;

    await world.addAll([
      StageBackground(
        kind: () => Level(battle.level).kind,
        size: Vector2(_width, _height),
      ),
      _barBackground(Rect.fromLTWH(0, 0, _width, _topBar)),
      _barBackground(
        Rect.fromLTWH(0, _bottomBar, _width, _height - _bottomBar),
      ),
      _PixelIcon(coinArt, coinPalette, position: Vector2(10, 9)),
      _goldText,
      _playerLevelText,
      HealthBar(
        fraction: () => progress.playerLevel.fraction,
        color: const Color(0xFF8FDCC2),
        position: Vector2(_width / 2, 21),
        size: Vector2(80, 8),
        anchor: Anchor.topCenter,
      ),
      // Tapping the player level shows all the stats.
      TapArea(
        position: Vector2(_width / 2, 0),
        size: Vector2(96, _topBar),
        anchor: Anchor.topCenter,
        onPressed: () => overlays.add(StatsPopup.id),
      ),
      GameButton(
        art: gelArt,
        artPalette: MonsterComponent.paletteFor(SlimeColor.green),
        position: Vector2(_width - 6, _topBar / 2),
        size: Vector2(36, 28),
        anchor: Anchor.centerRight,
        onPressed: () => overlays.add(ResourcesPopup.id),
      ),
      if (testingTools)
        GameButton(
          label: () => 'Ev',
          fontSize: 11,
          position: Vector2(96, _topBar / 2),
          size: Vector2(34, 24),
          anchor: Anchor.centerLeft,
          // Starts a rich vein or an event in the mine.
          onPressed: () => overlays.add(TestingPopup.id),
        ),
      if (testingTools)
        GameButton(
          label: () => '+1h',
          fontSize: 11,
          position: Vector2(_width - 92, _topBar / 2),
          size: Vector2(38, 24),
          anchor: Anchor.centerRight,
          // Pretends the app was closed for an hour.
          onPressed: () => catchUp(const Duration(hours: 1)),
        ),
      if (testingTools)
        GameButton(
          label: () => 'x$speed',
          fontSize: 12,
          position: Vector2(_width - 48, _topBar / 2),
          size: Vector2(40, 24),
          anchor: Anchor.centerRight,
          highlighted: () => speed > 1,
          onPressed: () => speed =
              testingSpeeds[(testingSpeeds.indexOf(speed) + 1) %
                  testingSpeeds.length],
        ),
      _finger,
      _character,
      HealthBar(
        fraction: () => battle.health / battle.maxHealth,
        position: Vector2(_width / 2, 536),
        size: Vector2(140, 12),
        anchor: Anchor.topCenter,
      ),
      _healthText,
      _defeatText,

      // The bottom bar: stage down, stage, stage up, Auto, and the menus.
      GameButton(
        icon: ButtonIcon.down,
        position: Vector2(4, barMiddle),
        size: Vector2(30, 32),
        anchor: Anchor.centerLeft,
        enabled: () => battle.canGoDown,
        onPressed: battle.goDown,
      ),
      _stageText,
      GameButton(
        icon: ButtonIcon.up,
        position: Vector2(92, barMiddle),
        size: Vector2(30, 32),
        anchor: Anchor.centerLeft,
        enabled: () => battle.canGoUp,
        onPressed: battle.goUp,
      ),
      GameButton(
        label: () => 'Auto',
        fontSize: 12,
        position: Vector2(126, barMiddle),
        size: Vector2(46, 32),
        anchor: Anchor.centerLeft,
        highlighted: () => battle.auto,
        enabled: () => battle.phase != BattlePhase.defeated,
        onPressed: () => battle.auto = !battle.auto,
      ),
      GameButton(
        art: upgradesIconArt,
        position: Vector2(176, barMiddle),
        size: Vector2(42, 32),
        anchor: Anchor.centerLeft,
        // Stands out when there is something to buy.
        highlighted: () => Upgrade.values.any(progress.canBuy),
        onPressed: () => overlays.add(UpgradesPopup.id),
      ),
      GameButton(
        art: flaskIconArt,
        position: Vector2(222, barMiddle),
        size: Vector2(42, 32),
        anchor: Anchor.centerLeft,
        locked: () => progress.playerLevel.level < Balance.transmutationistLevel
            ? 'Lv ${Balance.transmutationistLevel}'
            : null,
        onLocked: () =>
            _notice('Unlocks at Lv ${Balance.transmutationistLevel}'),
        onPressed: () => overlays.add(TransmutationistView.id),
      ),
      // The blacksmith will open from inside the mine.
      GameButton(
        art: pickaxeIconArt,
        position: Vector2(268, barMiddle),
        size: Vector2(42, 32),
        anchor: Anchor.centerLeft,
        locked: () => mineOpen ? null : 'Lv ${Balance.mineLevel}',
        onLocked: () => _notice('Unlocks at Lv ${Balance.mineLevel}'),
        onPressed: () => overlays.add(MineView.id),
      ),
      GameButton(
        art: moreIconArt,
        position: Vector2(314, barMiddle),
        size: Vector2(42, 32),
        anchor: Anchor.centerLeft,
        // Holds later sub-games. None are planned yet.
        locked: () => '',
        onLocked: () => _notice('More to come later'),
        onPressed: () {},
      ),
    ]);

    battle
      ..touchedEnemies = _touchedEnemies
      ..onEnemiesChanged = _showEnemies
      ..onCharacterAttack = _character.showAttack
      ..onEnemyHit = (enemy, damage) {
        final slime = _slimes[enemy]!..showHit();
        // Spread out, so hits from the finger and the sword do not overlap.
        final spread = Vector2((_random.nextDouble() - 0.5) * 36, 0);
        // Only a critical hit does more than the character's damage.
        final critical = damage > battle.damage;
        _float(
          critical ? '${formatAmount(damage)}!' : formatAmount(damage),
          slime.position - Vector2(0, 68) + spread,
          critical ? const Color(0xFFC22F4A) : _ink,
        );
      }
      ..onEnemyKilled = (enemy) {
        final gold = progress.collectDrops(enemy.monster, _random);
        if (gold > 0) {
          _float(
            '+${formatAmount(gold)} gold',
            _slimes[enemy]!.position - Vector2(0, 20),
            _goldInk,
          );
        }
      }
      ..onCharacterHit = (enemy, damage) {
        _slimes[enemy]!.showAttack();
        _character.showHit();
        _float(
          formatAmount(damage),
          _character.position - Vector2(0, _character.height + 12),
          const Color(0xFFC22F4A),
        );
      };
  }

  @override
  void update(double dt) {
    // Frames stop while the app is in the background. A long gap is played
    // as time away.
    final now = _clock();
    final last = _lastFrame;
    _lastFrame = now;
    if (last != null) {
      catchUp(now.difference(last));
    }
    final step = min(dt, _maxFrame) * speed;
    battle.update(step);
    // The circles and the miners keep going while the player is in the
    // battle.
    progress.transmuter.update(step);
    if (mineOpen) {
      progress.mine.update(step);
      progress.forge.update(step);
    }
    _checkPlayerLevel();
    _stageText.text = 'Stage ${battle.level}';
    _playerLevelText.text = 'Lv ${progress.playerLevel.level}';
    _healthText.text =
        '${formatAmount(battle.health.ceil())} / '
        '${formatAmount(battle.maxHealth.ceil())}';
    _defeatText.text = battle.phase == BattlePhase.defeated ? 'Defeated!' : '';
    _goldText.text = formatAmount(progress.gold);

    _saveTimer -= dt;
    if (_saveTimer <= 0) {
      _saveTimer = _saveInterval;
      saveNow();
    }
    super.update(dt);
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    if (state != AppLifecycleState.resumed) {
      saveNow();
    }
  }

  GameSave get snapshot => GameSave(
    progress: progress,
    level: battle.level,
    highestLevel: battle.highestLevel,
    health: battle.health,
    auto: battle.auto,
    savedAt: _clock().toUtc(),
  );

  void saveNow() => _store?.save(snapshot);

  /// Plays the time away, if it is long enough to count, and shows what was
  /// earned.
  void catchUp(Duration away) {
    final report = playOffline(
      progress: progress,
      battle: battle,
      away: away,
      random: _random,
    );
    if (report == null) {
      return;
    }
    offlineReport = report;
    overlays
      ..remove(WelcomeBackPopup.id)
      ..add(WelcomeBackPopup.id);
    saveNow();
  }

  /// Notices a level up, in the battle or while away, and what it opened.
  void _checkPlayerLevel() {
    final level = progress.playerLevel.level;
    if (level <= _playerLevel) {
      return;
    }
    _pendingUnlocks.addAll(Unlock.between(_playerLevel, level));
    _playerLevel = level;
    // The welcome back popup already shows the levels gained while away.
    if (!overlays.isActive(WelcomeBackPopup.id)) {
      _notice('Level up! Lv $level');
    }
    _showUnlock();
  }

  /// Shows the next unlock, after the welcome back popup is closed.
  void _showUnlock() {
    if (_pendingUnlocks.isNotEmpty &&
        !overlays.isActive(WelcomeBackPopup.id) &&
        !overlays.isActive(UnlockPopup.id)) {
      overlays.add(UnlockPopup.id);
    }
  }

  void closeWelcomeBack() {
    overlays.remove(WelcomeBackPopup.id);
    _showUnlock();
  }

  /// Closes the unlock popup, and shows the next unlock if there is one.
  void closeUnlock() {
    overlays.remove(UnlockPopup.id);
    if (_pendingUnlocks.isNotEmpty) {
      _pendingUnlocks.removeAt(0);
    }
    _showUnlock();
  }

  /// Closes the unlock popup and the other popups, and opens [overlay], such
  /// as the transmutationist.
  void goToUnlock(String overlay) {
    overlays.removeAll([UpgradesPopup.id, ResourcesPopup.id, StatsPopup.id]);
    closeUnlock();
    overlays.add(overlay);
  }

  /// Tells about an event in the mine, unless the player is in the mine,
  /// where the event shows anyway.
  void _showMineBanner(MineEvent event) {
    if (overlays.isActive(MineView.id)) {
      return;
    }
    bannerEvent = event;
    // Again, so a new event starts the banner's time over.
    overlays
      ..remove(MineBanner.id)
      ..add(MineBanner.id);
  }

  void closeMineBanner() => overlays.remove(MineBanner.id);

  /// Closes the popups and views, and opens the mine.
  void goToMine() {
    overlays.removeAll([
      UpgradesPopup.id,
      ResourcesPopup.id,
      StatsPopup.id,
      TransmutationistView.id,
      ResourcesPopup.transmutationistId,
      BlacksmithView.id,
      ResourcesPopup.blacksmithId,
      MineBanner.id,
      TestingPopup.id,
    ]);
    overlays.add(MineView.id);
  }

  /// Returns whether the player could afford it.
  bool buy(Upgrade upgrade) {
    if (!progress.buy(upgrade)) {
      return false;
    }
    _applyProgress();
    return true;
  }

  /// Whether the player level is high enough for the mine.
  bool get mineOpen => progress.playerLevel.level >= Balance.mineLevel;

  /// Returns whether the player could afford it.
  bool buyMineHero(MineHeroUpgrade upgrade) {
    if (!progress.buyMineHero(upgrade)) {
      return false;
    }
    _applyProgress();
    return true;
  }

  /// Returns whether the player could afford it.
  bool buyHero(HeroUpgrade upgrade) {
    if (!progress.buyHero(upgrade)) {
      return false;
    }
    _applyProgress();
    return true;
  }

  /// Gives the battle the character's upgraded stats. A new number of enemies
  /// starts with the next wave.
  void _applyProgress() => progress.applyTo(battle);

  /// The same, for popups that change the progress.
  void applyProgress() => _applyProgress();

  Iterable<Enemy> _touchedEnemies() {
    final point = _finger.point;
    if (point == null) {
      return const [];
    }
    return [
      for (final MapEntry(key: enemy, value: slime) in _slimes.entries)
        if (slime.isMounted &&
            (slime.position - Vector2(0, slime.height / 2) - point).length <=
                progress.heroValueOf(HeroUpgrade.fingerSize))
          enemy,
    ];
  }

  void _showEnemies() {
    world.removeAll(_slimes.values.where((slime) => slime.isMounted));
    _slimes.clear();
    final positions = _enemyPositions(battle.enemies.length);
    for (final (i, enemy) in battle.enemies.indexed) {
      _slimes[enemy] = MonsterComponent(enemy, position: positions[i]);
    }
    world.addAll(_slimes.values);
  }

  void _float(
    String text,
    Vector2 position,
    Color color, {
    double seconds = 0.7,
  }) {
    world.add(
      FloatingText(text, color: color, position: position, seconds: seconds),
    );
  }

  /// A short message in the middle of the screen.
  void _notice(String text) =>
      _float(text, Vector2(_width / 2, 160), _ink, seconds: 1.6);

  /// Rows of up to four, centred above the character.
  static List<Vector2> _enemyPositions(int count) {
    const perRow = 4;
    const spacing = 82.0;
    return [
      for (var i = 0; i < count; i++)
        Vector2(
          _width / 2 +
              (i % perRow -
                      (min(perRow, count - i ~/ perRow * perRow) - 1) / 2) *
                  spacing,
          370 - (i ~/ perRow) * spacing,
        ),
    ];
  }

  static RectangleComponent _barBackground(Rect rect) {
    return RectangleComponent.fromRect(
      rect,
      paint: Paint()..color = const Color(0xFFF6EBD3),
    );
  }

  static TextComponent _text(
    double fontSize,
    Vector2 position, {
    Anchor anchor = Anchor.center,
  }) {
    return TextComponent(
      position: position,
      anchor: anchor,
      textRenderer: TextPaint(
        style: TextStyle(
          color: _ink,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _PixelIcon extends PositionComponent {
  _PixelIcon(this.art, this.palette, {super.position})
    : super(size: Vector2(art.width * 2.0, art.height * 2.0));

  final PixelArt art;
  final Map<String, Color> palette;

  @override
  void render(Canvas canvas) => art.render(canvas, 2, palette);
}
