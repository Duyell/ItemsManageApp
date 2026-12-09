import 'package:flutter/material.dart';

import '../constants/categories.dart';
import '../models/item.dart';
import '../services/api_service.dart';
import 'item_form_page.dart';
import 'stock_operation_page.dart';
import 'stock_records_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.api, required this.onLogout});

  final ApiService api;
  final VoidCallback onLogout;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _categoryController = TextEditingController();
  final _categoryFocusNode = FocusNode();
  List<Item> _items = const [];
  List<String> _categories = presetCategories;
  bool _loading = true;
  bool _lowStockOnly = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadItems();
    _loadCategories();
  }

  @override
  void dispose() {
    _categoryController.dispose();
    _categoryFocusNode.dispose();
    super.dispose();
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

  Future<void> _loadItems() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await widget.api.fetchItems(
        category: _categoryController.text.trim(),
        lowStock: _lowStockOnly,
      );
      if (mounted) setState(() => _items = items);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm([Item? item]) async {
    final saved = await Navigator.push<Item>(
      context,
      MaterialPageRoute(
        builder: (_) => ItemFormPage(api: widget.api, item: item),
      ),
    );
    if (saved != null && mounted) _loadItems();
  }

  Future<void> _openStock(Item item) async {
    final saved = await Navigator.push<Item>(
      context,
      MaterialPageRoute(
        builder: (_) => StockOperationPage(api: widget.api, item: item),
      ),
    );
    if (saved != null && mounted) _loadItems();
  }

  Future<void> _openRecords(Item item) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => StockRecordsPage(api: widget.api, item: item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('物品库存'),
        actions: [
          IconButton(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
            tooltip: '退出登录',
          ),
          IconButton(
            onPressed: _loadItems,
            icon: const Icon(Icons.refresh),
            tooltip: '刷新',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: RawAutocomplete<String>(
                    textEditingController: _categoryController,
                    focusNode: _categoryFocusNode,
                    optionsBuilder: (value) {
                      final keyword = value.text.trim().toLowerCase();
                      if (keyword.isEmpty)
                        return const Iterable<String>.empty();
                      return _categories.where(
                        (category) => category.toLowerCase().contains(keyword),
                      );
                    },
                    onSelected: (_) => _loadItems(),
                    optionsViewBuilder: (context, onSelected, options) =>
                        _categoryOptions(context, onSelected, options),
                    fieldViewBuilder:
                        (context, controller, focusNode, onSubmitted) =>
                            TextField(
                              controller: controller,
                              focusNode: focusNode,
                              textInputAction: TextInputAction.search,
                              onTapOutside: (_) =>
                                  FocusManager.instance.primaryFocus?.unfocus(),
                              onSubmitted: (_) {
                                onSubmitted();
                                _loadItems();
                              },
                              decoration: InputDecoration(
                                labelText: '按分类筛选',
                                prefixIcon: const Icon(
                                  Icons.filter_alt_outlined,
                                ),
                                suffixIcon: IconButton(
                                  onPressed: _loadItems,
                                  icon: const Icon(Icons.search),
                                ),
                              ),
                            ),
                  ),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('低库存'),
                  selected: _lowStockOnly,
                  onSelected: (value) {
                    setState(() => _lowStockOnly = value);
                    _loadItems();
                  },
                ),
              ],
            ),
          ),
          Expanded(child: _content()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('新增物品'),
      ),
    );
  }

  Widget _content() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _loadItems, child: const Text('重新加载')),
            ],
          ),
        ),
      );
    }
    if (_items.isEmpty) return const Center(child: Text('暂无物品，请先新增物品'));
    return RefreshIndicator(
      onRefresh: _loadItems,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, index) => _itemCard(_items[index]),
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

  Widget _itemCard(Item item) {
    final stockColor = item.isLowStock ? Colors.deepOrange : Colors.green;
    return Card(
      child: ListTile(
        onTap: () => _openForm(item),
        leading: CircleAvatar(
          backgroundColor: stockColor.withOpacity(.12),
          child: Icon(Icons.inventory_2_outlined, color: stockColor),
        ),
        title: Text(
          item.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${item.category} · 低库存提醒 ${item.lowStockThreshold} ${item.unit}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  item.currentStock,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: stockColor,
                  ),
                ),
                Text(item.unit),
              ],
            ),
            IconButton(
              onPressed: () => _openRecords(item),
              icon: const Icon(Icons.history),
              tooltip: '库存记录',
            ),
            IconButton(
              onPressed: () => _openStock(item),
              icon: const Icon(Icons.swap_vert),
              tooltip: '库存操作',
            ),
          ],
        ),
      ),
    );
  }
}
