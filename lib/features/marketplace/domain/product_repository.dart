import 'package:campus_marketplace/features/marketplace/domain/product_entities.dart';

abstract class ProductRepository {
  Future<List<Product>> getProducts();
  Future<List<Category>> getCategories();
  Future<List<Product>> getProductsByCategory(String categoryId);
  Future<List<Product>> searchProducts(String query);
  Future<Product?> getProductById(String id);
  Future<void> rateProduct(String productId, double rating);
}
