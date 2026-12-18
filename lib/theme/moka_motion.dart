import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class MokaMotion {
  static const Duration instant = Duration.zero;
  static const Duration micro = Duration(milliseconds: 110);
  static const Duration short = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 280);
  static const Duration long = Duration(milliseconds: 420);
  static const Duration staggerStep = Duration(milliseconds: 42);
  static const Curve easeOut = Curves.easeOutCubic;
  static const Curve easeIn = Curves.easeInCubic;
  static const Curve standard = Curves.easeInOutCubic;

  static Duration durationOf(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? instant : duration;
}

class MokaPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool haptic;
  final bool hapticForChild;
  final bool enabled;

  const MokaPressable({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.97,
    this.haptic = true,
    this.hapticForChild = false,
    this.enabled = true,
  });

  @override
  State<MokaPressable> createState() => _MokaPressableState();
}

class _MokaPressableState extends State<MokaPressable> {
  bool _pressed = false;

  Future<void> _playHaptic() async {
    if (kIsWeb) return;
    try {
      await HapticFeedback.lightImpact();
    } on MissingPluginException {
      // Haptics are optional on platforms without the service.
    } on PlatformException {
      // Haptics must not block a button action.
    }
  }

  void _handleTap() {
    if (widget.enabled && widget.haptic) unawaited(_playHaptic());
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: !widget.enabled
        ? SystemMouseCursors.basic
        : widget.onTap == null
        ? MouseCursor.defer
        : SystemMouseCursors.click,
    child: Listener(
      onPointerDown: (_) {
        if (widget.enabled) setState(() => _pressed = true);
      },
      onPointerUp: (_) {
        if (!widget.enabled) return;
        setState(() => _pressed = false);
        if (widget.onTap == null &&
            widget.hapticForChild &&
            widget.haptic) {
          unawaited(_playHaptic());
        }
      },
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: !widget.enabled || widget.onTap == null ? null : _handleTap,
        child: AnimatedScale(
          scale: _pressed && widget.enabled ? widget.pressedScale : 1,
          duration: MokaMotion.durationOf(context, MokaMotion.micro),
          curve: MokaMotion.standard,
          child: widget.child,
        ),
      ),
    ),
  );
}

class MokaRetroPress extends StatefulWidget {
  final Widget Function(BuildContext context, bool pressed) builder;
  final VoidCallback? onPressed;
  final double pressedOffset;

  const MokaRetroPress({
    super.key,
    required this.builder,
    required this.onPressed,
    this.pressedOffset = 2,
  });

  @override
  State<MokaRetroPress> createState() => _MokaRetroPressState();
}

class _MokaRetroPressState extends State<MokaRetroPress> {
  bool _pressed = false;

  Future<void> _playHaptic() async {
    if (kIsWeb) return;
    try {
      await HapticFeedback.lightImpact();
    } on MissingPluginException {
      // Haptics are optional on platforms without the service.
    } on PlatformException {
      // Haptics must not block a button action.
    }
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: widget.onPressed == null
        ? SystemMouseCursors.basic
        : SystemMouseCursors.click,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onPressed == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onPressed == null
          ? null
          : (_) {
              setState(() => _pressed = false);
              unawaited(_playHaptic());
              widget.onPressed!();
            },
      onTapCancel: widget.onPressed == null ? null : () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: MokaMotion.durationOf(context, MokaMotion.micro),
        curve: MokaMotion.standard,
        transform: Matrix4.translationValues(
          _pressed ? widget.pressedOffset : 0,
          _pressed ? widget.pressedOffset : 0,
          0,
        ),
        child: widget.builder(context, _pressed),
      ),
    ),
  );
}

class MokaStaggerItem extends StatefulWidget {
  final int index;
  final Object? playKey;
  final Widget child;
  final double offsetY;
  final double initialScale;

  const MokaStaggerItem({
    super.key,
    required this.index,
    required this.child,
    this.playKey,
    this.offsetY = 12,
    this.initialScale = 0.97,
  });

  @override
  State<MokaStaggerItem> createState() => _MokaStaggerItemState();
}

