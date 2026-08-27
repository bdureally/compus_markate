import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/features/marketplace/domain/product_entities.dart';
import 'package:campus_marketplace/core/services/api_service.dart';

final reviewsProvider =
    StateNotifierProvider<ReviewsNotifier, List<Review>>((ref) {
  return ReviewsNotifier();
});

final productReviewsProvider =
    Provider.family<List<Review>, String>((ref, productId) {
  return ref.watch(reviewsProvider).where((r) => r.productId == productId).toList();
});

class ReviewsNotifier extends StateNotifier<List<Review>> {
  ReviewsNotifier() : super([]);

  Future<void> loadForProduct(String productId) async {
    try {
      final data = await ApiService.getProductReviews(productId);
      final reviews = (data['reviews'] as List).map((r) => Review(
            id: r['id'],
            productId: productId,
            studentId: r['student_id'],
            studentName: r['student_name'] ?? 'Student',
            rating: double.parse((r['rating'] ?? 0).toString()),
            comment: r['comment'] ?? '',
            createdAt: DateTime.tryParse(r['created_at'] ?? '') ?? DateTime.now(),
          )).toList();
      // Merge: remove old reviews for this product, add fresh ones
      state = [
        ...state.where((r) => r.productId != productId),
        ...reviews,
      ];
    } catch (_) {}
  }

  Future<void> addReview(Review review) async {
    // Optimistic
    state = [review, ...state.where((r) =>
        !(r.productId == review.productId && r.studentId == review.studentId))];
    try {
      await ApiService.createReview(
        productId: review.productId,
        rating: review.rating.round(),
        comment: review.comment,
      );
      // Reload from server
      await loadForProduct(review.productId);
    } catch (_) {}
  }
}
