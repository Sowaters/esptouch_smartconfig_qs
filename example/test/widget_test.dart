import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:esptouch_smartconfig_qs_example/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// 为示例应用提供稳定的平台通道返回值，避免依赖真实设备。
  void mockChannels() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('esptouch_smartconfig_qs'),
      (call) async => switch (call.method) {
        'getWifiData' => <String, String>{
            'wifiName': 'Test-AP',
            'bssid': 'aa:bb:cc:dd:ee:ff',
            'ip': '192.168.1.10',
          },
        _ => null,
      },
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/permissions/methods'),
      (call) async => switch (call.method) {
        'checkPermissionStatus' => 1, // granted
        // permission_handler 期望返回 Map<权限值, 状态值>；Permission.location 的值是 3。
        'requestPermissions' => <int, int>{3: 1},
        _ => null,
      },
    );
  }

  setUp(mockChannels);

  testWidgets('renders simple provisioning page', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    // 页面含异步读取，有限次 pump 即可；不能用 pumpAndSettle。
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(find.text('EspTouch'), findsOneWidget);
    expect(find.text('密码'), findsOneWidget);
    expect(find.text('设备数量'), findsOneWidget);
    expect(find.text('广播'), findsOneWidget);
    expect(find.text('组播'), findsOneWidget);
    expect(find.text('确认'), findsOneWidget);
    // 自动读取到的 SSID 应直接填充进输入框。
    expect(find.widgetWithText(TextField, 'Test-AP'), findsOneWidget);
  });
}
