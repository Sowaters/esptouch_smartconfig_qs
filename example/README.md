# esptouch_smartconfig_qs example

A runnable demo of the `esptouch_smartconfig_qs` plugin.

It walks through the full provisioning flow:

1. Requests the runtime location permission.
2. Reads the currently connected Wi-Fi (`wifiName` / `bssid` / `ip`).
3. Lets you set the Wi-Fi password, expected device count and broadcast mode.
4. Starts SmartConfig and shows each connected device (IP + BSSID) as it arrives.
5. Supports stopping the stream manually and re-reading Wi-Fi info.

## Run

```bash
cd example
flutter pub get
flutter run
```

Use a physical phone connected to a **2.4 GHz** Wi-Fi network — ESP-TOUCH does not support 5 GHz, and the simulator cannot read real Wi-Fi info.

### Android

Permissions are declared in `android/app/src/main/AndroidManifest.xml`. `ACCESS_FINE_LOCATION` is requested at runtime via `permission_handler`.

### iOS

Location usage descriptions are in `ios/Runner/Info.plist`. iOS 14+ may additionally require the multicast networking entitlement and, in some cases, Apple's multicast API permission for your bundle id.

## Notes

- Provisioning has no built-in timeout; the demo stops the subscription when you tap "停止" or when the stream closes.
- `ESPTouchResult` de-duplicates by `ip` + `bssid`, so results are stored in a `Set`.
