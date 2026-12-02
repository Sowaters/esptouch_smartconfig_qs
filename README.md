# esptouch_smartconfig_qs

Flutter plugin for [Espressif ESP-TOUCH](https://www.espressif.com/en/products/software/esp-touch/overview) SmartConfig Wi-Fi provisioning on Android and iOS.

It broadcasts the target access point's SSID and password from the phone so that ESP8266EX / ESP32 devices running the ESP-TOUCH protocol can join the network. Provisioning results are delivered as a Dart stream, and the Espressif native protocol sources are bundled inside the plugin (no extra native dependency).

> If you need a pure-Dart implementation that also works on desktop, see [`esp_smartconfig`](https://pub.dev/packages/esp_smartconfig).

## Supported platforms

| Android | iOS |
| :---: | :---: |
| ✅ | ✅ |

## Installation

```yaml
dependencies:
  esptouch_smartconfig_qs: ^1.1.1
```

## Platform setup

### Android

Add the following permissions to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_WIFI_STATE" />
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
<uses-permission android:name="android.permission.CHANGE_WIFI_MULTICAST_STATE" />
<uses-permission android:name="android.permission.CHANGE_WIFI_STATE" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
```

`ACCESS_FINE_LOCATION` is a dangerous permission on Android 6.0 (API 23) and above — request it at runtime before starting provisioning.

### iOS

Add location usage descriptions to `ios/Runner/Info.plist` (required because SSID/BSSID reading uses the Network Extension / CoreLocation APIs):

```xml
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>Used to read Wi-Fi information for device provisioning.</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>Used to read Wi-Fi information for device provisioning.</string>
```

Note that iOS 14+ requires the multicast entitlement and location permission for the app to obtain Wi-Fi SSID/BSSID and send the SmartConfig packets.

**Important — Access WiFi Information entitlement (iOS 14+):**
Without it, `CNCopyCurrentNetworkInfo` returns empty SSID/BSSID. Add the **Access WiFi Information** capability in Xcode (*Signing & Capabilities* → *+ Capability*), or create `ios/Runner/Runner.entitlements` with:

```xml
<key>com.apple.developer.networking.wifi-info</key>
<true/>
```

and reference it in your Runner target's build settings (`CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;`). Both conditions must hold for real SSID/BSSID to be returned:

1. The app has the Access WiFi Information entitlement.
2. The user has granted location permission at runtime (the example app requests it before calling `wifiData()`).

Otherwise `wifiData()` returns `wifiName`/`bssid` as empty strings (the local IP is still readable).

## Usage

```dart
import 'package:esptouch_smartconfig_qs/esptouch_smartconfig_qs.dart';

// 1. Read the currently connected Wi-Fi (SSID / BSSID).
final wifi = await EsptouchSmartconfig.wifiData();
final ssid = wifi?['wifiName'] ?? ''; // note: key is `wifiName`, not `ssid`
final bssid = wifi?['bssid'] ?? '';

// 2. Start provisioning and listen for connected devices.
final Stream<ESPTouchResult> stream = EsptouchSmartconfig.run(
  ssid: ssid,
  bssid: bssid,
  password: 'your-wifi-password',
  deviceCount: '1',
  isBroad: true,
);

final subscription = stream.listen(
  (result) {
    // result.ip    -> device IP on the local network
    // result.bssid -> device MAC address
    print('Device connected: ${result.bssid} @ ${result.ip}');
  },
  onError: (error) => print('Provisioning failed: $error'),
  onDone: () => print('Provisioning stream closed'),
);

// 3. Cancel when you are done (e.g. on dispose).
subscription.cancel();
```

`ESPTouchResult` implements `==` and `hashCode` based on `ip` and `bssid`, so results can be stored in a `Set` without duplicates.

### API

| Member | Description |
| --- | --- |
| `EsptouchSmartconfig.wifiData()` | Returns the current Wi-Fi info as `Map<String, String?>?`. Keys: `wifiName` (SSID), `bssid`, `ip` — values may be `null`. |
| `EsptouchSmartconfig.run({...})` | Starts provisioning and returns a `Stream<ESPTouchResult>`. Parameters: `ssid`, `bssid` (required), `password`, `deviceCount` (default `'1'`), `isBroad` (default `true`). |

## Notes

- SmartConfig has no built-in timeout — cancel the stream subscription yourself when done.
- Keep the phone connected to the target 2.4 GHz Wi-Fi network during provisioning; ESP-TOUCH does not support 5 GHz.
- The plugin requires Android `minSdkVersion 21` and iOS 12.0 or above.

## License

MIT — see [LICENSE](LICENSE).
