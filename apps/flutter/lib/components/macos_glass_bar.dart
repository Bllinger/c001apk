import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class MacGlassAction {
  const MacGlassAction({
    required this.label,
    required this.onPressed,
    this.symbol,
    this.iconOnly = false,
    this.selected = false,
  });

  final String label;
  final String? symbol;
  final bool iconOnly;
  final VoidCallback? onPressed;
  final bool selected;

  ({String label, String? symbol, bool iconOnly, bool selected, bool enabled})
      get appearance => (
            label: label,
            symbol: symbol,
            iconOnly: iconOnly,
            selected: selected,
            enabled: onPressed != null,
          );

  Map<String, Object> toMessage() => {
        'label': label,
        if (symbol != null) 'symbol': symbol!,
        'iconOnly': iconOnly,
        'selected': selected,
        'enabled': onPressed != null,
      };
}

/// Hosts Tahoe's native glass surface in the existing Flutter layout slot.
class MacGlassBar extends StatefulWidget {
  const MacGlassBar({
    super.key,
    required this.actions,
    required this.width,
    required this.height,
    this.inline = false,
  });

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  final List<MacGlassAction> actions;
  final double width;
  final double height;
  final bool inline;

  @override
  State<MacGlassBar> createState() => _MacGlassBarState();
}

class _MacGlassBarState extends State<MacGlassBar> {
  static const _viewType = 'app.awavenue.c001apk/macos_glass';
  static const _channel = MethodChannel(_viewType);
  static final _bars = <int, _MacGlassBarState>{};
  static bool _listening = false;

  int? _viewId;
  bool _visible = false;

  List<Map<String, Object>> get _actions => widget.actions
      .map((action) => action.toMessage())
      .toList(growable: false);

  static Future<void> _handleMethod(MethodCall call) async {
    if (call.method != 'press') return;
    final args = call.arguments;
    if (args is! Map) return;
    final bar = _bars[args['view']];
    final index = args['index'];
    if (bar == null || !bar._visible || index is! int) return;
    if (index >= 0 && index < bar.widget.actions.length) {
      bar.widget.actions[index].onPressed?.call();
    }
  }

  void _onCreated(int id) {
    if (!mounted || !_visible) return;
    if (!_listening) {
      _channel.setMethodCallHandler(_handleMethod);
      _listening = true;
    }
    _detachView();
    _viewId = id;
    _bars[id] = this;
    // State may have changed while the native view was being created.
    unawaited(_update(id));
  }

  Future<void> _update(int id) async {
    await _channel
        .invokeMethod<void>('update', {'view': id, 'actions': _actions});
  }

  @override
  void didUpdateWidget(covariant MacGlassBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final id = _viewId;
    if (id != null &&
        !listEquals(
            oldWidget.actions.map((action) => action.appearance).toList(),
            widget.actions.map((action) => action.appearance).toList())) {
      unawaited(_update(id));
    }
  }

  void _detachView() {
    _bars.remove(_viewId);
    _viewId = null;
  }

  @override
  void dispose() {
    _detachView();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _visible = ModalRoute.isCurrentOf(context) ?? true;
    if (!_visible) _detachView();
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: _visible
          ? ClipRRect(
              // The compositor needs the same outline as NSGlassEffectView.
              borderRadius: BorderRadius.circular(widget.height / 2),
              child: AppKitView(
                viewType: _viewType,
                creationParams: {'inline': widget.inline, 'actions': _actions},
                creationParamsCodec: const StandardMessageCodec(),
                onPlatformViewCreated: _onCreated,
              ),
            )
          : null,
    );
  }
}
