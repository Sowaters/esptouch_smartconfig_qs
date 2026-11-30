import 'package:esptouch_smartconfig_qs/esptouch_smartconfig_qs.dart';
import 'package:flutter/material.dart';

/// 展示已配网成功的设备列表。
class ResultList extends StatelessWidget {
  const ResultList({super.key, required this.results});

  final Set<ESPTouchResult> results;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.devices_other, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              '已发现设备（${results.length}）',
              style: theme.textTheme.titleMedium,
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (results.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  '尚无结果。点击「开始配网」后，成功的设备会显示在这里。',
                  style: TextStyle(color: theme.colorScheme.outline),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: results.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final result = results.elementAt(index);
              return _ResultTile(result: result);
            },
          ),
      ],
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.result});

  final ESPTouchResult result;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: Icon(Icons.router, size: 20),
        ),
        title: Text('BSSID: ${result.bssid}'),
        subtitle: Text('IP: ${result.ip}'),
        trailing: const Icon(Icons.check_circle, color: Colors.green),
      ),
    );
  }
}
