import 'dart:io';

import 'package:c001apk_flutter/components/adaptive_main_scaffold.dart';
import 'package:c001apk_flutter/components/liquid_navigation_bar.dart';
import 'package:c001apk_flutter/components/liquid_top_bar.dart';
import 'package:c001apk_flutter/components/macos_glass_bar.dart';
import 'package:flutter/services.dart';
import 'package:c001apk_flutter/constants/liquid_glass_level.dart';
import 'package:c001apk_flutter/components/common_body.dart';
import 'package:c001apk_flutter/components/adaptive_card_list.dart';
import 'package:c001apk_flutter/logic/model/feed/datum.dart';
import 'package:c001apk_flutter/logic/state/loading_state.dart';
import 'package:c001apk_flutter/pages/common/common_controller.dart';
import 'package:c001apk_flutter/utils/storage_util.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:get/get.dart';

class _FeedController extends CommonController {
  @override
  Future<LoadingState> customGetData() async => LoadingState.empty();
}

void main() {
  late Directory directory;
  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('main-navigation-');
    Hive.init(directory.path);
    GStorage.settings = await Hive.openBox('settings');
  });
  setUp(() => GStorage.settings.clear());
  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  Future<void> mount(
    WidgetTester tester, {
    TargetPlatform platform = TargetPlatform.android,
    double width = 400,
    double bottom = 24,
    double keyboard = 0,
    Widget? body,
    ValueChanged<int>? onSelected,
    ValueListenable<bool>? navigationHidden,
  }) async {
    await tester.binding.setSurfaceSize(Size(width, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(platform: platform),
      home: MediaQuery(
        data: MediaQueryData(
            size: Size(width, 800),
            padding: EdgeInsets.only(bottom: bottom),
            viewPadding: EdgeInsets.only(bottom: bottom),
            viewInsets: EdgeInsets.only(bottom: keyboard)),
        child: AdaptiveMainScaffold(
          selectedIndex: 0,
          onDestinationSelected: onSelected ?? (_) {},
          navigationHidden: navigationHidden,
          bodyBuilder: (_, useRail) =>
              body ??
              Builder(
                  builder: (context) => ListView.builder(
                        padding: EdgeInsets.only(
                            bottom: MediaQuery.paddingOf(context).bottom),
                        itemCount: 30,
                        itemBuilder: (_, i) =>
                            SizedBox(height: 100, child: Text('项目 $i')),
                      )),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('category labels center vertically in the toolbar capsule',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: SizedBox(
          width: 202,
          height: 48,
          child: LiquidNavigationBar.tabs(
            selectedIndex: 0,
            labels: const ['动态', '热门', '话题', '数码', '酷图'],
            onDestinationSelected: (_) {},
          ),
        ),
      ),
    ));
    final capsule = find.byKey(const ValueKey('liquid-tabs-surface'));
    final selected = find.widgetWithText(TextButton, '动态');
    final label = find.text('动态');
    expect(tester.getCenter(selected).dy, tester.getCenter(capsule).dy);
    expect(tester.getCenter(label).dy, tester.getCenter(capsule).dy);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('Mac native glass platform view uses the capsule outline',
      (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    const bridge = MethodChannel('app.awavenue.c001apk/macos_glass');
    messenger.setMockMethodCallHandler(
        SystemChannels.platform_views, (_) async => null);
    messenger.setMockMethodCallHandler(bridge, (_) async => null);

    for (final (width, height) in [(108.0, 48.0), (360.0, 56.0)]) {
      await tester.pumpWidget(MaterialApp(
        home: Center(
          child: MacGlassBar(actions: const [], width: width, height: height),
        ),
      ));
      await tester.pumpAndSettle();
      final platformView = find.byType(AppKitView);
      expect(platformView, findsOneWidget);
      final mask =
          find.ancestor(of: platformView, matching: find.byType(ClipRRect));
      expect(mask, findsOneWidget);
      expect(tester.widget<ClipRRect>(mask).borderRadius,
          BorderRadius.circular(height / 2));
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('Mac glass toolbar floats over the feed at both widths',
      (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    const bridge = MethodChannel('app.awavenue.c001apk/macos_glass');
    messenger.setMockMethodCallHandler(
        SystemChannels.platform_views, (_) async => null);
    messenger.setMockMethodCallHandler(bridge, (_) async => null);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    const firstCard = ValueKey('first-feed-card');

    for (final width in [400.0, 1100.0]) {
      await tester.binding.setSurfaceSize(Size(width, 800));
      await tester.pumpWidget(MaterialApp(
        home: LiquidTopBarScaffold(
          title: const Text('分类'),
          glassTitle: (_) => const Text('分类'),
          macGlassToolbar: (_, height) => MacGlassBar(
            width: 378,
            height: height,
            inline: true,
            actions: [
              MacGlassAction(label: '动态', selected: true, onPressed: () {}),
              MacGlassAction(
                  label: '搜索', symbol: 'magnifyingglass', onPressed: () {}),
              MacGlassAction(
                  label: '编辑主页分类',
                  symbol: 'slider.horizontal.3',
                  iconOnly: true,
                  onPressed: () {}),
            ],
          ),
          onSearch: () {},
          body: Builder(
            builder: (context) => ListView(
              controller: scroll,
              padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
              children: const [
                SizedBox(key: firstCard, height: 110),
                SizedBox(height: 1400),
              ],
            ),
          ),
        ),
      ));
      scroll.jumpTo(0);
      await tester.pumpAndSettle();

      final bar = find.byType(AppKitView).first;
      final atRest = tester.getRect(bar);
      expect(atRest.height, 56); // Match the bottom Mac navigation capsule.
      expect(tester.getRect(find.byType(ListView)).top,
          lessThanOrEqualTo(atRest.top));
      expect(tester.getRect(find.byKey(firstCard)).top,
          greaterThanOrEqualTo(atRest.bottom));
      scroll.jumpTo(55);
      await tester.pumpAndSettle();

      final scrolledCard = tester.getRect(find.byKey(firstCard));
      expect(scrolledCard.top, lessThan(atRest.bottom));
      expect(scrolledCard.bottom, greaterThan(atRest.top));
      expect(tester.getRect(bar), atRest);
      expect(find.byType(AppKitView), findsOneWidget);
      expect(atRest.center.dx, closeTo(width / 2, 0.5));
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('Mac reading replaces navigation even with floating controls off',
      (tester) async {
    final reading = ValueNotifier(false);
    addTearDown(reading.dispose);
    await tester.runAsync(
        () => GStorage.settings.put(SettingsBoxKey.floatingNavigation, false));
    await mount(tester, width: 440, navigationHidden: reading);
    expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
    reading.value = true;
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);
    reading.value = false;
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('Android floats over real content and reserves the bottom once',
      (tester) async {
    await mount(tester);
    expect(find.byType(LiquidNavigationBar), findsOneWidget);
    final list = tester.getRect(find.byType(ListView));
    expect(list.bottom, 800);
    final inset =
        tester.widget<ListView>(find.byType(ListView)).padding! as EdgeInsets;
    expect(inset.bottom, 102); // 64 content + 14 top + 24 safe bottom.
    await tester.drag(find.byType(ListView), const Offset(0, -4000));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('项目 29')).bottom, lessThanOrEqualTo(698));
  });

  testWidgets(
      'common feed reads the local reserved inset instead of the navigator inset',
      (tester) async {
    final controller = _FeedController()..isEnd = true;
    controller.loadingState.value = LoadingState.success([
      Datum(id: '1', entityType: 'feed'),
    ]);
    await tester.pumpWidget(GetMaterialApp(
        home: MediaQuery(
      data: const MediaQueryData(padding: EdgeInsets.only(bottom: 102)),
      child: Scaffold(
          body: commonBody(controller,
              itemBuilder: (_) => const SizedBox(height: 100))),
    )));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<AdaptiveCardList>(find.byType(AdaptiveCardList))
            .padding
            .bottom,
        112);
    await tester.pumpWidget(const SizedBox());
    Get.reset();
  });

  testWidgets('space beside the capsule passes scrolling to the feed',
      (tester) async {
    await mount(tester);
    final scroll =
        tester.state<ScrollableState>(find.byType(Scrollable)).position;
    final bar =
        tester.getRect(find.byKey(const ValueKey('liquid-drag-surface')));
    await tester.dragFrom(Offset(20, bar.center.dy), const Offset(0, -160));
    await tester.pumpAndSettle();
    expect(scroll.pixels, greaterThan(60));
  });

  testWidgets(
      'a nested page floating action button stays above the expanded capsule',
      (tester) async {
    await mount(tester,
        width: 360,
        body: Scaffold(
          floatingActionButton: FloatingActionButton(
              onPressed: () {}, child: const Icon(Icons.add)),
          body: const SizedBox.expand(),
        ));
    final bar =
        tester.getRect(find.byKey(const ValueKey('liquid-drag-surface')));
    final fab = tester.getRect(find.byType(FloatingActionButton));
    expect(fab.bottom, lessThanOrEqualTo(bar.top - 14));
  });

  testWidgets('transparent capsule corners pass scrolling to the feed',
      (tester) async {
    await mount(tester);
    final scroll =
        tester.state<ScrollableState>(find.byType(Scrollable)).position;
    final bar =
        tester.getRect(find.byKey(const ValueKey('liquid-drag-surface')));
    await tester.dragFrom(
        bar.topLeft + const Offset(1, 1), const Offset(0, -160));
    await tester.pumpAndSettle();
    expect(scroll.pixels, greaterThan(60));
  });

  testWidgets('Windows uses floating navigation on a narrow window',
      (tester) async {
    await mount(tester, platform: TargetPlatform.windows);
    expect(find.byType(LiquidNavigationBar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('Windows glass preferences and width changes preserve the feed',
      (tester) async {
    await mount(tester, platform: TargetPlatform.windows, width: 1280);
    expect(
        tester
            .widget<LiquidNavigationBar>(find.byType(LiquidNavigationBar))
            .direction,
        Axis.horizontal);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    final scroll =
        tester.state<ScrollableState>(find.byType(Scrollable)).position;
    final offset = scroll.pixels;
    await tester.binding.setSurfaceSize(const Size(500, 800));
    await tester.pumpAndSettle();
    expect(find.byType(LiquidNavigationBar), findsOneWidget);
    await tester
        .runAsync(() => GStorage.settings.put('floatingNavigation', false));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.state<ScrollableState>(find.byType(Scrollable)).position,
        same(scroll));
    expect(scroll.pixels, closeTo(offset, 1));
  });

  testWidgets(
      'wide Android keeps the bottom capsule and resizing preserves scroll',
      (tester) async {
    await mount(tester, width: 400);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    final scroll =
        tester.state<ScrollableState>(find.byType(Scrollable)).position;
    final offset = scroll.pixels;
    await tester.binding.setSurfaceSize(const Size(900, 800));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<LiquidNavigationBar>(find.byType(LiquidNavigationBar))
            .direction,
        Axis.horizontal);
    expect(
        identical(
            tester.state<ScrollableState>(find.byType(Scrollable)).position,
            scroll),
        isTrue);
    expect(scroll.pixels, closeTo(offset, 1));
  });

  testWidgets('wide floating navigation is a compact centered bottom capsule',
      (tester) async {
    final selections = <int>[];
    await mount(tester,
        width: 1280,
        platform: TargetPlatform.windows,
        onSelected: selections.add);
    final surface = find.byKey(const ValueKey('liquid-drag-surface'));
    final rect = tester.getRect(surface);
    expect(rect.center.dx, closeTo(640, 1));
    expect(rect.bottom, greaterThan(700));
    expect(rect.width, greaterThan(rect.height));
    expect(rect.width, lessThan(248));
    await tester.dragFrom(
        Offset(rect.left + 35, rect.center.dy), Offset(rect.width - 50, 0));
    await tester.pumpAndSettle();
    expect(selections.last, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the capsule yields the bottom edge while reading in place',
      (tester) async {
    final hidden = ValueNotifier(false);
    addTearDown(hidden.dispose);
    await mount(tester,
        width: 1280,
        platform: TargetPlatform.windows,
        navigationHidden: hidden);
    final surface = find.byKey(const ValueKey('liquid-drag-surface'));
    expect(surface.hitTestable(), findsOneWidget);
    hidden.value = true;
    await tester.pumpAndSettle();
    expect(surface.hitTestable(), findsNothing);
    expect(tester.getRect(surface).top, greaterThan(800));
    hidden.value = false;
    await tester.pumpAndSettle();
    expect(surface.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'wide standard navigation remains centered when floating is disabled',
      (tester) async {
    await tester.runAsync(
        () => GStorage.settings.put(SettingsBoxKey.floatingNavigation, false));
    await mount(tester, width: 1280);
    final top = tester.getRect(find.text('主页')).top;
    final bottom = tester.getRect(find.text('我的')).bottom;
    expect((top + bottom) / 2, closeTo(400, 40));
    expect(
        tester
            .widget<NavigationRail>(find.byType(NavigationRail))
            .groupAlignment,
        0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('style preference changes keep the mounted feed and its offset',
      (tester) async {
    await mount(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    final scroll =
        tester.state<ScrollableState>(find.byType(Scrollable)).position;
    final offset = scroll.pixels;
    await tester
        .runAsync(() => GStorage.settings.put('floatingNavigation', false));
    await tester.pumpAndSettle();
    expect(find.byType(LiquidNavigationBar), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(
        identical(
            tester.state<ScrollableState>(find.byType(Scrollable)).position,
            scroll),
        isTrue);
    expect(scroll.pixels, closeTo(offset, 1));
  });

  testWidgets('switching glass levels reaches the bar without remounting feeds',
      (tester) async {
    await mount(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    final scroll =
        tester.state<ScrollableState>(find.byType(Scrollable)).position;
    final offset = scroll.pixels;
    for (final level in LiquidGlassLevel.values) {
      await tester.runAsync(
          () => GStorage.settings.put('liquidGlassLevel', level.storedValue));
      await tester.pumpAndSettle();
      expect(
          tester
              .widget<LiquidNavigationBar>(find.byType(LiquidNavigationBar))
              .level,
          level);
      expect(
          identical(
              tester.state<ScrollableState>(find.byType(Scrollable)).position,
              scroll),
          isTrue);
      expect(scroll.pixels, closeTo(offset, 1));
    }
  });

  testWidgets(
      'the software keyboard hides navigation instead of covering input',
      (tester) async {
    await mount(tester, keyboard: 300);
    expect(find.byType(LiquidNavigationBar), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
  });
}
