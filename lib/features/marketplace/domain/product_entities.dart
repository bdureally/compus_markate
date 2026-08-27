enum ProductStatus { pending, approved, rejected }

class Category {
  final String id;
  final String name;
  final String icon;

  Category({required this.id, required this.name, required this.icon});
}

class Review {
  final String id;
  final String productId;
  final String studentId;
  final String studentName;
  final double rating;
  final String comment;
  final DateTime createdAt;

  Review({
    required this.id,
    required this.productId,
    required this.studentId,
    required this.studentName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });
}

class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final Category category;
  final String merchantId;
  final String merchantName;
  final ProductStatus status;
  final double rating;
  final int reviewsCount;
  final List<Review> reviews;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.merchantId,
    required this.merchantName,
    this.status = ProductStatus.pending,
    this.rating = 0.0,
    this.reviewsCount = 0,
    this.reviews = const [],
  });

  Product copyWith({
    String? name,
    String? description,
    double? price,
    String? imageUrl,
    ProductStatus? status,
    double? rating,
    int? reviewsCount,
    List<Review>? reviews,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      category: category,
      merchantId: merchantId,
      merchantName: merchantName,
      status: status ?? this.status,
      rating: rating ?? this.rating,
      reviewsCount: reviewsCount ?? this.reviewsCount,
      reviews: reviews ?? this.reviews,
    );
  }
}
