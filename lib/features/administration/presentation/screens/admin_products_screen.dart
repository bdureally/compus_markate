import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/core/providers/product_store.dart';
import 'package:campus_marketplace/features/marketplace/domain/product_entities.dart';
import 'package:campus_marketplace/features/merchant/presentation/screens/add_product_screen.dart';
import 'package:campus_marketplace/core/services/api_service.dart';

class AdminProductsScreen extends ConsumerStatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  ConsumerState<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends ConsumerState<AdminProductsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_loadProducts);
  }

  Future<void> _loadProducts() async {
    try {
      final data = await ApiService.getAllProductsAdmin();
      final products = (data['products'] as List).map((p) => Product(
            id: p['id'],
            name: p['name'],
            description: p['description'] ?? '',
            price: double.parse(p['price'].toString()),
            imageUrl: (p['image_url'] != null && p['image_url'].toString() != 'null')
                ? p['image_url'].toString() : '',
            category: Category(id: '1', name: p['category'] ?? '', icon: '📦'),
            merchantId: p['merchant_id'],
            merchantName: p['merchant_name'] ?? '',
            status: p['status'] == 'active' ? ProductStatus.approved : ProductStatus.rejected,
            rating: double.parse((p['rating'] ?? 0).toString()),
            reviewsCount: int.parse((p['reviews_count'] ?? 0).toString()),
          )).toList();
      ref.read(globalProductsProvider.notifier).setFromApi(products);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(globalProductsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Products'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadProducts),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text('${products.length} total',
                  style: const TextStyle(color: Color(0xFF1A237E), fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadProducts,
        child: products.isEmpty
            ? const Center(child: Text('No products yet', style: TextStyle(color: Colors.grey)))
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: products.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) => _AdminProductCard(
                  product: products[index],
                  onDeleted: _loadProducts,
                ),
              ),
      ),
    );
  }
}

class _AdminProductCard extends ConsumerWidget {
  final Product product;
  final VoidCallback onDeleted;
  const _AdminProductCard({required this.product, required this.onDeleted});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: product.imageUrl.isNotEmpty
                  ? Image.network(product.imageUrl, width: 70, height: 70, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _imgPlaceholder())
                  : _imgPlaceholder(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('ETB ${product.price} · ${product.category.name}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12)),
                  Text('by ${product.merchantName}',
                      style: const TextStyle(color: Color(0xFF1A237E), fontSize: 12)),
                  const SizedBox(height: 6),
                  // Status toggle — calls real API
                  Row(
                    children: [
                      _StatusBtn('Live', Colors.green, product.status == ProductStatus.approved,
                          () => _setStatus(context, ref, 'active')),
                      const SizedBox(width: 4),
                      _StatusBtn('Suspend', Colors.red, product.status == ProductStatus.rejected,
                          () => _setStatus(context, ref, 'suspended')),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: Color(0xFF1A237E), size: 20),
                  onPressed: () async {
                    await Navigator.push(context,
                        MaterialPageRoute(builder: (_) => AddProductScreen(editProduct: product)));
                    onDeleted(); // reload
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                  onPressed: () => _confirmDelete(context, ref),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
      width: 70, height: 70, color: Colors.grey[200],
      child: const Icon(Icons.image_outlined, color: Colors.grey));

  Future<void> _setStatus(BuildContext context, WidgetRef ref, String status) async {
    try {
      await ApiService.updateProductStatus(product.id, status);
      ref.read(globalProductsProvider.notifier).updateStatus(
          product.id,
          status == 'active' ? ProductStatus.approved : ProductStatus.rejected);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Product set to $status'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Permanently remove "${product.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ApiService.deleteProduct(product.id);
                ref.read(globalProductsProvider.notifier).deleteProduct(product.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Product deleted'), backgroundColor: Colors.red),
                  );
                }
                onDeleted();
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

class _StatusBtn extends StatelessWidget {
  final String label;
  final Color color;
  final bool isActive;
  final VoidCallback onTap;
  const _StatusBtn(this.label, this.color, this.isActive, this.onTap);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: isActive ? color : color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Text(label,
            style: TextStyle(
                color: isActive ? Colors.white : color,
                fontWeight: FontWeight.bold, fontSize: 10)),
      ),
    );
  }
}
