import 'dart:async';

import 'package:esptouch_smartconfig_qs/esptouch_smartconfig_qs.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import 'result_list.dart';

/// 演示 esptouch_smartconfig_qs 完整配网流程的页面。
///
/// 流程：请求定位权限 → 读取当前 Wi-Fi → 配置设备数量/广播 → 启动配网 → 展示结果。
class ProvisioningPage extends StatefulWidget {
  const ProvisioningPage({super.key});

  @override
  State<ProvisioningPage> createState() => _ProvisioningPageState();
}

enum _ProvisionStatus { idle, running, done, error }

class _ProvisioningPageState extends State<ProvisioningPage> {
  final _passwordController = TextEditingController();
  final _deviceCountController = TextEditingController(text: '1');

  StreamSubscription<ESPTouchResult>? _resultSubscription;
  final Set<ESPTouchResult> _results = <ESPTouchResult>{};

  String? _ssid;
  String? _bssid;
  String? _deviceIp;
  bool _isBroad = true;
  bool _readingWifi = false;
  _ProvisionStatus _status = _ProvisionStatus.idle;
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
    super.dispose();
  }

  /// 请求定位权限并读取当前连接的 Wi-Fi 信息。
  Future<void> _loadWifiInfo() async {
    setState(() => _readingWifi = true);

    try {
      final status = await Permission.location.request();
      if (!mounted) return;

      if (!status.isGranted) {
        setState(() {
          _readingWifi = false;
          _message = '需要定位权限才能读取 Wi-Fi 信息（Android 6+ / iOS）。';
        });
        return;
      }

      final wifi = await EsptouchSmartconfig.wifiData();
      if (!mounted) return;

      setState(() {
        _ssid = wifi?['wifiName'];
        _bssid = wifi?['bssid'];
        _deviceIp = wifi?['ip'];
        _readingWifi = false;
        _message = (_ssid == null || _ssid!.isEmpty)
            ? '未读取到 Wi-Fi，请确认手机已连接到 2.4 GHz 网络。'
            : null;
      });
    } catch (e) {
      // 平台通道缺失（如 widget test）、插件未注册等异常都在这里兜底。
      if (!mounted) return;
      setState(() {
        _readingWifi = false;
        _message = '读取 Wi-Fi 失败：$e';
      });
    }
  }

  void _startProvisioning() {
    final ssid = _ssid;
    final bssid = _bssid;
    if (ssid == null || ssid.isEmpty) {
      setState(() => _message = '请先读取到有效的 Wi-Fi SSID。');
      return;
    }

    final deviceCount = int.tryParse(_deviceCountController.text) ?? 1;
    if (deviceCount < 1) {
      setState(() => _message = '设备数量必须大于 0。');
      return;
    }

    _resultSubscription?.cancel();
    _results.clear();

    setState(() {
      _status = _ProvisionStatus.running;
      _message = '正在广播配网信息，请让设备进入配网模式…';
    });

    final stream = EsptouchSmartconfig.run(
      ssid: ssid,
      bssid: bssid ?? '',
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
          _status = _ProvisionStatus.error;
          _message = '配网失败：$error';
        });
      },
      onDone: () {
        if (!mounted) return;
        setState(() {
          if (_status == _ProvisionStatus.running) {
            _status = _ProvisionStatus.done;
            _message = _results.isEmpty
                ? '配网结束，未发现设备。'
                : '配网结束，共发现 ${_results.length} 台设备。';
          }
        });
      },
      cancelOnError: false,
    );
  }

  void _stopProvisioning() {
    _resultSubscription?.cancel();
    _resultSubscription = null;
    if (!mounted) return;
    setState(() {
      _status = _ProvisionStatus.done;
      _message = '已手动停止配网。';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRunning = _status == _ProvisionStatus.running;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ESP-TOUCH 配网演示'),
        backgroundColor: theme.colorScheme.inversePrimary,
        actions: [
          IconButton(
            tooltip: '重新读取 Wi-Fi',
            icon: const Icon(Icons.refresh),
            onPressed: isRunning ? null : _loadWifiInfo,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _WifiInfoCard(
                ssid: _ssid,
                bssid: _bssid,
                ip: _deviceIp,
                loading: _readingWifi,
                onRefresh: _loadWifiInfo,
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('配网参数', style: theme.textTheme.titleMedium),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passwordController,
                        obscureText: true,
                        enabled: !isRunning,
                        decoration: const InputDecoration(
                          labelText: 'Wi-Fi 密码',
                          hintText: '目标 AP 的密码，开放网络可留空',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.password_outlined),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _deviceCountController,
                        enabled: !isRunning,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: '期望设备数量',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.numbers),
                        ),
                      ),
                      SwitchListTile(
                        title: const Text('使用广播包（isBroad）'),
                        subtitle: const Text('关闭则使用组播，部分路由器兼容性不同'),
                        value: _isBroad,
                        onChanged: isRunning
                            ? null
                            : (value) => setState(() => _isBroad = value),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _StatusBanner(status: _status, message: _message),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: isRunning ? null : _startProvisioning,
                icon: const Icon(Icons.wifi),
                label: const Text('开始配网'),
              ),
              if (isRunning) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _stopProvisioning,
                  icon: const Icon(Icons.stop_circle_outlined),
                  label: const Text('停止'),
                ),
              ],
              const SizedBox(height: 16),
              ResultList(results: _results),
            ],
          ),
        ),
      ),
    );
  }
}

class _WifiInfoCard extends StatelessWidget {
  const _WifiInfoCard({
    required this.ssid,
    required this.bssid,
    required this.ip,
    required this.loading,
    required this.onRefresh,
  });

  final String? ssid;
  final String? bssid;
  final String? ip;
  final bool loading;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.wifi, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text('当前 Wi-Fi', style: theme.textTheme.titleMedium),
                const Spacer(),
                if (loading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  IconButton(
                    tooltip: '刷新',
                    icon: const Icon(Icons.refresh, size: 20),
                    onPressed: onRefresh,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _InfoRow(label: 'SSID (wifiName)', value: ssid),
            _InfoRow(label: 'BSSID', value: bssid),
            _InfoRow(label: '本机 IP', value: ip),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text('$label:', style: const TextStyle(color: Colors.grey))),
          Expanded(child: Text(value ?? '—')),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.status, required this.message});

  final _ProvisionStatus status;
  final String? message;

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();

    final (color, icon) = switch (status) {
      _ProvisionStatus.running => (Colors.blue, Icons.hourglass_top),
      _ProvisionStatus.error => (Colors.red, Icons.error_outline),
      _ProvisionStatus.done => (Colors.green, Icons.check_circle_outline),
      _ProvisionStatus.idle => (Colors.grey, Icons.info_outline),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(message!, style: TextStyle(color: color))),
        ],
      ),
    );
  }
}
