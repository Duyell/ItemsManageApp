import 'package:flutter/material.dart';

import '../constants/categories.dart';
import '../models/item.dart';
import '../services/api_service.dart';

class ItemFormPage extends StatefulWidget {
  const ItemFormPage({super.key, required this.api, this.item});

  final ApiService api;
  final Item? item;

  @override
  State<ItemFormPage> createState() => _ItemFormPageState();
}

class _ItemFormPageState extends State<ItemFormPage> {
  late final TextEditingController _name;
  late final TextEditingController _category;
  late final TextEditingController _unit;
  late final TextEditingController _threshold;
  late final FocusNode _categoryFocusNode;
  List<String> _categories = presetCategories;
  bool _saving = false;

  bool get _editing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _name = TextEditingController(text: item?.name);
    _category = TextEditingController(text: item?.category);
    _unit = TextEditingController(text: item?.unit);
    _threshold = TextEditingController(text: item?.lowStockThreshold ?? '0');
    _categoryFocusNode = FocusNode();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await widget.api.fetchCategories();
      if (mounted) {
        setState(
          () => _categories = {...presetCategories, ...categories}.toList(),
        );
      }
    } on ApiException {
      // 后端暂不可用时仍保留内置预设分类。
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _category.dispose();
    _unit.dispose();
    _threshold.dispose();
    _categoryFocusNode.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty ||
        _category.text.trim().isEmpty ||
        _unit.text.trim().isEmpty) {
      _showError('请填写物品名称、分类和单位。');
      return;
    }
    if (double.tryParse(_threshold.text.trim()) == null ||
        double.parse(_threshold.text.trim()) < 0) {
      _showError('低库存提醒值必须是非负数字。');
      return;
    }
    setState(() => _saving = true);
    try {
      final item = _editing
          ? await widget.api.updateItem(
              widget.item!,
              name: _name.text.trim(),
              category: _category.text.trim(),
              unit: _unit.text.trim(),
              threshold: _threshold.text.trim(),
            )
          : await widget.api.createItem(
              name: _name.text.trim(),
              category: _category.text.trim(),
              unit: _unit.text.trim(),
              threshold: _threshold.text.trim(),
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
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? '编辑物品' : '新增物品')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: '物品名称 *'),
          ),
          const SizedBox(height: 14),
          RawAutocomplete<String>(
            textEditingController: _category,
            focusNode: _categoryFocusNode,
            optionsBuilder: (value) {
              final keyword = value.text.trim().toLowerCase();
              if (keyword.isEmpty) return const Iterable<String>.empty();
              return _categories.where(
                (category) => category.toLowerCase().contains(keyword),
              );
            },
            optionsViewBuilder: (context, onSelected, options) =>
                _categoryOptions(context, onSelected, options),
            fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
                TextField(
                  controller: controller,
                  focusNode: focusNode,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  decoration: const InputDecoration(labelText: '分类 *'),
                ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _unit,
            decoration: const InputDecoration(labelText: '计量单位 *'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _threshold,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: '低库存提醒值',
              helperText: '新增物品的当前库存固定为 0',
            ),
          ),
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(_saving ? '保存中…' : '保存'),
          ),
        ],
      ),
    );
  }

  Widget _categoryOptions(
    BuildContext context,
    AutocompleteOnSelected<String> onSelected,
    Iterable<String> options,
  ) {
    return Align(
      alignment: Alignment.topLeft,
      child: Material(
        elevation: 4,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 220, maxWidth: 320),
          child: ListView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            itemCount: options.length,
            itemBuilder: (_, index) {
              final option = options.elementAt(index);
              return ListTile(
                title: Text(option),
                onTap: () => onSelected(option),
              );
            },
          ),
        ),
      ),
    );
  }
}
