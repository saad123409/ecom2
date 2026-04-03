/// Products List Page with DataTable
library;

import 'package:csv/csv.dart';
import 'package:data_table_2/data_table_2.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../core/theme/admin_theme.dart';
import '../models/admin_product.dart';
import '../providers/products_provider.dart';

/// Products list page
class ProductsPage extends ConsumerStatefulWidget {
  const ProductsPage({super.key});

  @override
  ConsumerState<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends ConsumerState<ProductsPage> {
  final _searchController = TextEditingController();
  bool _showFilters = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);
    final filter = ref.watch(productFilterProvider);
    final selectedProducts = ref.watch(selectedProductsProvider);
    final statsAsync = ref.watch(productStatsProvider);

    return Scaffold(
      backgroundColor: AdminTheme.backgroundColor,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          _buildHeader(context, selectedProducts),
          const SizedBox(height: 16),

          // Stats cards
          statsAsync.when(
            data: (stats) => _buildStatsCards(stats),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 16),

          // Search and filters
          _buildSearchAndFilters(filter),

          if (_showFilters) ...[
            const SizedBox(height: 16),
            _buildAdvancedFilters(filter),
          ],

          const SizedBox(height: 16),

          // Products table
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AdminTheme.surfaceColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminTheme.borderColor),
              ),
              child: productsAsync.when(
                data: (products) => _buildProductsTable(products),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stack) => Center(
                  child: Text('Error loading products: $error'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Set<String> selectedProducts) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Products',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Manage your product catalog',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AdminTheme.textSecondary,
                  ),
            ),
          ],
        ),
        Row(
          children: [
            if (selectedProducts.isNotEmpty) ...[
              Text(
                '${selectedProducts.length} selected',
                style: const TextStyle(color: AdminTheme.textSecondary),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => _showBulkDeleteDialog(selectedProducts),
                icon: const Icon(LucideIcons.trash2, size: 16),
                label: const Text('Delete'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AdminTheme.errorColor,
                ),
              ),
              const SizedBox(width: 12),
            ],
            OutlinedButton.icon(
              onPressed: _importProducts,
              icon: const Icon(LucideIcons.upload, size: 16),
              label: const Text('Import CSV'),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: _exportProducts,
              icon: const Icon(LucideIcons.download, size: 16),
              label: const Text('Export CSV'),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: () => context.go('/products/create'),
              icon: const Icon(LucideIcons.plus, size: 16),
              label: const Text('Add Product'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatsCards(ProductStats stats) {
    return Row(
      children: [
        _buildStatCard('Total', stats.total, LucideIcons.package),
        const SizedBox(width: 12),
        _buildStatCard('Active', stats.active, LucideIcons.checkCircle,
            color: AdminTheme.successColor),
        const SizedBox(width: 12),
        _buildStatCard('Low Stock', stats.lowStock, LucideIcons.alertTriangle,
            color: AdminTheme.warningColor),
        const SizedBox(width: 12),
        _buildStatCard('Out of Stock', stats.outOfStock, LucideIcons.xCircle,
            color: AdminTheme.errorColor),
        const SizedBox(width: 12),
        _buildStatCard('Featured', stats.featured, LucideIcons.star,
            color: AdminTheme.primaryColor),
      ],
    );
  }

  Widget _buildStatCard(String label, int value, IconData icon,
      {Color? color}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AdminTheme.surfaceColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AdminTheme.borderColor),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color ?? AdminTheme.textSecondary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value.toString(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AdminTheme.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters(ProductFilter filter) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search products...',
              prefixIcon: const Icon(LucideIcons.search, size: 18),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(LucideIcons.x, size: 16),
                      onPressed: () {
                        _searchController.clear();
                        ref.read(productFilterProvider.notifier).state =
                            filter.copyWith(searchQuery: null);
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AdminTheme.borderColor),
              ),
              filled: true,
              fillColor: AdminTheme.surfaceColor,
            ),
            onChanged: (value) {
              ref.read(productFilterProvider.notifier).state = filter.copyWith(
                searchQuery: value.isEmpty ? null : value,
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        OutlinedButton.icon(
          onPressed: () => setState(() => _showFilters = !_showFilters),
          icon: Icon(
            _showFilters ? LucideIcons.chevronUp : LucideIcons.filter,
            size: 16,
          ),
          label: Text(_showFilters ? 'Hide Filters' : 'Filters'),
        ),
        const SizedBox(width: 12),
        _buildSortDropdown(filter),
      ],
    );
  }

  Widget _buildSortDropdown(ProductFilter filter) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: AdminTheme.borderColor),
        borderRadius: BorderRadius.circular(8),
        color: AdminTheme.surfaceColor,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<ProductSortOption>(
          value: filter.sortBy,
          items: const [
            DropdownMenuItem(
              value: ProductSortOption.updatedAt,
              child: Text('Last Updated'),
            ),
            DropdownMenuItem(
              value: ProductSortOption.createdAt,
              child: Text('Date Created'),
            ),
            DropdownMenuItem(
              value: ProductSortOption.name,
              child: Text('Name'),
            ),
            DropdownMenuItem(
              value: ProductSortOption.basePrice,
              child: Text('Price'),
            ),
            DropdownMenuItem(
              value: ProductSortOption.stock,
              child: Text('Stock'),
            ),
          ],
          onChanged: (value) {
            if (value != null) {
              ref.read(productFilterProvider.notifier).state = filter.copyWith(
                sortBy: value,
              );
            }
          },
        ),
      ),
    );
  }

  Widget _buildAdvancedFilters(ProductFilter filter) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminTheme.surfaceColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AdminTheme.borderColor),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          // Category filter
          SizedBox(
            width: 200,
            child: categoriesAsync.when(
              data: (categories) => DropdownButtonFormField<String>(
                initialValue: filter.categoryId,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All')),
                  ...categories.map((c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(c.name),
                      )),
                ],
                onChanged: (value) {
                  ref.read(productFilterProvider.notifier).state = filter.copyWith(
                    categoryId: value,
                  );
                },
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ),

          // Status filter
          SizedBox(
            width: 150,
            child: DropdownButtonFormField<bool?>(
              initialValue: filter.isActive,
              decoration: const InputDecoration(
                labelText: 'Status',
                border: OutlineInputBorder(),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              items: const [
                DropdownMenuItem(value: null, child: Text('All')),
                DropdownMenuItem(value: true, child: Text('Active')),
                DropdownMenuItem(value: false, child: Text('Inactive')),
              ],
              onChanged: (value) {
                ref.read(productFilterProvider.notifier).state = filter.copyWith(
                  isActive: value,
                );
              },
            ),
          ),

          // Stock status
          FilterChip(
            label: const Text('Low Stock'),
            selected: filter.isLowStock == true,
            onSelected: (selected) {
              ref.read(productFilterProvider.notifier).state = filter.copyWith(
                isLowStock: selected ? true : null,
              );
            },
          ),
          FilterChip(
            label: const Text('Out of Stock'),
            selected: filter.isOutOfStock == true,
            onSelected: (selected) {
              ref.read(productFilterProvider.notifier).state = filter.copyWith(
                isOutOfStock: selected ? true : null,
              );
            },
          ),
          FilterChip(
            label: const Text('Featured'),
            selected: filter.isFeatured == true,
            onSelected: (selected) {
              ref.read(productFilterProvider.notifier).state = filter.copyWith(
                isFeatured: selected ? true : null,
              );
            },
          ),

          // Clear filters
          TextButton.icon(
            onPressed: () {
              _searchController.clear();
              ref.read(productFilterProvider.notifier).state =
                  const ProductFilter();
            },
            icon: const Icon(LucideIcons.x, size: 16),
            label: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  Widget _buildProductsTable(List<AdminProduct> products) {
    final selectedProducts = ref.watch(selectedProductsProvider);

    if (products.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              LucideIcons.packageOpen,
              size: 64,
              color: AdminTheme.textMuted,
            ),
            const SizedBox(height: 16),
            Text(
              'No products found',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AdminTheme.textSecondary,
                  ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => context.go('/products/create'),
              icon: const Icon(LucideIcons.plus, size: 16),
              label: const Text('Add Your First Product'),
            ),
          ],
        ),
      );
    }

    return DataTable2(
      columnSpacing: 16,
      horizontalMargin: 16,
      minWidth: 900,
      headingRowColor: WidgetStateProperty.all(
        AdminTheme.backgroundColor,
      ),
      dataRowHeight: 72,
      columns: [
        DataColumn2(
          label: Checkbox(
            value: selectedProducts.length == products.length &&
                products.isNotEmpty,
            tristate: true,
            onChanged: (value) {
              if (value == true) {
                ref.read(selectedProductsProvider.notifier).state =
                    products.map((p) => p.id).toSet();
              } else {
                ref.read(selectedProductsProvider.notifier).state = {};
              }
            },
          ),
          size: ColumnSize.S,
          fixedWidth: 50,
        ),
        const DataColumn2(
          label: Text('Product'),
          size: ColumnSize.L,
        ),
        const DataColumn2(
          label: Text('SKU'),
          size: ColumnSize.S,
        ),
        const DataColumn2(
          label: Text('Price'),
          size: ColumnSize.S,
        ),
        const DataColumn2(
          label: Text('Stock'),
          size: ColumnSize.S,
        ),
        const DataColumn2(
          label: Text('Status'),
          size: ColumnSize.S,
        ),
        const DataColumn2(
          label: Text('Actions'),
          size: ColumnSize.S,
          fixedWidth: 120,
        ),
      ],
      rows: products.map((product) => _buildProductRow(product)).toList(),
    );
  }

  DataRow2 _buildProductRow(AdminProduct product) {
    final selectedProducts = ref.watch(selectedProductsProvider);
    final isSelected = selectedProducts.contains(product.id);

    return DataRow2(
      selected: isSelected,
      onSelectChanged: (_) => _toggleSelection(product.id),
      cells: [
        DataCell(
          Checkbox(
            value: isSelected,
            onChanged: (_) => _toggleSelection(product.id),
          ),
        ),
        DataCell(
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: product.images.isNotEmpty
                    ? Image.network(
                        product.images.first,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _buildPlaceholder(),
                      )
                    : _buildPlaceholder(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (product.categoryName != null)
                      Text(
                        product.categoryName!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AdminTheme.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          onTap: () => context.go('/products/${product.id}/edit'),
        ),
        DataCell(Text(product.sku ?? '-')),
        DataCell(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '₹${product.effectivePrice.toStringAsFixed(0)}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              if (product.isOnSale)
                Text(
                  '₹${product.basePrice.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AdminTheme.textSecondary,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
            ],
          ),
        ),
        DataCell(_buildStockBadge(product)),
        DataCell(
          Row(
            children: [
              _buildStatusBadge(product.isActive),
              if (product.isFeatured) ...[
                const SizedBox(width: 8),
                const Icon(
                  LucideIcons.star,
                  size: 14,
                  color: AdminTheme.warningColor,
                ),
              ],
            ],
          ),
        ),
        DataCell(
          Row(
            children: [
              IconButton(
                icon: const Icon(LucideIcons.edit, size: 16),
                tooltip: 'Edit',
                onPressed: () => context.go('/products/${product.id}/edit'),
              ),
              IconButton(
                icon: const Icon(LucideIcons.trash2, size: 16),
                tooltip: 'Delete',
                color: AdminTheme.errorColor,
                onPressed: () => _showDeleteDialog(product),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: AdminTheme.backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(
        LucideIcons.image,
        size: 20,
        color: AdminTheme.textMuted,
      ),
    );
  }

  Widget _buildStockBadge(AdminProduct product) {
    Color bgColor;
    Color textColor;
    String text;

    if (product.isOutOfStock) {
      bgColor = AdminTheme.errorColor.withAlpha(20);
      textColor = AdminTheme.errorColor;
      text = 'Out of Stock';
    } else if (product.isLowStock) {
      bgColor = AdminTheme.warningColor.withAlpha(20);
      textColor = AdminTheme.warningColor;
      text = '${product.stock} left';
    } else {
      bgColor = AdminTheme.successColor.withAlpha(20);
      textColor = AdminTheme.successColor;
      text = '${product.stock} in stock';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(bool isActive) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isActive
            ? AdminTheme.successColor.withAlpha(20)
            : AdminTheme.textMuted.withAlpha(20),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        isActive ? 'Active' : 'Inactive',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: isActive ? AdminTheme.successColor : AdminTheme.textMuted,
        ),
      ),
    );
  }

  void _toggleSelection(String productId) {
    final selected = ref.read(selectedProductsProvider);
    if (selected.contains(productId)) {
      ref.read(selectedProductsProvider.notifier).state =
          {...selected}..remove(productId);
    } else {
      ref.read(selectedProductsProvider.notifier).state = {
        ...selected,
        productId
      };
    }
  }

  void _showDeleteDialog(AdminProduct product) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text(
            'Are you sure you want to delete "${product.name}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await ref
                  .read(productsServiceProvider)
                  .deleteProduct(product.id);
              scaffoldMessenger.showSnackBar(
                const SnackBar(content: Text('Product deleted')),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: AdminTheme.errorColor,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showBulkDeleteDialog(Set<String> productIds) {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Products'),
        content: Text(
            'Are you sure you want to delete ${productIds.length} products? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await ref
                  .read(productsServiceProvider)
                  .bulkDelete(productIds.toList());
              ref.read(selectedProductsProvider.notifier).state = {};
              scaffoldMessenger.showSnackBar(
                const SnackBar(content: Text('Products deleted')),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: AdminTheme.errorColor,
            ),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );
  }

  void _exportProducts() async {
    try {
      final productsAsync = ref.read(productsProvider);
      final products = productsAsync.valueOrNull ?? [];
      if (products.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No products to export')),
        );
        return;
      }

      final rows = <List<dynamic>>[
        ['Name', 'Description', 'Category', 'Base Price', 'Sale Price', 'Stock', 'SKU', 'Delivery Charge', 'Active', 'Featured', 'COD', 'Return Eligible', 'Return Days'],
        ...products.map((p) => [
          p.name,
          p.description,
          p.categoryName ?? p.categoryId,
          p.basePrice,
          p.salePrice ?? '',
          p.stock,
          p.sku ?? '',
          p.deliveryCharge,
          p.isActive ? 'Yes' : 'No',
          p.isFeatured ? 'Yes' : 'No',
          p.codAvailable ? 'Yes' : 'No',
          p.returnEligible ? 'Yes' : 'No',
          p.returnDays,
        ]),
      ];

      final csv = const ListToCsvConverter().convert(rows);
      await Clipboard.setData(ClipboardData(text: csv));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Products CSV copied to clipboard! Paste in a text file and save as .csv')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  void _importProducts() async {
    try {
      // Show format info dialog first
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Row(
            children: [
              Icon(LucideIcons.fileSpreadsheet, color: Colors.green),
              SizedBox(width: 10),
              Text('Import Products from CSV'),
            ],
          ),
          content: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your CSV file must have these columns (first row as header):'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Required columns:', style: TextStyle(fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text('• name - Product name'),
                      Text('• price - Base price (number)'),
                      Text('• stock - Stock quantity (number)'),
                      SizedBox(height: 8),
                      Text('Optional columns:', style: TextStyle(fontWeight: FontWeight.bold)),
                      SizedBox(height: 4),
                      Text('• description - Product description'),
                      Text('• category - Category name'),
                      Text('• sale_price - Sale price (number)'),
                      Text('• sku - SKU code'),
                      Text('• delivery_charge - Delivery charge (default: 50)'),
                      Text('• active - Yes/No (default: Yes)'),
                      Text('• featured - Yes/No (default: No)'),
                      Text('• cod - Yes/No (default: Yes)'),
                      Text('• return_eligible - Yes/No (default: Yes)'),
                      Text('• return_days - 1-7 (default: 7)'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Note: Images cannot be imported via CSV. You can add images by editing each product after import.',
                  style: TextStyle(color: Colors.orange, fontSize: 13),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(LucideIcons.upload, size: 16),
              label: const Text('Choose CSV File'),
            ),
          ],
        ),
      );

      if (proceed != true) return;

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
        withData: true,
      );

      if (result == null || result.files.single.bytes == null) return;

      final csvString = String.fromCharCodes(result.files.single.bytes!);
      final rows = const CsvToListConverter().convert(csvString);

      if (rows.length < 2) {
        _showError('CSV file must have a header row and at least one data row');
        return;
      }

      // Parse headers
      final headers = rows.first.map((e) => e.toString().toLowerCase().trim()).toList();
      final nameIdx = headers.indexOf('name');
      final priceIdx = headers.indexOf('price');
      final stockIdx = headers.indexOf('stock');

      if (nameIdx == -1 || priceIdx == -1 || stockIdx == -1) {
        _showError('CSV must have "name", "price", and "stock" columns');
        return;
      }

      // Optional column indices
      final descIdx = headers.indexOf('description');
      final categoryIdx = headers.indexOf('category');
      final salePriceIdx = headers.indexOf('sale_price');
      final skuIdx = headers.indexOf('sku');
      final deliveryIdx = headers.indexOf('delivery_charge');
      final activeIdx = headers.indexOf('active');
      final featuredIdx = headers.indexOf('featured');
      final codIdx = headers.indexOf('cod');
      final returnIdx = headers.indexOf('return_eligible');
      final returnDaysIdx = headers.indexOf('return_days');

      // Get categories for name→id mapping
      final categoriesAsync = ref.read(categoriesProvider);
      final categories = categoriesAsync.valueOrNull ?? [];
      final categoryMap = {for (var c in categories) c.name.toLowerCase(): c.id};

      // Show progress
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Text('Importing products...'),
            ],
          ),
        ),
      );

      int success = 0;
      int failed = 0;
      final errors = <String>[];
      final service = ref.read(productsServiceProvider);

      for (int i = 1; i < rows.length; i++) {
        try {
          final row = rows[i];
          final name = row[nameIdx].toString().trim();
          if (name.isEmpty) {
            errors.add('Row ${i + 1}: Empty name, skipped');
            failed++;
            continue;
          }

          final basePrice = double.tryParse(row[priceIdx].toString()) ?? 0;
          final stock = int.tryParse(row[stockIdx].toString()) ?? 0;
          final description = descIdx != -1 ? row[descIdx].toString().trim() : '';
          final categoryName = categoryIdx != -1 ? row[categoryIdx].toString().trim().toLowerCase() : '';
          final categoryId = categoryMap[categoryName] ?? '';
          final salePrice = salePriceIdx != -1 ? double.tryParse(row[salePriceIdx].toString()) : null;
          final sku = skuIdx != -1 ? row[skuIdx].toString().trim() : null;
          final deliveryCharge = deliveryIdx != -1 ? (double.tryParse(row[deliveryIdx].toString()) ?? 50.0) : 50.0;
          final isActive = activeIdx != -1 ? row[activeIdx].toString().toLowerCase() != 'no' : true;
          final isFeatured = featuredIdx != -1 ? row[featuredIdx].toString().toLowerCase() == 'yes' : false;
          final codAvailable = codIdx != -1 ? row[codIdx].toString().toLowerCase() != 'no' : true;
          final returnEligible = returnIdx != -1 ? row[returnIdx].toString().toLowerCase() != 'no' : true;
          final returnDays = returnDaysIdx != -1 ? (int.tryParse(row[returnDaysIdx].toString()) ?? 7) : 7;

          final product = AdminProduct(
            id: '',
            name: name,
            description: description,
            categoryId: categoryId,
            basePrice: basePrice,
            salePrice: salePrice,
            deliveryCharge: deliveryCharge,
            stock: stock,
            isActive: isActive,
            isFeatured: isFeatured,
            codAvailable: codAvailable,
            returnEligible: returnEligible,
            returnDays: returnDays,
            sku: sku?.isEmpty == true ? null : sku,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );

          await service.createProduct(product);
          success++;
        } catch (e) {
          errors.add('Row ${i + 1}: $e');
          failed++;
        }
      }

      // Close progress dialog
      if (mounted) Navigator.pop(context);

      // Show results
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Row(
              children: [
                Icon(
                  success > 0 ? LucideIcons.checkCircle : LucideIcons.alertCircle,
                  color: success > 0 ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 10),
                const Text('Import Complete'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('✅ Successfully imported: $success products'),
                if (failed > 0) Text('❌ Failed: $failed'),
                if (errors.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('Errors:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  ...errors.take(10).map((e) => Text(e, style: const TextStyle(fontSize: 12))),
                  if (errors.length > 10)
                    Text('...and ${errors.length - 10} more errors'),
                ],
              ],
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) Navigator.pop(context); // Close progress if open
      _showError('Import failed: $e');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }
}
