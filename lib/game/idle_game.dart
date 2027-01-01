import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, Widget;

import 'balance.dart';
import 'components/character_component.dart';
import 'components/finger_area.dart';
import 'components/floating_text.dart';
import 'components/game_button.dart';
import 'components/health_bar.dart';
import 'components/meadow.dart';
import 'components/pixel_art.dart';
import 'components/slime_component.dart';
import 'format.dart';
import 'model/battle.dart';
import 'model/game_save.dart';
import 'model/progress.dart';
import 'model/upgrade.dart';
import 'save_store.dart';
import 'ui/upgrades_popup.dart';

/// Draws a [Battle], lets the player control it, and saves the game.
class IdleGame extends FlameGame {
  IdleGame({GameSave? save, this._store, Battle? battle, Random? random})
    : progress = save?.progress ?? Progress(),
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

  final Map<Enemy, SlimeComponent> _slimes = {};
  late final CharacterComponent _character;
  late final FingerArea _finger;
  late final TextComponent _levelText;
  late final TextComponent _healthText;
  late final TextComponent _defeatText;
  late final TextComponent _goldText;
  late final TextComponent _gelText;
  double _saveTimer = _saveInterval;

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
    }

    _character = CharacterComponent(battle, position: Vector2(_width / 2, 530));
    _finger = FingerArea(
      position: Vector2(0, _topBar),
      size: Vector2(_width, _bottomBar - _topBar),
    )..priority = 5;
    _healthText = _text(13, Vector2(_width / 2, 562));
    _defeatText = _text(32, Vector2(_width / 2, 200));
    _goldText = _text(16, Vector2(34, _topBar / 2), anchor: Anchor.centerLeft);
    _gelText = _text(
      16,
      Vector2(_width - 34, _topBar / 2),
      anchor: Anchor.centerRight,
    );
    const barMiddle = (_bottomBar + _height) / 2;
    _levelText = _text(15, Vector2(72, barMiddle));

    await world.addAll([
      Meadow(size: Vector2(_width, _height)),
      _barBackground(Rect.fromLTWH(0, 0, _width, _topBar)),
      _barBackground(
        Rect.fromLTWH(0, _bottomBar, _width, _height - _bottomBar),
      ),
      _PixelIcon(coinArt, _coinPalette, position: Vector2(10, 9)),
      _PixelIcon(gelArt, _gelPalette, position: Vector2(_width - 26, 9)),
      _goldText,
      _gelText,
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

      // The bottom bar: level down, level, level up, Auto, and Upgrades.
      GameButton(
        icon: ButtonIcon.down,
        position: Vector2(8, barMiddle),
        size: Vector2(36, 32),
        anchor: Anchor.centerLeft,
        enabled: () => battle.canGoDown,
        onPressed: battle.goDown,
      ),
      _levelText,
      GameButton(
        icon: ButtonIcon.up,
        position: Vector2(100, barMiddle),
        size: Vector2(36, 32),
        anchor: Anchor.centerLeft,
        enabled: () => battle.canGoUp,
        onPressed: battle.goUp,
      ),
      GameButton(
        label: () => 'Auto',
        fontSize: 13,
        position: Vector2(144, barMiddle),
        size: Vector2(56, 32),
        anchor: Anchor.centerLeft,
        highlighted: () => battle.auto,
        enabled: () => battle.phase != BattlePhase.defeated,
        onPressed: () => battle.auto = !battle.auto,
      ),
      GameButton(
        label: () => 'Upgrades',
        fontSize: 15,
        position: Vector2(_width - 8, barMiddle),
        size: Vector2(112, 32),
        anchor: Anchor.centerRight,
        // Stands out when there is something to buy.
        highlighted: () => Upgrade.values.any(progress.canBuy),
        onPressed: () => overlays.add(UpgradesPopup.id),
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
        _float(
          formatAmount(damage),
          slime.position - Vector2(0, 68) + spread,
          _ink,
        );
      }
      ..onEnemyKilled = (enemy) {
        final gold = progress.collectDrops(enemy.color, _random);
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
    battle.update(min(dt, _maxFrame));
    _levelText.text = 'Lv ${battle.level}';
    _healthText.text =
        '${formatAmount(battle.health.ceil())} / '
        '${formatAmount(battle.maxHealth.ceil())}';
    _defeatText.text = battle.phase == BattlePhase.defeated ? 'Defeated!' : '';
    _goldText.text = formatAmount(progress.gold);
    _gelText.text = formatAmount(progress.gel);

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
  );

  void saveNow() => _store?.save(snapshot);

  /// Returns whether the player could afford it.
  bool buy(Upgrade upgrade) {
    if (!progress.buy(upgrade)) {
      return false;
    }
    _applyProgress();
    return true;
  }

  /// Gives the battle the character's upgraded stats. A new number of enemies
  /// starts with the next wave.
  void _applyProgress() {
    // Choosing the number of enemies is left out for now, so it always
    // follows the suggestion.
    progress.enemyCount = progress.suggestedEnemyCount;
    battle
      ..damage = progress.valueOf(Upgrade.damage)
      ..attackInterval = 1 / progress.valueOf(Upgrade.attackSpeed)
      ..targets = progress.valueOf(Upgrade.targets).round()
      ..enemyCount = progress.enemyCount;
    final maxHealth = progress.valueOf(Upgrade.health);
    if (battle.phase != BattlePhase.defeated) {
      battle.health = min(
        maxHealth,
        battle.health + maxHealth - battle.maxHealth,
      );
    }
    battle.maxHealth = maxHealth;
  }

  Iterable<Enemy> _touchedEnemies() {
    final point = _finger.point;
    if (point == null) {
      return const [];
    }
    return [
      for (final MapEntry(key: enemy, value: slime) in _slimes.entries)
        if (slime.isMounted &&
            (slime.position - Vector2(0, slime.height / 2) - point).length <=
                Balance.fingerRadius)
          enemy,
    ];
  }

  void _showEnemies() {
    world.removeAll(_slimes.values.where((slime) => slime.isMounted));
    _slimes.clear();
    final positions = _enemyPositions(battle.enemies.length);
    for (final (i, enemy) in battle.enemies.indexed) {
      _slimes[enemy] = SlimeComponent(enemy, position: positions[i]);
    }
    world.addAll(_slimes.values);
  }

  void _float(String text, Vector2 position, Color color) {
    world.add(FloatingText(text, color: color, position: position));
  }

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

  static const Map<String, Color> _coinPalette = {
    'o': Color(0xFFA8740A),
    'y': Color(0xFFF2C230),
    'l': Color(0xFFFFF1A8),
  };
  static const Map<String, Color> _gelPalette = {
    'o': Color(0xFF2F6B3A),
    'b': Color(0xFF6CC75A),
    'l': Color(0xFFC4F0A8),
  };
}

class _PixelIcon extends PositionComponent {
  _PixelIcon(this.art, this.palette, {super.position})
    : super(size: Vector2(art.width * 2.0, art.height * 2.0));

  final PixelArt art;
  final Map<String, Color> palette;

  @override
  void render(Canvas canvas) => art.render(canvas, 2, palette);
}
