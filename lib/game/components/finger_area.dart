import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';

import '../balance.dart';

/// The part of the screen where holding a finger damages enemies.
class FingerArea extends PositionComponent with TapCallbacks, DragCallbacks {
  FingerArea({super.position, super.size});

  static final Paint _fill = Paint()..color = const Color(0x33FFFFFF);
  static final Paint _ring = Paint()
    ..color = const Color(0x99FFFFFF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;

  Vector2? _point;
  bool _tapping = false;
  bool _dragging = false;

  /// Where the finger is, in the same coordinates as the enemies.
  Vector2? get point => _point == null ? null : position + _point!;

  // A hold starts as a tap. When the finger moves, the tap is cancelled and a
  // drag takes over, so the finger counts as held while either is active.

  @override
  void onTapDown(TapDownEvent event) {
    _tapping = true;
    _point = event.localPosition;
  }

  @override
  void onTapUp(TapUpEvent event) => _releaseTap();

  @override
  void onTapCancel(TapCancelEvent event) => _releaseTap();

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _dragging = true;
    _point = event.localPosition;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) => _point = event.localEndPosition;

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    _dragging = false;
    if (!_tapping) {
      _point = null;
    }
  }

  void _releaseTap() {
    _tapping = false;
    if (!_dragging) {
      _point = null;
    }
  }

  @override
  void render(Canvas canvas) {
    final p = _point;
    if (p == null) {
      return;
    }
    canvas.drawCircle(p.toOffset(), Balance.fingerRadius, _fill);
    canvas.drawCircle(p.toOffset(), Balance.fingerRadius, _ring);
  }
}