class _MokaStaggerItemState extends State<MokaStaggerItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _entryAnimation;
  Timer? _timer;
  bool _canAnimate = false;
  bool _hasResolvedDependencies = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: MokaMotion.medium,
    );
    _entryAnimation = CurvedAnimation(
      parent: _controller,
      curve: MokaMotion.easeOut,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = MokaMotion.durationOf(context, MokaMotion.medium);
    final canAnimate =
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    final becameActive = canAnimate && !_canAnimate;
    _canAnimate = canAnimate;
    if (!_canAnimate) {
      _timer?.cancel();
      _controller
        ..stop()
        ..value = 1;
    } else if (!_hasResolvedDependencies || becameActive) {
      _scheduleEntry();
    }
    _hasResolvedDependencies = true;
  }

  @override
  void didUpdateWidget(covariant MokaStaggerItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playKey != widget.playKey) _scheduleEntry();
  }

  void _scheduleEntry() {
    _timer?.cancel();
    _controller.stop();
    if (!_canAnimate) {
      _controller.value = 1;
      return;
    }
    _controller.value = 0;
    final delay = MokaMotion.staggerStep * widget.index.clamp(0, 7).toInt();
    _timer = Timer(delay, () {
      if (!mounted) return;
      if (!_canAnimate) {
        _controller.value = 1;
        return;
      }
      _controller.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _entryAnimation.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _entryAnimation,
    child: widget.child,
    builder: (context, child) {
      final progress = !_canAnimate || !_controller.isAnimating
          ? 1.0
          : _entryAnimation.value;
      return Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, widget.offsetY * (1 - progress)),
          child: Transform.scale(
            alignment: Alignment.topCenter,
            scale: widget.initialScale +
                (1 - widget.initialScale) * progress,
            child: child,
          ),
        ),
      );
    },
  );
}

class MokaPageRoute<T> extends PageRouteBuilder<T> {
  final Duration _reverseDuration;

  MokaPageRoute({
    required BuildContext context,
    required WidgetBuilder builder,
    super.settings,
  }) : _reverseDuration = MokaMotion.durationOf(context, MokaMotion.short),
       super(
         pageBuilder: (context, animation, secondaryAnimation) =>
             builder(context),
         transitionDuration: MokaMotion.durationOf(
           context,
           MokaMotion.medium,
         ),
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           if (MediaQuery.disableAnimationsOf(context)) return child;
           final curved = CurvedAnimation(
             parent: animation,
             curve: MokaMotion.easeOut,
             reverseCurve: MokaMotion.easeIn,
           );
           return FadeTransition(
             opacity: animation,
             child: SlideTransition(
               position: Tween<Offset>(
                 begin: const Offset(0.035, 0),
                 end: Offset.zero,
               ).animate(curved),
               child: child,
             ),
           );
         },
       );

  @override
  Duration get reverseTransitionDuration => _reverseDuration;
}

Future<T?> showMokaSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  barrierColor: Colors.black.withValues(alpha: 0.32),
  transitionDuration: MokaMotion.durationOf(context, MokaMotion.medium),
  pageBuilder: (context, animation, secondaryAnimation) => SafeArea(
    top: false,
    child: Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        color: Colors.transparent,
        child: builder(context),
      ),
    ),
  ),
  transitionBuilder: (context, animation, secondaryAnimation, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: MokaMotion.easeOut,
      reverseCurve: MokaMotion.easeIn,
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  },
);

Future<T?> showMokaDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useSafeArea = true,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  barrierColor: Colors.black.withValues(alpha: 0.5),
  transitionDuration: MokaMotion.durationOf(context, MokaMotion.short),
  pageBuilder: (context, animation, secondaryAnimation) =>
      useSafeArea ? SafeArea(child: builder(context)) : builder(context),
  transitionBuilder: (context, animation, secondaryAnimation, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: MokaMotion.easeOut,
      reverseCurve: MokaMotion.easeIn,
    );
    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
        child: child,
      ),
    );
  },
);

class MokaTabTransition extends StatelessWidget {
  final int index;
  final Widget child;

  const MokaTabTransition({
    super.key,
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: MokaMotion.durationOf(context, MokaMotion.short),
    switchInCurve: MokaMotion.easeOut,
    switchOutCurve: MokaMotion.easeIn,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.03, 0),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    ),
    child: KeyedSubtree(key: ValueKey(index), child: child),
  );
}

