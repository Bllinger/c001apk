import 'dart:io';

import 'package:c001apk_flutter/pages/webview/webview_page.dart';
import 'package:c001apk_flutter/utils/storage_util.dart';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

class _WebPlatform extends InAppWebViewPlatform {
  @override
  PlatformCookieManager createPlatformCookieManager(
          PlatformCookieManagerCreationParams params) =>
      _Cookies(params);

  @override
  PlatformInAppWebViewWidget createPlatformInAppWebViewWidget(
          PlatformInAppWebViewWidgetCreationParams params) =>
      _WebView(params);
}

class _Cookies extends PlatformCookieManager {
  _Cookies(super.params) : super.implementation();

  @override
  Future<bool> deleteCookie(
          {required WebUri url,
          required String name,
          String path = '/',
          String? domain,
          PlatformInAppWebViewController? iosBelow11WebViewController,
          PlatformInAppWebViewController? webViewController}) async =>
      true;
}

class _WebView extends PlatformInAppWebViewWidget {
  _WebView(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const Text('测试网页');

  @override
  T controllerFromPlatform<T>(PlatformInAppWebViewController controller) =>
      controller as T;

  @override
  void dispose() {}
}

class _Controller extends Fake implements PlatformInAppWebViewController {}

void main() {
  late Directory directory;

  setUpAll(() async {
    InAppWebViewPlatform.instance = _WebPlatform();
    directory = await Directory.systemTemp.createTemp('c001apk-webview-');
    Hive.init(directory.path);
    GStorage.settings = await Hive.openBox('settings');
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  testWidgets('external link prompt disappears when leaving its web page',
      (tester) async {
    await tester.pumpWidget(GetMaterialApp(
      home: Scaffold(
        body: TextButton(
          onPressed: () => Get.toNamed('/webview', parameters: {
            'url': 'https://example.test',
            'isLogin': '1',
          }),
          child: const Text('首页'),
        ),
      ),
      getPages: [GetPage(name: '/webview', page: WebviewPage.new)],
    ));
    await tester.tap(find.text('首页'));
    await tester.pumpAndSettle();

    final web = tester.widget<InAppWebView>(find.byType(InAppWebView)).platform;
    final policy = await web.params.shouldOverrideUrlLoading!(
      InAppWebViewController.fromPlatform(platform: _Controller()),
      NavigationAction(
        isForMainFrame: true,
        request: URLRequest(url: WebUri('c001apk-test://external-link')),
      ),
    );
    expect(policy, NavigationActionPolicy.CANCEL);
    await tester.pumpAndSettle();
    final prompt = find.text('当前网页将要打开外部链接，是否打开');
    expect(prompt, findsOneWidget);

    Get.back<void>();
    await tester.pumpAndSettle();
    expect(find.text('首页'), findsOneWidget);
    expect(prompt, findsNothing);
    Get.reset();
  }, skip: Platform.isWindows);
}
