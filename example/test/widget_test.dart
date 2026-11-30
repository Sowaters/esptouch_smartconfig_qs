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
      const MethodChannel('flutter.permission_handler'),
      (call) async => switch (call.method) {
        'getPermissionStatus' => 1, // granted
        'requestPermissions' => <int>[1],
        _ => null,
      },
    );
  }

  setUp(mockChannels);

  testWidgets('renders provisioning page', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    // 页面含 CircularProgressIndicator（读取 Wi-Fi 时），有限次 pump 即可，
    // 不能用 pumpAndSettle（无限动画永不收敛）。
    await tester.pump();
    await tester.pump();

    expect(find.text('ESP-TOUCH 配网演示'), findsOneWidget);
    expect(find.text('开始配网'), findsOneWidget);
    expect(find.text('当前 Wi-Fi'), findsOneWidget);
    expect(find.text('配网参数'), findsOneWidget);
  });
}
