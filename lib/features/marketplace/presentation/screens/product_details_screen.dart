import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_marketplace/features/marketplace/domain/product_entities.dart';
import 'package:campus_marketplace/features/marketplace/presentation/widgets/interactive_rating.dart';
import 'package:campus_marketplace/features/marketplace/presentation/providers/favorites_provider.dart';
import 'package:campus_marketplace/features/marketplace/presentation/providers/reviews_provider.dart';
import 'package:campus_marketplace/features/shopping_cart/presentation/providers/cart_provider.dart';
import 'package:campus_marketplace/features/authentication/presentation/providers/auth_provider.dart';

class ProductDetailsScreen extends ConsumerStatefulWidget {
  final Product product;
  const ProductDetailsScreen({super.key, required this.product});

  @override
  ConsumerState<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends ConsumerState<ProductDetailsScreen> {
  int _quantity = 1;
  final _reviewController = TextEditingController();
  double _reviewRating = 5.0;

  @override
  void initState() {
    super.initState();
    // Load reviews from API
    Future.microtask(() =>
        ref.read(reviewsProvider.notifier).loadForProduct(widget.product.id));
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isFavorite =
        ref.watch(favoritesProvider).any((p) => p.id == widget.product.id);
    final reviews = ref.watch(productReviewsProvider(widget.product.id));

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 320,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: widget.product.imageUrl.isNotEmpty
                  ? Image.network(
                      widget.product.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: theme.brightness == Brightness.light ? Colors.grey[200] : Colors.grey[800],
                        child: Icon(Icons.image_outlined, size: 80, 
                            color: theme.brightness == Brightness.light ? Colors.grey : Colors.grey[600]),
                      ),
                    )
                  : Container(
                      color: theme.brightness == Brightness.light ? Colors.grey[200] : Colors.grey[800],
                      child: Icon(Icons.image_outlined, size: 80, 
                          color: theme.brightness == Brightness.light ? Colors.grey : Colors.grey[600]),
                    ),
            ),
            actions: [
              IconButton(
                style: IconButton.styleFrom(backgroundColor: theme.cardColor.withOpacity(0.5)),
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? Colors.red : null,
                ),
                onPressed: () {
                  ref.read(favoritesProvider.notifier).toggleFavorite(widget.product);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(isFavorite
                        ? 'Removed from favorites'
                        : 'Added to favorites'),
                    duration: const Duration(seconds: 1),
                  ));
                },
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category + Rating
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          widget.product.category.name,
                          style: TextStyle(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12),
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 18),
                          const SizedBox(width: 4),
                          Text(widget.product.rating.toString(),
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(' (${widget.product.reviewsCount})',
                              style: TextStyle(color: theme.hintColor, fontSize: 13)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.product.name,
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Sold by ${widget.product.merchantName}',
                    style: TextStyle(
                        color: colorScheme.primary, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'ETB ${widget.product.price}',
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.primary),
                  ),
                  const SizedBox(height: 20),
                  const Text('Description',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    widget.product.description,
                    style: TextStyle(fontSize: 15, height: 1.6, color: theme.textTheme.bodyLarge?.color?.withOpacity(0.85)),
                  ),
                  const SizedBox(height: 24),
                  // Quantity selector
                  const Text('Quantity',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _QtyBtn(
                        icon: Icons.remove,
                        onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text('$_quantity',
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                      ),
                      _QtyBtn(
                        icon: Icons.add,
                        onPressed: () => setState(() => _quantity++),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  const Divider(),
                  // Reviews section
                  const SizedBox(height: 16),
                  const Text('Reviews',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  if (reviews.isEmpty)
                    Text('No reviews yet. Be the first!',
                        style: TextStyle(color: theme.hintColor))
                  else
                    ...reviews.map((r) => _ReviewTile(review: r)),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),
                  const Text('Write a Review',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  InteractiveRating(
                    initialRating: _reviewRating,
                    onRatingChanged: (r) => setState(() => _reviewRating = r),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _reviewController,
                    decoration: const InputDecoration(
                      hintText: 'Share your experience...',
                      prefixIcon: Icon(Icons.rate_review_outlined),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _submitReview,
                    icon: const Icon(Icons.send_outlined),
                    label: const Text('Submit Review'),
                    style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50)),
                  ),
                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: BoxDecoration(
          color: theme.cardColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(theme.brightness == Brightness.light ? 0.06 : 0.4),
              blurRadius: 12,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: () {
            ref.read(cartProvider.notifier).addItem(widget.product, _quantity);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Added $_quantity × ${widget.product.name} to cart'),
                action: SnackBarAction(label: 'View Cart', onPressed: () => context.push('/cart')),
              ),
            );
          },
          style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 56)),
          child: Text(
              'Add to Cart · ETB ${(widget.product.price * _quantity).toStringAsFixed(0)}'),
        ),
      ),
    );
  }

  void _submitReview() {
    final user = ref.read(authProvider);
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to leave a review')),
      );
      return;
    }
    if (_reviewController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please write a comment')),
      );
      return;
    }

    final review = Review(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      productId: widget.product.id,
      studentId: user.id,
      studentName: user.name,
      rating: _reviewRating,
      comment: _reviewController.text.trim(),
      createdAt: DateTime.now(),
    );

    ref.read(reviewsProvider.notifier).addReview(review);
    _reviewController.clear();
    setState(() => _reviewRating = 5.0);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Review submitted!'), backgroundColor: Colors.green),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  const _QtyBtn({required this.icon, this.onPressed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(10),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, size: 20,
              color: onPressed == null ? theme.disabledColor : null),
        ),
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final Review review;
  const _ReviewTile({required this.review});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.light ? Colors.grey.withOpacity(0.05) : Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: theme.colorScheme.primary,
                child: Text(
                  review.studentName.substring(0, 1).toUpperCase(),
                  style: TextStyle(color: theme.colorScheme.onPrimary, fontSize: 12),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(review.studentName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    Text(
                      DateFormat('MMM d, y').format(review.createdAt),
                      style: TextStyle(color: theme.hintColor, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.star, color: Colors.amber, size: 14),
                  const SizedBox(width: 2),
                  Text(review.rating.toString(),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(review.comment,
              style: TextStyle(fontSize: 13, height: 1.5, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.9))),
        ],
      ),
    );
  }
}
