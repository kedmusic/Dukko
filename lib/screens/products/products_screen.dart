import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_strings.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/product_model.dart';
import '../../providers/category_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/product_provider.dart';
import 'product_details_screen.dart';
import 'product_form_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _loaded = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openProductForm({ProductModel? product}) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProductFormScreen(product: product),
      ),
    );
    if (mounted) context.read<ProductProvider>().loadProducts();
  }

  Future<void> _openProductDetails(ProductModel product) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailsScreen(product: product),
      ),
    );
    if (mounted) context.read<ProductProvider>().loadProducts();
  }

  @override
  Widget build(BuildContext context) {
    final bool isSelected =
        context.watch<NavigationProvider>().selectedIndex == 1;
    if (isSelected && !_loaded) {
      _loaded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<CategoryProvider>().loadCategories();
        context.read<ProductProvider>().loadProducts();
      });
    }
    return Scaffold(
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: context.read<ProductProvider>().setSearchQuery,
                decoration: const InputDecoration(
                  labelText: AppStrings.search,
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Consumer2<ProductProvider, CategoryProvider>(
                builder: (context, products, categories, child) {
                  return DropdownButtonFormField<int?>(
                    key: ValueKey<int?>(products.categoryFilterId),
                    initialValue: products.categoryFilterId,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text(AppStrings.allCategories),
                      ),
                      ...categories.activeCategories.map(
                        (category) => DropdownMenuItem<int?>(
                          value: category.id,
                          child: Text(category.name),
                        ),
                      ),
                    ],
                    onChanged: products.setCategoryFilter,
                  );
                },
              ),
            ),
            Expanded(
              child: Consumer<ProductProvider>(
                builder: (context, provider, child) {
                  if (provider.isLoading && provider.products.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (provider.error != null && provider.products.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          provider.error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    );
                  }
                  if (provider.products.isEmpty) {
                    final bool filtered = provider.searchQuery.isNotEmpty ||
                        provider.categoryFilterId != null;
                    return _EmptyProducts(
                      title: filtered
                          ? AppStrings.noProductsMatch
                          : AppStrings.noProducts,
                      description: filtered
                          ? 'Try another search or category.'
                          : 'Add your first product to start tracking stock.',
                      onAdd: filtered ? null : () => _openProductForm(),
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: provider.loadProducts,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                      itemCount: provider.products.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final ProductModel product = provider.products[index];
                        return Card(
                          child: ListTile(
                            title: Text(
                              product.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Text(
                                '${product.category?.name ?? 'Uncategorized'}'
                                ' · ${product.currentStock} ${product.unit}'
                                ' · ${CurrencyFormatter.formatPaise(product.sellingPrice)}',
                              ),
                            ),
                            leading: CircleAvatar(
                              backgroundColor: product.isLowStock
                                  ? Theme.of(context).colorScheme.errorContainer
                                  : Theme.of(context)
                                      .colorScheme
                                      .primaryContainer,
                              child: Icon(
                                Icons.inventory_2_outlined,
                                color: product.isLowStock
                                    ? Theme.of(context).colorScheme.error
                                    : Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            trailing: product.isActive
                                ? null
                                : const Chip(label: Text('Inactive')),
                            onTap: () => _openProductDetails(product),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'products-add-fab',
        onPressed: () => _openProductForm(),
        icon: const Icon(Icons.add),
        label: const Text(AppStrings.addProduct),
      ),
    );
  }
}

class _EmptyProducts extends StatelessWidget {
  const _EmptyProducts({
    required this.title,
    required this.description,
    this.onAdd,
  });

  final String title;
  final String description;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 56,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(description, textAlign: TextAlign.center),
            if (onAdd != null) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add),
                label: const Text(AppStrings.addProduct),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
