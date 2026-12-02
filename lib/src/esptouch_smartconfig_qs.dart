import 'dart:async';

import 'package:esptouch_smartconfig_qs/src/esp_touch_result.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// ESP-TOUCH SmartConfig 配网插件。
///
/// 通过手机把目标 AP 的 SSID / 密码广播给运行 ESP-TOUCH 协议的 ESP 设备，
/// 并以流的形式返回配网成功的设备结果。仅支持 Android 与 iOS。
class EsptouchSmartconfig {
  static const MethodChannel _methodChannel =
      MethodChannel('esptouch_smartconfig_qs');

  static const EventChannel _eventChannel =
      EventChannel('esptouch_smartconfig_qs/result');

  /// 是否输出调试日志（仅 debug 构建生效）。
  ///
  /// 排查配网问题时开启；发布到生产环境建议关闭。
  static bool debugLog = true;

  static void _log(String message) {
    if (debugLog && kDebugMode) {
      debugPrint('[esptouch_smartconfig_qs] $message');
    }
  }

  /// 读取当前连接 Wi-Fi 的信息。
  ///
  /// 返回 map 包含 `wifiName`（SSID）、`bssid`、`ip` 等键，值可能为 `null`。
  static Future<Map<String, String?>?> wifiData() async {
    _log('wifiData() -> getWifiData');
    final result = await _methodChannel.invokeMapMethod<String, String>(
      'getWifiData',
    );
    _log('wifiData() <= $result');
    return result;
  }

  /// 启动配网，返回设备上线结果流。
  ///
  /// [ssid] 与 [bssid] 为目标 AP 的 SSID 与 BSSID；[password] 为其密码。
  /// [deviceCount] 为期望配网的设备数量，[isBroad] 控制是否使用广播包。
  static Stream<ESPTouchResult> run({
    required String ssid,
    required String bssid,
    String password = '',
    String deviceCount = '1',
    bool isBroad = true,
  }) {
    _log('run() start: ssid=$ssid, bssid=$bssid, '
        'passwordLength=${password.length}, deviceCount=$deviceCount, '
        'isBroad=$isBroad');
    return _eventChannel
        .receiveBroadcastStream(<String, Object?>{
          'ssid': ssid,
          'bssid': bssid,
          'password': password,
          'deviceCount': deviceCount,
          'isBroad': isBroad ? 'YES' : 'NO',
        })
        .map((event) {
          final result =
              ESPTouchResult.fromMap(event as Map<dynamic, dynamic>);
          _log('device found: bssid=${result.bssid}, ip=${result.ip}');
          return result;
        })
        .handleError((Object error) {
          _log('stream error: $error');
          // 重新抛出，保持调用方 onError 行为不变。
          throw error;
        });
  }
}
