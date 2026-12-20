import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Cross-fades between two themes without animating the theme itself.
///
/// Animating a whole [ThemeData] rebuilds and repaints every widget on every
/// frame, which lags on phones. This does it differently: one picture of the
/// current screen is taken, the new theme is applied at once underneath, and
/// the picture fades out on top. Only one image is faded, so each frame is
/// cheap and the screen shows no mixed colors.
class ThemeFade extends StatefulWidget {
  const ThemeFade({super.key, required this.child});
  final Widget child;

  @override
  State<ThemeFade> createState() => ThemeFadeState();
}

class ThemeFadeState extends State<ThemeFade>
    with SingleTickerProviderStateMixin {
  final _boundary = GlobalKey();
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  )..addStatusListener(_onStatus);
  late final Animation<double> _fade = Tween<double>(begin: 1, end: 0).animate(
    CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
  );
  ui.Image? _shot;
  bool _busy = false;

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    final shot = _shot;
    setState(() => _shot = null);
    shot?.dispose();
    _busy = false;
  }

  /// Runs [apply] (the theme change) behind a fading picture of the screen.
  /// Falls back to a plain, instant change if the picture cannot be taken.
  Future<void> run(VoidCallback apply) async {
    if (_busy) {
      apply();
      return;
    }
    _busy = true;
    ui.Image? image;
    try {
      final box = _boundary.currentContext?.findRenderObject();
      if (box is RenderRepaintBoundary) {
        final ratio = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0);
        image = await box.toImage(pixelRatio: ratio);
      }
    } catch (_) {
      image = null;
    }
    if (!mounted || image == null) {
      image?.dispose();
      apply();
      _busy = false;
      return;
    }
    apply();
    setState(() => _shot = image);
    unawaited(_controller.forward(from: 0));
  }

  @override
  void dispose() {
    _controller.dispose();
    _shot?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(key: _boundary, child: widget.child),
      if (_shot != null)
        Positioned.fill(
          child: IgnorePointer(
            // One image, a few frames: not a list, so a fade layer is fine.
            child: FadeTransition(
              opacity: _fade,
              child: RawImage(image: _shot, fit: BoxFit.fill),
            ),
          ),
        ),
    ],
  );
}
