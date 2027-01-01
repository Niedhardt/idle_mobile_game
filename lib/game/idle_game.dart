import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;

import 'balance.dart';
import 'components/character_component.dart';
import 'components/finger_area.dart';
import 'components/floating_text.dart';
import 'components/game_button.dart';
import 'components/health_bar.dart';
import 'components/meadow.dart';
import 'components/pixel_art.dart';
import 'components/slime_component.dart';
import 'components/upgrade_panel.dart';
import 'model/battle.dart';
import 'model/game_save.dart';
import 'model/progress.dart';
import 'model/upgrade.dart';
import 'save_store.dart';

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

  static const double _width = 360;
  static const double _height = 640;
  static const double _battleTop = 130;
  static const double _panelTop = 462;
  static const double _saveInterval = 2;

  /// Longer frames are cut short, so the game does not race ahead after the
  /// app was in the background. Offline progress comes later.
  static const double _maxFrame = 0.25;

  static const Color _ink = Color(0xFF2E2A3B);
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
  late final TextComponent _enemiesText;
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

    _character = CharacterComponent(battle, position: Vector2(_width / 2, 420));
    _finger = FingerArea(
      position: Vector2(0, _battleTop),
      size: Vector2(_width, _panelTop - _battleTop),
    )..priority = 5;
    _levelText = _text(26, Vector2(_width / 2, 64));
    _healthText = _text(14, Vector2(_width / 2, 448));
    _defeatText = _text(32, Vector2(_width / 2, 250));
    _goldText = _text(18, Vector2(38, 20), anchor: Anchor.centerLeft);
    _gelText = _text(18, Vector2(_width - 38, 20), anchor: Anchor.centerRight);
    _enemiesText = _text(14, Vector2(264, 108));

    await world.addAll([
      Meadow(size: Vector2(_width, _height)),
      _panelBackground(Rect.fromLTWH(0, 0, _width, _battleTop)),
      _panelBackground(
        Rect.fromLTWH(0, _panelTop, _width, _height - _panelTop),
      ),
      _PixelIcon(coinArt, _coinPalette, position: Vector2(14, 12)),
      _PixelIcon(gelArt, _gelPalette, position: Vector2(_width - 30, 12)),
      _goldText,
      _gelText,
      _levelText,
      GameButton(
        icon: ButtonIcon.down,
        position: Vector2(70, 64),
        size: Vector2(48, 40),
        anchor: Anchor.center,
        enabled: () => battle.canGoDown,
        onPressed: battle.goDown,
      ),
      GameButton(
        icon: ButtonIcon.up,
        position: Vector2(290, 64),
        size: Vector2(48, 40),
        anchor: Anchor.center,
        enabled: () => battle.canGoUp,
        onPressed: battle.goUp,
      ),
      GameButton(
        label: () => battle.auto ? 'Auto: On' : 'Auto: Off',
        position: Vector2(16, 93),
        size: Vector2(104, 30),
        highlighted: () => battle.auto,
        enabled: () => battle.phase != BattlePhase.defeated,
        onPressed: () => battle.auto = !battle.auto,
      ),
      GameButton(
        label: () => '−',
        fontSize: 20,
        position: Vector2(184, 93),
        size: Vector2(30, 30),
        enabled: () => progress.enemyCount > 1,
        onPressed: () => _setEnemyCount(progress.enemyCount - 1),
      ),
      _enemiesText,
      GameButton(
        label: () => '+',
        fontSize: 20,
        position: Vector2(314, 93),
        size: Vector2(30, 30),
        enabled: () => progress.enemyCount < progress.maxEnemies,
        onPressed: () => _setEnemyCount(progress.enemyCount + 1),
      ),
      _finger,
      _character,
      HealthBar(
        fraction: () => battle.health / battle.maxHealth,
        position: Vector2(_width / 2, 426),
        size: Vector2(160, 14),
        anchor: Anchor.topCenter,
      ),
      _healthText,
      _defeatText,
      UpgradePanel(progress, onBuy: _buy, position: Vector2(0, _panelTop)),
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
          '${damage.round()}',
          slime.position - Vector2(0, 68) + spread,
          _ink,
        );
      }
      ..onEnemyKilled = (enemy) {
        final gold = progress.collectDrops(enemy.color, _random);
        if (gold > 0) {
          _float(
            '+$gold gold',
            _slimes[enemy]!.position - Vector2(0, 20),
            _goldInk,
          );
        }
      }
      ..onCharacterHit = (enemy, damage) {
        _slimes[enemy]!.showAttack();
        _character.showHit();
        _float(
          '${damage.round()}',
          _character.position - Vector2(0, 85),
          const Color(0xFFC22F4A),
        );
      };
  }

  @override
  void update(double dt) {
    battle.update(min(dt, _maxFrame));
    _levelText.text = 'Level ${battle.level}';
    _healthText.text = '${battle.health.ceil()} / ${battle.maxHealth.ceil()}';
    _defeatText.text = battle.phase == BattlePhase.defeated ? 'Defeated!' : '';
    _goldText.text = '${progress.gold}';
    _gelText.text = '${progress.gel}';
    _enemiesText.text = 'Enemies ${progress.enemyCount}/${progress.maxEnemies}';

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

  void _buy(Upgrade upgrade) {
    // Follow the suggested number of enemies, unless the player changed it.
    final followSuggestion =
        progress.enemyCount == progress.suggestedEnemyCount;
    if (!progress.buy(upgrade)) {
      return;
    }
    if (followSuggestion) {
      progress.enemyCount = progress.suggestedEnemyCount;
    }
    _applyProgress();
  }

  void _setEnemyCount(int count) {
    progress.enemyCount = count;
    _applyProgress();
  }

  /// Gives the battle the character's upgraded stats. A new number of enemies
  /// starts with the next wave.
  void _applyProgress() {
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
          300 - (i ~/ perRow) * spacing,
        ),
    ];
  }

  static RectangleComponent _panelBackground(Rect rect) {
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
