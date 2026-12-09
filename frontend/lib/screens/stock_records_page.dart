import 'package:flutter/material.dart';

import '../models/item.dart';
import '../services/api_service.dart';

class StockRecordsPage extends StatefulWidget {
  const StockRecordsPage({super.key, required this.api, required this.item});

  final ApiService api;
  final Item item;

  @override
  State<StockRecordsPage> createState() => _StockRecordsPageState();
}

class _StockRecordsPageState extends State<StockRecordsPage> {
  List<StockRecord> _records = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadRecords();
  }

  Future<void> _loadRecords() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final records = await widget.api.fetchRecords(widget.item);
      if (mounted) setState(() => _records = records);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.item.name} · 库存记录'),
        actions: [
          IconButton(onPressed: _loadRecords, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _body(),
    );
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null)
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _loadRecords, child: const Text('重新加载')),
          ],
        ),
      );
    if (_records.isEmpty) return const Center(child: Text('暂无库存操作记录'));
    return RefreshIndicator(
      onRefresh: _loadRecords,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: _records.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, index) => _recordCard(_records[index]),
      ),
    );
  }

  Widget _recordCard(StockRecord record) {
    final inbound = record.operationType == 'IN';
    final color = inbound ? Colors.green : Colors.deepOrange;
    final date = DateTime.tryParse(record.createdAt)?.toLocal();
    final time = date == null
        ? record.createdAt
        : '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(.12),
          child: Icon(inbound ? Icons.add : Icons.remove, color: color),
        ),
        title: Text(
          '${inbound ? '入库' : '出库'} ${record.quantity} ${widget.item.unit}',
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          record.remark?.isNotEmpty == true ? '${record.remark}\n$time' : time,
        ),
        isThreeLine: record.remark?.isNotEmpty == true,
      ),
    );
  }
}
