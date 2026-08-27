import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:campus_marketplace/core/config/app_config.dart';

class ApiService {
  static String get baseUrl {
    if (kIsWeb) return 'http://localhost:$kBackendPort/api';
    return 'http://$kBackendHost:$kBackendPort/api';
  }
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'auth_token';

  // ── Token management ──────────────────────────────────────────
  static Future<void> saveToken(String token) async {
    if (kIsWeb) {
      // SecureStorage on web uses localStorage under the hood
      await _storage.write(key: _tokenKey, value: token);
    } else {
      await _storage.write(key: _tokenKey, value: token);
    }
  }

  static Future<String?> getToken() => _storage.read(key: _tokenKey);

  static Future<void> deleteToken() => _storage.delete(key: _tokenKey);

  // ── HTTP helpers ───────────────────────────────────────────────
  static Future<Map<String, String>> _headers({bool auth = false}) async {
    final headers = {'Content-Type': 'application/json'};
    if (auth) {
      final token = await getToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  static Map<String, dynamic> _parse(http.Response res) {
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 400) {
      throw ApiException(body['error'] ?? 'Request failed', res.statusCode);
    }
    return body;
  }

  // ── AUTH ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: await _headers(),
      body: jsonEncode({'email': email, 'password': password}),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String role,
    String? universityName,
    String? phone,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: await _headers(),
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        'role': role,
        if (universityName != null) 'university_name': universityName,
        if (phone != null) 'phone': phone,
      }),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> getMe() async {
    final res = await http.get(
      Uri.parse('$baseUrl/auth/me'),
      headers: await _headers(auth: true),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> updateProfile({
    String? name,
    String? phone,
    String? universityName,
    String? profileImage,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (phone != null) body['phone'] = phone;
    if (universityName != null) body['university_name'] = universityName;
    if (profileImage != null) body['profile_image'] = profileImage;

    final res = await http.put(
      Uri.parse('$baseUrl/auth/profile'),
      headers: await _headers(auth: true),
      body: jsonEncode(body),
    );
    return _parse(res);
  }

  // ── PRODUCTS ───────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getProducts({
    String? category,
    String? search,
    double? minPrice,
    double? maxPrice,
    int page = 1,
    int limit = 20,
  }) async {
    final params = {
      'page': '$page',
      'limit': '$limit',
      if (category != null) 'category': category,
      if (search != null && search.isNotEmpty) 'search': search,
      if (minPrice != null) 'min_price': '$minPrice',
      if (maxPrice != null) 'max_price': '$maxPrice',
    };
    final uri = Uri.parse('$baseUrl/products').replace(queryParameters: params);
    final res = await http.get(uri, headers: await _headers());
    return _parse(res);
  }

  static Future<Map<String, dynamic>> getProductById(String id) async {
    final res = await http.get(
      Uri.parse('$baseUrl/products/$id'),
      headers: await _headers(),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> getMerchantProducts() async {
    final res = await http.get(
      Uri.parse('$baseUrl/products/merchant/mine'),
      headers: await _headers(auth: true),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> getAllProductsAdmin() async {
    final res = await http.get(
      Uri.parse('$baseUrl/products/admin/all'),
      headers: await _headers(auth: true),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> createProduct({
    required String name,
    required String description,
    required double price,
    required String category,
    String? imageUrl,
  }) async {
    // Send as JSON with image URL (already uploaded to Cloudinary)
    final res = await http.post(
      Uri.parse('$baseUrl/products'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        'name': name,
        'description': description,
        'price': price,
        'category': category,
        if (imageUrl != null) 'image_url': imageUrl,
      }),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> updateProduct(
    String id, {
    String? name,
    String? description,
    double? price,
    String? category,
    String? imageUrl,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (description != null) body['description'] = description;
    if (price != null) body['price'] = price;
    if (category != null) body['category'] = category;
    if (imageUrl != null) body['image_url'] = imageUrl;

    final res = await http.put(
      Uri.parse('$baseUrl/products/$id'),
      headers: await _headers(auth: true),
      body: jsonEncode(body),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> deleteProduct(String id) async {
    final res = await http.delete(
      Uri.parse('$baseUrl/products/$id'),
      headers: await _headers(auth: true),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> updateProductStatus(String id, String status) async {
    final res = await http.put(
      Uri.parse('$baseUrl/products/$id/status'),
      headers: await _headers(auth: true),
      body: jsonEncode({'status': status}),
    );
    return _parse(res);
  }

  // ── ORDERS ─────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> createOrder(Map<String, dynamic> data) async {
    final res = await http.post(
      Uri.parse('$baseUrl/orders'),
      headers: await _headers(auth: true),
      body: jsonEncode(data),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> getStudentOrders() async {
    final res = await http.get(
      Uri.parse('$baseUrl/orders/student'),
      headers: await _headers(auth: true),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> getMerchantOrders() async {
    final res = await http.get(
      Uri.parse('$baseUrl/orders/merchant'),
      headers: await _headers(auth: true),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> getAllOrders() async {
    final res = await http.get(
      Uri.parse('$baseUrl/orders'),
      headers: await _headers(auth: true),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> updateOrderStatus(String id, String status) async {
    final res = await http.put(
      Uri.parse('$baseUrl/orders/$id/status'),
      headers: await _headers(auth: true),
      body: jsonEncode({'status': status}),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> uploadOrderScreenshot(String id, String screenshotUrl) async {
    final res = await http.put(
      Uri.parse('$baseUrl/orders/$id/screenshot'),
      headers: await _headers(auth: true),
      body: jsonEncode({'payment_screenshot': screenshotUrl}),
    );
    return _parse(res);
  }

  // ── CART ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getCart() async {
    final res = await http.get(
      Uri.parse('$baseUrl/cart'),
      headers: await _headers(auth: true),
    );
    return _parse(res);
  }

  static Future<void> addToCart(String productId, int quantity) async {
    final res = await http.post(
      Uri.parse('$baseUrl/cart/add'),
      headers: await _headers(auth: true),
      body: jsonEncode({'product_id': productId, 'quantity': quantity}),
    );
    _parse(res);
  }

  static Future<void> updateCartItem(String productId, int quantity) async {
    final res = await http.put(
      Uri.parse('$baseUrl/cart/update'),
      headers: await _headers(auth: true),
      body: jsonEncode({'product_id': productId, 'quantity': quantity}),
    );
    _parse(res);
  }

  static Future<void> removeFromCart(String productId) async {
    final res = await http.delete(
      Uri.parse('$baseUrl/cart/remove/$productId'),
      headers: await _headers(auth: true),
    );
    _parse(res);
  }

  static Future<void> clearCart() async {
    final res = await http.delete(
      Uri.parse('$baseUrl/cart/clear'),
      headers: await _headers(auth: true),
    );
    _parse(res);
  }

  // ── FAVORITES ──────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getFavorites() async {
    final res = await http.get(
      Uri.parse('$baseUrl/favorites'),
      headers: await _headers(auth: true),
    );
    return _parse(res);
  }

  static Future<void> addFavorite(String productId) async {
    final res = await http.post(
      Uri.parse('$baseUrl/favorites'),
      headers: await _headers(auth: true),
      body: jsonEncode({'product_id': productId}),
    );
    _parse(res);
  }

  static Future<void> removeFavorite(String productId) async {
    final res = await http.delete(
      Uri.parse('$baseUrl/favorites/$productId'),
      headers: await _headers(auth: true),
    );
    _parse(res);
  }

  // ── REVIEWS ────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getProductReviews(String productId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/reviews/product/$productId'),
      headers: await _headers(),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> createReview({
    required String productId,
    required int rating,
    required String comment,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/reviews'),
      headers: await _headers(auth: true),
      body: jsonEncode({'product_id': productId, 'rating': rating, 'comment': comment}),
    );
    return _parse(res);
  }

  // ── NOTIFICATIONS ──────────────────────────────────────────────
  static Future<Map<String, dynamic>> getNotifications() async {
    final res = await http.get(
      Uri.parse('$baseUrl/notifications'),
      headers: await _headers(auth: true),
    );
    return _parse(res);
  }

  static Future<void> markAllNotificationsRead() async {
    final res = await http.put(
      Uri.parse('$baseUrl/notifications/read'),
      headers: await _headers(auth: true),
    );
    _parse(res);
  }

  static Future<void> markNotificationRead(String id) async {
    final res = await http.put(
      Uri.parse('$baseUrl/notifications/$id/read'),
      headers: await _headers(auth: true),
    );
    _parse(res);
  }

  // ── CHAPA PAYMENT ─────────────────────────────────────────────
  static Future<Map<String, dynamic>> initializeChapaPayment({
    required double amount,
    required String email,
    required String firstName,
    required String lastName,
    required String txRef,
    String? phoneNumber,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/chapa/initialize'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        'amount': amount,
        'email': email,
        'first_name': firstName,
        'last_name': lastName,
        'tx_ref': txRef,
        if (phoneNumber != null) 'phone_number': phoneNumber,
      }),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> verifyChapaPayment(String txRef) async {
    final res = await http.get(
      Uri.parse('$baseUrl/chapa/verify/$txRef'),
      headers: await _headers(auth: true),
    );
    return _parse(res);
  }
  static Future<Map<String, dynamic>> getAllUsers({String? role, String? status}) async {
    final params = <String, String>{};
    if (role != null) params['role'] = role;
    if (status != null) params['status'] = status;
    final uri = Uri.parse('$baseUrl/users').replace(queryParameters: params);
    final res = await http.get(uri, headers: await _headers(auth: true));
    return _parse(res);
  }

  static Future<Map<String, dynamic>> updateUserStatus(String id, String status) async {
    final res = await http.put(
      Uri.parse('$baseUrl/users/$id/status'),
      headers: await _headers(auth: true),
      body: jsonEncode({'status': status}),
    );
    return _parse(res);
  }

  static Future<void> makeAdmin(String id) async {
    final res = await http.put(
      Uri.parse('$baseUrl/users/$id/role'),
      headers: await _headers(auth: true),
      body: jsonEncode({'role': 'admin'}),
    );
    _parse(res);
  }

  static Future<void> deleteUser(String id) async {
    final res = await http.delete(
      Uri.parse('$baseUrl/users/$id'),
      headers: await _headers(auth: true),
    );
    _parse(res);
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}
