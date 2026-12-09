import 'package:flutter/material.dart';

import '../models/item.dart';
import '../services/api_service.dart';

class StockOperationPage extends StatefulWidget {
  const StockOperationPage({super.key, required this.api, required this.item});

  final ApiService api;
  final Item item;

  @override
  State<StockOperationPage> createState() => _StockOperationPageState();
}

class _StockOperationPageState extends State<StockOperationPage> {
  final _quantity = TextEditingController();
  final _remark = TextEditingController();
  bool _inbound = true;
  bool _saving = false;

  @override
  void dispose() {
    _quantity.dispose();
    _remark.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final value = double.tryParse(_quantity.text.trim());
    if (value == null || value <= 0) {
      _showError('数量必须大于 0。');
      return;
    }
    setState(() => _saving = true);
    try {
      final item = await widget.api.changeStock(
        widget.item,
        inbound: _inbound,
        quantity: _quantity.text.trim(),
        remark: _remark.text.trim(),
      );
      if (mounted) Navigator.pop(context, item);
    } on ApiException catch (error) {
      _showError(error.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final color = _inbound ? Colors.green : Colors.deepOrange;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _inbound ? '入库 - ${widget.item.name}' : '出库 - ${widget.item.name}',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: Icon(Icons.inventory_2_outlined, color: color),
              title: Text(widget.item.name),
              subtitle: Text(
                '当前库存 ${widget.item.currentStock} ${widget.item.unit}',
              ),
            ),
          ),
          const SizedBox(height: 18),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: true,
                label: Text('入库'),
                icon: Icon(Icons.add_circle_outline),
              ),
              ButtonSegment(
                value: false,
                label: Text('出库'),
                icon: Icon(Icons.remove_circle_outline),
              ),
            ],
            selected: {_inbound},
            onSelectionChanged: (selected) =>
                setState(() => _inbound = selected.first),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _quantity,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: '数量 *',
              suffixText: widget.item.unit,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _remark,
            maxLines: 3,
            maxLength: 500,
            decoration: const InputDecoration(labelText: '备注（可选）'),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: color),
            onPressed: _saving ? null : _submit,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(_inbound ? Icons.add : Icons.remove),
            label: Text(_saving ? '提交中…' : (_inbound ? '确认入库' : '确认出库')),
          ),
        ],
      ),
    );
  }
}
