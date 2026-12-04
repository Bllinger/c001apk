import 'dart:convert';
import 'dart:io';

import 'package:c001apk_flutter/main.dart';
import 'package:c001apk_flutter/utils/storage_util.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  test('HTTPS API connects through the macOS proxy selected for its host',
      () async {
    final directory = await Directory.systemTemp.createTemp('c001apk-proxy-');
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });
    Hive.init(directory.path);
    GStorage.settings = await Hive.openBox('settings');

    final proxy = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(proxy.close);
    final greeting = proxy.first;
    final client = CustomHttpOverrides(
      macProxyRoutes: {'127.0.0.1': '127.0.0.1:${proxy.port}'},
    ).createHttpClient(null);
    addTearDown(() => client.close(force: true));
    client.connectionTimeout = const Duration(seconds: 2);

    // A CONNECT tunnel is enough to prove routing without using a real API.
    final request = expectLater(
      client.getUrl(Uri.parse('https://127.0.0.1/v6/main/indexV8')),
      throwsA(isA<HttpException>()),
    );
    final tunnel = await greeting.timeout(const Duration(seconds: 3));
    addTearDown(tunnel.destroy);
    await tunnel
        .cast<List<int>>()
        .transform(ascii.decoder)
        .transform(const LineSplitter())
        .first
        .then((line) => expect(line, 'CONNECT 127.0.0.1:443 HTTP/1.1'));
    tunnel.write('HTTP/1.1 502 Bad Gateway\r\nContent-Length: 0\r\n\r\n');
    await tunnel.flush();
    await request;
  });
}
