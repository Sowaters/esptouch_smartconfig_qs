import 'dart:async';

import 'package:esptouch_smartconfig_qs/esptouch_smartconfig_qs.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// 简洁版 ESP-TOUCH 配网页面。
///
/// SSID / BSSID → 密码、设备数量、广播或组播 → 确认开始 → 结果列表。
class ProvisioningPage extends StatefulWidget {
  const ProvisioningPage({super.key});

  @override
  State<ProvisioningPage> createState() => _ProvisioningPageState();
}

/// 当前构建标记，每次排查问题构建时手动递增，用于肉眼确认手机上
/// 安装的是最新包。
const String _buildTag = 'build 20261202-2';

class _ProvisioningPageState extends State<ProvisioningPage> {
  final _passwordController = TextEditingController();
  final _deviceCountController = TextEditingController(text: '1');
  final _ssidController = TextEditingController();
  final _bssidController = TextEditingController();

  StreamSubscription<ESPTouchResult>? _resultSubscription;
  final Set<ESPTouchResult> _results = <ESPTouchResult>{};

  String? _ip;
  bool _isBroad = true;
  bool _obscurePassword = true;
  bool _readingWifi = false;
  bool _running = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _loadWifiInfo();
  }

  @override
  void dispose() {
    _resultSubscription?.cancel();
    _passwordController.dispose();
    _deviceCountController.dispose();
    _ssidController.dispose();
    _bssidController.dispose();
    super.dispose();
  }

  Future<void> _loadWifiInfo() async {
    setState(() => _readingWifi = true);
    try {
      final status = await Permission.location.request();
      debugPrint('[esptouch_demo] location permission => $status');
      if (!mounted) return;
      if (!status.isGranted) {
        setState(() {
          _readingWifi = false;
          _message = status.isPermanentlyDenied
              ? '定位权限被永久拒绝，请到系统设置中手动开启。'
              : '需要定位权限才能读取 Wi-Fi 信息（Android 6+ / iOS）。';
        });
        return;
      }

      final wifi = await EsptouchSmartconfig.wifiData();
      debugPrint('[esptouch_demo] wifiData => $wifi');
      if (!mounted) return;
      setState(() {
        _ssidController.text = wifi?['wifiName'] ?? '';
        _bssidController.text = wifi?['bssid'] ?? '';
        _ip = wifi?['ip'];
        _readingWifi = false;
        if (_ssidController.text.isEmpty) {
          _message = '未读取到 Wi-Fi，请确认手机已连接到 2.4 GHz 网络，'
              '或手动输入 SSID。';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _readingWifi = false;
        _message = '读取 Wi-Fi 失败：$e';
      });
    }
  }

  void _startProvisioning() {
    final ssid = _ssidController.text.trim();
    if (ssid.isEmpty) {
      _showMessage('请先读取或手动输入有效的 Wi-Fi SSID。');
      return;
    }
    final bssid = _bssidController.text.trim();
    final deviceCount = int.tryParse(_deviceCountController.text) ?? 1;
    if (deviceCount < 1) {
      _showMessage('设备数量必须大于 0。');
      return;
    }

    _resultSubscription?.cancel();
    _results.clear();
    setState(() {
      _running = true;
      _message = null;
    });

    final stream = EsptouchSmartconfig.run(
      ssid: ssid,
      bssid: bssid,
      password: _passwordController.text,
      deviceCount: '$deviceCount',
      isBroad: _isBroad,
    );
    _resultSubscription = stream.listen(
      (result) {
        if (!mounted) return;
        setState(() => _results.add(result));
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _running = false;
          _message = '配网失败：$error';
        });
      },
      onDone: () {
        if (!mounted) return;
        setState(() {
          _running = false;
          _message = _results.isEmpty
              ? '配网结束，未发现设备。'
              : '配网结束，共发现 ${_results.length} 台设备。';
        });
      },
      cancelOnError: false,
    );
  }

  void _stopProvisioning() {
    _resultSubscription?.cancel();
    _resultSubscription = null;
    setState(() {
      _running = false;
      _message = '已手动停止配网。';
    });
  }

  void _showMessage(String message) {
    setState(() => _message = message);
  }

  void _showHelp() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('使用说明'),
        content: const Text(
          '1. 手机连接到 2.4 GHz 的 Wi-Fi。\n'
          '2. 填入该 Wi-Fi 的密码。\n'
          '3. 让 ESP 设备进入配网模式。\n'
          '4. 点击「确认」开始配网。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('知道了'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('EspTouch'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: '使用说明',
            icon: const Icon(Icons.info_outline),
            onPressed: _showHelp,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _ssidController,
                      enabled: !_running && !_readingWifi,
                      decoration: const InputDecoration(
                        labelText: 'SSID',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _bssidController,
                      enabled: !_running,
                      decoration: const InputDecoration(
                        labelText: 'BSSID',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (!_readingWifi)
                      _WifiLine(label: 'IP', value: _ip, loading: false),
                    if (!_readingWifi && _ssidController.text.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '未自动读取到 SSID：请确认已连接 Wi-Fi 并授予定位权限，'
                          'iOS 还需要 Access WiFi Information capability。',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.hintColor,
                          ),
                        ),
                      ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      enabled: !_running,
                      decoration: InputDecoration(
                        labelText: '密码',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          tooltip: _obscurePassword ? '显示密码' : '隐藏密码',
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: 160,
                      child: TextField(
                        controller: _deviceCountController,
                        enabled: !_running,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: '设备数量',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    RadioGroup<bool>(
                      groupValue: _isBroad,
                      onChanged: (value) {
                        if (_running) return;
                        setState(() => _isBroad = value ?? true);
                      },
                      child: const Row(
                        children: [
                          Radio<bool>(value: true),
                          Text('广播'),
                          SizedBox(width: 16),
                          Radio<bool>(value: false),
                          Text('组播'),
                        ],
                      ),
                    ),
                    if (_message != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _message!,
                        style: TextStyle(color: theme.colorScheme.primary),
                      ),
                      if (_message!.contains('永久拒绝')) ...[
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: openAppSettings,
                          icon: const Icon(Icons.settings, size: 18),
                          label: const Text('打开系统设置'),
                        ),
                      ],
                    ],
                    if (_results.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text('已发现设备'),
                      const SizedBox(height: 8),
                      for (final result in _results)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '${result.bssid}  ·  ${result.ip}',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                    ],
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        _buildTag,
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.hintColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _running ? _stopProvisioning : _startProvisioning,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(_running ? '停止' : '确认'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WifiLine extends StatelessWidget {
  const _WifiLine({
    required this.label,
    required this.value,
    required this.loading,
  });

  final String label;
  final String? value;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RichText(
      text: TextSpan(
        style: TextStyle(fontSize: 16, color: theme.textTheme.bodyLarge?.color),
        children: [
          TextSpan(
            text: '$label: ',
            style: TextStyle(color: theme.colorScheme.primary),
          ),
          TextSpan(text: loading ? '读取中…' : (value ?? '—')),
        ],
      ),
    );
  }
}
