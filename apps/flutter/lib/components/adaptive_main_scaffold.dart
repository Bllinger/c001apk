import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../utils/storage_util.dart';
import 'expressive_navigation_bar.dart';
import 'liquid_navigation_bar.dart';
import 'macos_glass_bar.dart';

/// The page subtree stays in the same slot when navigation style or width changes.
class AdaptiveMainScaffold extends StatelessWidget {
  const AdaptiveMainScaffold({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.bodyBuilder,
    this.railTrailing,
    this.navigationHidden,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget Function(BuildContext context, bool useRail) bodyBuilder;
  final Widget? railTrailing;

  /// While true (e.g. a detail is being read in place), the floating capsule
  /// slides away so the reading toolbar owns the bottom edge.
  final ValueListenable<bool>? navigationHidden;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: GStorage.settings.listenable(keys: [
          SettingsBoxKey.floatingNavigation,
          SettingsBoxKey.liquidGlass,
          SettingsBoxKey.liquidGlassLevel,
        ]),
        builder: (context, _, __) =>
            LayoutBuilder(builder: (context, constraints) {
          final wide =
              constraints.maxWidth - MediaQuery.paddingOf(context).horizontal >=
                  600;
          final floating = GStorage.floatingNavigation;
          final nativeGlass = MacGlassBar.supported && GStorage.liquidGlass;
          // Three destinations do not justify a full-height column. Floating
          // navigation stays a compact bottom capsule on every width; only the
          // standard style uses a rail on wide windows.
          final useRail = wide && !floating;
          final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
          return Scaffold(
            backgroundColor: nativeGlass && floating && selectedIndex == 0
                ? Colors.transparent
                : null,
            // Scaffold inserts a different element tree when extendBody changes.
            // Keep it enabled and reserve the standard bar with stable wrappers so
            // preference/width changes cannot unmount account pages or their scrolls.
            extendBody: true,
            body: Builder(builder: (context) {
              final media = MediaQuery.of(context);
              final reserve = !useRail && !keyboard && !floating;
              return Padding(
                padding:
                    EdgeInsets.only(bottom: reserve ? media.padding.bottom : 0),
                child: MediaQuery(
                  data: media.copyWith(
                    padding: reserve
                        ? media.padding.copyWith(bottom: 0)
                        : media.padding,
                    // Nested page FABs use viewPadding; lists use padding.
                    viewPadding: !useRail && floating && !keyboard
                        ? media.viewPadding
                            .copyWith(bottom: media.padding.bottom)
                        : media.viewPadding,
                  ),
                  child: SafeArea(
                    top: false,
                    bottom: false,
                    child: Row(children: [
                      SizedBox(
                        width: useRail ? 144 : 0,
                        child: Offstage(
                          offstage: !useRail,
                          child: !useRail
                              ? const SizedBox.shrink()
                              : Stack(
                                  children: [
                                    Positioned.fill(
                                        child: Center(
                                            child: NavigationRail(
                                      groupAlignment: 0,
                                      extended: true,
                                      minExtendedWidth: 144,
                                      selectedIndex: selectedIndex,
                                      onDestinationSelected:
                                          onDestinationSelected,
                                      labelType: NavigationRailLabelType.none,
                                      destinations: const [
                                        NavigationRailDestination(
                                            icon: Icon(Icons.home_outlined),
                                            selectedIcon: Icon(Icons.home),
                                            label: Text('主页')),
                                        NavigationRailDestination(
                                            icon: Icon(Icons.feed_outlined),
                                            selectedIcon: Icon(Icons.feed),
                                            label: Text('关注')),
                                        NavigationRailDestination(
                                            icon: Icon(Icons.person_outline),
                                            selectedIcon: Icon(Icons.person),
                                            label: Text('我的')),
                                      ],
                                    ))),
                                    if (railTrailing != null)
                                      Positioned(
                                          left: 0,
                                          right: 0,
                                          bottom: 16,
                                          child: Center(child: railTrailing)),
                                  ],
                                ),
                        ),
                      ),
                      Expanded(child: bodyBuilder(context, useRail)),
                    ]),
                  ),
                ),
              );
            }),
            bottomNavigationBar: useRail || keyboard
                ? null
                : floating
                    ? _HidingNavigation(
                        hidden: navigationHidden,
                        hideImmediately: nativeGlass,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          heightFactor: 1,
                          child: nativeGlass
                              ? _macNavigation(wide)
                              : SizedBox(
                                  // Slightly narrower than the phone capsule; the
                                  // bar keeps its 20dp side insets inside.
                                  width: wide ? 272 : null,
                                  child: LiquidNavigationBar(
                                    selectedIndex: selectedIndex,
                                    onDestinationSelected:
                                        onDestinationSelected,
                                    refract: GStorage.liquidGlass,
                                    level: GStorage.liquidGlassLevel,
                                  ),
                                ),
                        ),
                      )
                    : _HidingNavigation(
                        hidden: MacGlassBar.supported ? navigationHidden : null,
                        hideImmediately: true,
                        child: ExpressiveNavigationBar(
                          selectedIndex: selectedIndex,
                          onDestinationSelected: onDestinationSelected,
                        ),
                      ),
          );
        }),
      );

  Widget _macNavigation(bool wide) {
    const destinations = [
      ('首页', 'house'),
      ('关注', 'person.2'),
      ('我的', 'person.crop.circle'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: MacGlassBar(
        width: wide ? 272 : 360,
        height: 56,
        actions: [
          for (final (index, (label, symbol)) in destinations.indexed)
            MacGlassAction(
              label: label,
              symbol: symbol,
              selected: selectedIndex == index,
              onPressed: () => onDestinationSelected(index),
            ),
        ],
      ),
    );
  }
}

class _HidingNavigation extends StatelessWidget {
  const _HidingNavigation({
    required this.hidden,
    required this.child,
    required this.hideImmediately,
  });
  final ValueListenable<bool>? hidden;
  final Widget child;
  final bool hideImmediately;

  @override
  Widget build(BuildContext context) {
    final listenable = hidden;
    if (listenable == null) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: listenable,
      child: child,
      builder: (context, hide, child) {
        // AppKit views have their own compositing layer. Remove the native bar
        // before presenting the native reading toolbar in the same slot.
        if (hideImmediately) return hide ? const SizedBox.shrink() : child!;
        final duration = MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 280);
        return IgnorePointer(
          ignoring: hide,
          child: ExcludeFocus(
            excluding: hide,
            child: ExcludeSemantics(
              excluding: hide,
              child: AnimatedSlide(
                offset: hide ? const Offset(0, 1.4) : Offset.zero,
                duration: duration,
                curve: Curves.easeInOutCubicEmphasized,
                child: AnimatedOpacity(
                  opacity: hide ? 0 : 1,
                  duration: duration,
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
