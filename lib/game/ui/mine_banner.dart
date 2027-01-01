import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';

import '../components/pixel_art.dart';
import '../idle_game.dart';
import 'mine_event_panel.dart';
import 'popup.dart';

/// Slides in at the top of whatever is open when an event happens in the
/// mine. Tapping it opens the mine. It goes away by itself after a while, and
/// the event waits in the mine.
class MineBanner extends StatefulWidget {
  const MineBanner({super.key, required this.game});

  static const String id = 'mine-banner';

  /// Seconds the banner stays.
  static const int seconds = 5;

  final IdleGame game;

  @override
  State<MineBanner> createState() => _MineBannerState();
}

class _MineBannerState extends State<MineBanner> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(
      const Duration(seconds: MineBanner.seconds),
      widget.game.closeMineBanner,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.game.bannerEvent;
    if (event == null) {
      return const SizedBox.shrink();
    }
    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Placed like the 360 x 640 game view, which is scaled to fit and
          // centred, just below its top bar.
          final scale = min(
            constraints.maxWidth / 360,
            constraints.maxHeight / 640,
          );
          final top = (constraints.maxHeight - 640 * scale) / 2 + 38 * scale;
          return Stack(
            children: [
              Positioned(
                top: top,
                left: (constraints.maxWidth - 340 * scale) / 2,
                width: 340 * scale,
                height: 48 * scale,
                child: FittedBox(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: -1, end: 0),
                    duration: const Duration(milliseconds: 250),
                    builder: (context, slide, child) => Transform.translate(
                      offset: Offset(0, slide * 60),
                      child: child,
                    ),
                    child: GestureDetector(
                      key: const ValueKey('mine-banner'),
                      onTap: widget.game.goToMine,
                      child: Container(
                        width: 340,
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: highlight,
                          border: Border.all(color: ink, width: 3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            PixelArtIcon(pickaxeIconArt, const {
                              'o': ink,
                            }, pixel: 2.5),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FitText(
                                mineEventNews[event]!,
                                style: const TextStyle(
                                  color: ink,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
