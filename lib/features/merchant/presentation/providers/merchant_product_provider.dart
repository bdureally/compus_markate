// Merchant product operations now go through globalProductsProvider.
// This file re-exports helpers so existing imports don't break.
export 'package:campus_marketplace/core/providers/product_store.dart'
    show globalProductsProvider, GlobalProductsNotifier;
