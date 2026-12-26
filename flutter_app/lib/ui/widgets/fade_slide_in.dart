import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// 入场逐项淡入：从下方 10px 滑上来并淡入，前 8 项每项错开 45ms。
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.offset = 10,
    this.duration = const Duration(milliseconds: 320),
  });

  final Widget child;
  final int index;
  final double offset;
  final Duration duration;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _fade;
  Animation<double>? _rise;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    if (widget.index >= 8) return;
    final controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    final curved = CurvedAnimation(
      parent: controller,
      curve: Curves.easeOutCubic,
    );
    _controller = controller;
    _fade = curved;
    _rise = Tween<double>(begin: widget.offset, end: 0).animate(curved);
    final delayMs = 45 * widget.index;
    if (delayMs == 0) {
      controller.forward();
      return;
    }
    _delayTimer = Timer(Duration(milliseconds: delayMs), () {
      if (mounted) controller.forward();
    });
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = _fade;
    final rise = _rise;
    if (fade == null || rise == null) return widget.child;
    return AnimatedBuilder(
      animation: fade,
      builder: (context, child) => Opacity(
        opacity: fade.value,
        child: Transform.translate(
          offset: Offset(0, rise.value),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// 让 Column 的每一项自动依次淡入（前 8 项错峰 45ms，之后直接显示）。
class StaggeredColumn extends StatelessWidget {
  const StaggeredColumn({
    super.key,
    this.crossAxisAlignment = CrossAxisAlignment.center,
    this.mainAxisSize = MainAxisSize.max,
    this.children = const <Widget>[],
  });

  final CrossAxisAlignment crossAxisAlignment;
  final MainAxisSize mainAxisSize;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisSize: mainAxisSize,
      children: [
        for (var i = 0; i < children.length; i++)
          FadeSlideIn(index: i, child: children[i]),
      ],
    );
  }
}