Future<void> showMokaImageViewer(
  BuildContext context, {
  required String imageUrl,
  String title = 'Bukti pembayaran',
  String? subtitle,
}) async {
  await showMokaDialog<void>(
    context: context,
    useSafeArea: false,
    builder: (_) => _MokaImageViewerDialog(
      imageUrl: imageUrl,
      title: title,
      subtitle: subtitle,
    ),
  );
}

class _MokaImageViewerDialog extends StatefulWidget {
  final String imageUrl;
  final String title;
  final String? subtitle;

  const _MokaImageViewerDialog({
    required this.imageUrl,
    required this.title,
    this.subtitle,
  });

  @override
  State<_MokaImageViewerDialog> createState() => _MokaImageViewerDialogState();
}

class _MokaImageViewerDialogState extends State<_MokaImageViewerDialog>
    with SingleTickerProviderStateMixin {
  late final TransformationController _transformationController;
  late final AnimationController _zoomController;
  Animation<Matrix4>? _zoomAnimation;
  bool _isZoomed = false;

  @override
  void initState() {
    super.initState();
    _transformationController = TransformationController();
    _zoomController = AnimationController(
      vsync: this,
      duration: MokaMotion.short,
    )..addListener(_applyZoomAnimation);
  }

  void _applyZoomAnimation() {
    final animation = _zoomAnimation;
    if (animation != null) {
      _transformationController.value = animation.value;
    }
  }

  void _animateZoom(double scale) {
    final duration = MokaMotion.durationOf(context, MokaMotion.short);
    final target = Matrix4.diagonal3Values(scale, scale, scale);
    _zoomController
      ..stop()
      ..duration = duration;
    setState(() => _isZoomed = scale > 1);
    if (duration == Duration.zero) {
      _transformationController.value = target;
      return;
    }
    _zoomAnimation = Matrix4Tween(
      begin: _transformationController.value.clone(),
      end: target,
    ).animate(CurvedAnimation(parent: _zoomController, curve: MokaMotion.easeOut));
    _zoomController.forward(from: 0);
  }

  void _toggleZoom() {
    final scale = _transformationController.value.getMaxScaleOnAxis();
    _animateZoom(scale > 1.02 ? 1 : 2.2);
  }

  void _syncZoomState() {
    final zoomed = _transformationController.value.getMaxScaleOnAxis() > 1.02;
    if (_isZoomed != zoomed && mounted) setState(() => _isZoomed = zoomed);
  }

  @override
  void dispose() {
    _zoomController
      ..removeListener(_applyZoomAnimation)
      ..dispose();
    _transformationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.black.withValues(alpha: 0.92),
    child: SafeArea(
      child: Stack(
        children: [
          Positioned.fill(
            top: 62,
            bottom: 56,
            child: InteractiveViewer(
              transformationController: _transformationController,
              minScale: 1,
              maxScale: 5,
              onInteractionEnd: (_) => _syncZoomState(),
              child: GestureDetector(
                onDoubleTap: _toggleZoom,
                child: Center(
                  child: Image.network(
                    widget.imageUrl,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      final expected = progress.expectedTotalBytes;
                      final value = expected == null
                          ? null
                          : progress.cumulativeBytesLoaded / expected;
                      return Center(
                        child: CircularProgressIndicator(value: value),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Text(
                        'Gambar tidak dapat dimuat.',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 4,
            left: 16,
            right: 12,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (widget.subtitle?.isNotEmpty == true)
                        Text(
                          widget.subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
                if (_isZoomed)
                  IconButton(
                    tooltip: 'Atur ulang zoom',
                    onPressed: () => _animateZoom(1),
                    color: Colors.white,
                    icon: const Icon(Icons.zoom_out_map),
                  ),
                IconButton(
                  tooltip: 'Tutup gambar',
                  onPressed: () => Navigator.of(context).pop(),
                  color: Colors.white,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 12,
            child: Text(
              'Cubit untuk zoom · Ketuk dua kali untuk memperbesar',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
        ],
      ),
    ),
  );
}
