import 'package:cached_network_image/cached_network_image.dart';
import 'package:c001apk_flutter/pages/others/imageview_page.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Future<void> openGallery(WidgetTester tester, int count) async {
  final urls =
      List.generate(count, (index) => 'https://example.com/$index.jpg');
  final image = (await tester.runAsync(() => createTestImage()))!;
  final cache = PaintingBinding.instance.imageCache;
  for (final url in urls) {
    cache.putIfAbsent(CachedNetworkImageProvider(url), () {
      return OneFrameImageStreamCompleter(
          Future.value(ImageInfo(image: image.clone())));
    });
  }
  image.dispose();

  await tester.pumpWidget(GetMaterialApp(
    home: const Scaffold(),
    getPages: [GetPage(name: '/imageview', page: ImageViewPage.new)],
  ));
  Get.toNamed<void>('/imageview', arguments: {'imgList': urls});
  await tester.pumpAndSettle();
}

void main() {
  tearDown(Get.reset);

  final previous = find.byTooltip('上一张');
  final next = find.byTooltip('下一张');
  final macOS = TargetPlatformVariant.only(TargetPlatform.macOS);

  testWidgets('desktop buttons turn one page and respect gallery boundaries',
      (tester) async {
    await openGallery(tester, 3);
    expect(find.text('1/3'), findsOneWidget);
    expect(previous, findsNothing);

    await tester.tap(next, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);

    await tester.tap(next, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(find.text('3/3'), findsOneWidget);
    expect(next, findsNothing);

    await tester.tap(previous, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('1/3'), findsOneWidget);
    expect(previous, findsNothing);

    await tester.dragFrom(const Offset(400, 300), const Offset(-360, 0),
        kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);
    expect(previous, findsOneWidget);
  }, variant: macOS);

  testWidgets('a single desktop image has no paging buttons', (tester) async {
    await openGallery(tester, 1);
    expect(find.text('1/1'), findsOneWidget);
    expect(previous, findsNothing);
    expect(next, findsNothing);
  }, variant: macOS);

  testWidgets('mobile gallery keeps swipe navigation', (tester) async {
    await openGallery(tester, 3);
    expect(previous, findsNothing);
    expect(next, findsNothing);

    await tester.dragFrom(const Offset(550, 300), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('2/3'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
