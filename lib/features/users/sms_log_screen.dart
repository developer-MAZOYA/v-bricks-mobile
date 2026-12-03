import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/sms_api.dart';
import '../../core/api/api_client.dart';

class SmsLogScreen extends ConsumerStatefulWidget {
  const SmsLogScreen({super.key});
  @override
  ConsumerState<SmsLogScreen> createState() => _SmsLogScreenState();
}

class _SmsLogScreenState extends ConsumerState<SmsLogScreen> {
  bool _loading = true;
  List<dynamic> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _items = await smsApi.logs();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'SENT': return Colors.green.shade600;
      case 'FAILED': return Colors.red.shade600;
      default: return Colors.orange.shade600;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SMS Log')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _items.isEmpty
                  ? ListView(children: const [
                      SizedBox(height: 100),
                      Center(child: Text('No SMS yet')),
                    ])
                  : ListView.separated(
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final s = _items[i];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _statusColor(s['status'] as String).withOpacity(0.15),
                            child: Icon(Icons.message, color: _statusColor(s['status'] as String), size: 20),
                          ),
                          title: Text(s['recipient'] as String,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(s['message'] as String, maxLines: 2, overflow: TextOverflow.ellipsis),
                          trailing: Text(s['status'] as String,
                              style: TextStyle(
                                  color: _statusColor(s['status'] as String),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11)),
                        );
                      },
                    ),
            ),
    );
  }
}
