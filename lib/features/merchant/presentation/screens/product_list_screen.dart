import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/core/providers/product_store.dart';
import 'package:campus_marketplace/features/marketplace/domain/product_entities.dart';
import 'package:campus_marketplace/features/authentication/presentation/providers/auth_provider.dart';
import 'package:campus_marketplace/core/services/api_service.dart';
import 'package:campus_marketplace/features/marketplace/presentation/providers/product_providers.dart';
import 'add_product_screen.dart';

class MerchantProductList extends ConsumerStatefulWidget {
  const MerchantProductList({super.key});

  @override
  ConsumerState<MerchantProductList> createState() => _MerchantProductListState();
}

class _MerchantProductListState extends ConsumerState<MerchantProductList> {
  @override
  void initState() {
    super.initState();
    _loadFromApi();
  }

  Future<void> _loadFromApi() async {
    try {
      final data = await ApiService.getMerchantProducts();
      final products = (data['products'] as List).map((p) => Product(
            id: p['id'],
            name: p['name'],
            description: p['description'] ?? '',
            price: double.parse(p['price'].toString()),
            imageUrl: (p['image_url'] != null && p['image_url'].toString() != 'null') ? p['image_url'].toString() : '',
            category: Category(id: '1', name: p['category'] ?? '', icon: '📦'),
            merchantId: p['merchant_id'],
            merchantName: ref.read(authProvider)?.name ?? '',
            status: p['status'] == 'active' ? ProductStatus.approved : ProductStatus.rejected,
            rating: double.parse((p['rating'] ?? 0).toString()),
            reviewsCount: int.parse((p['reviews_count'] ?? 0).toString()),
          )).toList();
      ref.read(globalProductsProvider.notifier).setFromApi(products);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    final allProducts = ref.watch(globalProductsProvider);
    final myProducts = allProducts.where((p) => p.merchantId == (user?.id ?? '')).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('My Inventory')),
      body: myProducts.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey[200]),
                  const SizedBox(height: 16),
                  const Text('No products listed yet', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => _goToAdd(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Add First Product'),
                    style: ElevatedButton.styleFrom(minimumSize: const Size(220, 50)),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadFromApi,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: myProducts.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) => _ProductTile(product: myProducts[index]),
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _goToAdd(context),
        icon: const Icon(Icons.add),
        label: const Text('New Product'),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
      ),
    );
  }

  void _goToAdd(BuildContext context) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddProductScreen()));
    _loadFromApi(); // Reload after adding
  }
}

class _ProductTile extends ConsumerWidget {
  final Product product;
  const _ProductTile({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                product.imageUrl,
                width: 70,
                height: 70,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 70,
                  height: 70,
                  color: Colors.grey[200],
                  child: const Icon(Icons.image_not_supported),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text('ETB ${product.price} · ${product.category.name}',
                      style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  const SizedBox(height: 6),
                  _StatusBadge(status: product.status),
                ],
              ),
            ),
            Column(
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: Color(0xFF1A237E)),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => AddProductScreen(editProduct: product)),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => _confirmDelete(context, ref),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Remove "${product.name}" from your inventory?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                // Delete from DB via API
                await ApiService.deleteProduct(product.id);
                // Remove from global store (updates both merchant list AND student home)
                ref.read(globalProductsProvider.notifier).deleteProduct(product.id);
                // Invalidate the FutureProvider so student home reloads from API
                ref.invalidate(productsProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Product deleted'), backgroundColor: Colors.red),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final ProductStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;
    switch (status) {
      case ProductStatus.approved:
        color = Colors.green;
        label = 'Live';
        break;
      case ProductStatus.pending:
        color = Colors.orange;
        label = 'Pending';
        break;
      case ProductStatus.rejected:
        color = Colors.red;
        label = 'Rejected';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11)),
    );
  }
}
