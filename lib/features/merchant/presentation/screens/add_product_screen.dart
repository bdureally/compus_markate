import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:campus_marketplace/features/marketplace/domain/product_entities.dart';
import 'package:campus_marketplace/core/providers/product_store.dart';
import 'package:campus_marketplace/core/services/api_service.dart';
import 'package:campus_marketplace/core/services/cloudinary_service.dart';
import 'package:campus_marketplace/features/authentication/presentation/providers/auth_provider.dart';

class AddProductScreen extends ConsumerStatefulWidget {
  final Product? editProduct;
  const AddProductScreen({super.key, this.editProduct});

  @override
  ConsumerState<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends ConsumerState<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _descController;
  String _selectedCategory = 'Electronics';
  bool _isLoading = false;
  bool _isUploadingImage = false;
  String? _imageUrl;
  Uint8List? _imagePreviewBytes;

  final _categories = [
    'Electronics', 'Dorm Essentials', 'Books',
    'Services', 'Food & Drinks', 'Clothing',
  ];
  final _categoryIcons = {
    'Electronics': '💻', 'Dorm Essentials': '🛏️', 'Books': '📚',
    'Services': '🛠️', 'Food & Drinks': '🍔', 'Clothing': '👕',
  };

  bool get _isEditing => widget.editProduct != null;

  @override
  void initState() {
    super.initState();
    final p = widget.editProduct;
    _nameController = TextEditingController(text: p?.name ?? '');
    _priceController = TextEditingController(text: p?.price.toString() ?? '');
    _descController = TextEditingController(text: p?.description ?? '');
    if (p != null) {
      _selectedCategory = p.category.name;
      _imageUrl = p.imageUrl;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    setState(() => _isUploadingImage = true);
    try {
      final picked = await CloudinaryService.pickImage();
      if (picked == null) {
        setState(() => _isUploadingImage = false);
        return;
      }
      final (bytes, name) = picked;
      // Show preview immediately
      setState(() => _imagePreviewBytes = bytes);

      // Upload to Cloudinary
      final url = await CloudinaryService.uploadBytes(
        bytes, name,
        folder: 'campus_marketplace/products',
      );
      setState(() {
        _imageUrl = url;
        _isUploadingImage = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image uploaded successfully!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      setState(() => _isUploadingImage = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_imageUrl == null && _imagePreviewBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a product image'), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = ref.read(authProvider);
      final catId = (_categories.indexOf(_selectedCategory) + 1).toString();

      if (_isEditing) {
        await ApiService.updateProduct(
          widget.editProduct!.id,
          name: _nameController.text.trim(),
          description: _descController.text.trim(),
          price: double.parse(_priceController.text),
          category: _selectedCategory,
          imageUrl: _imageUrl,
        );
        final updated = widget.editProduct!.copyWith(
          name: _nameController.text.trim(),
          description: _descController.text.trim(),
          price: double.parse(_priceController.text),
          imageUrl: _imageUrl,
        );
        ref.read(globalProductsProvider.notifier).updateProduct(updated);
      } else {
        // Create in DB — get real ID back
        final resp = await ApiService.createProduct(
          name: _nameController.text.trim(),
          description: _descController.text.trim(),
          price: double.parse(_priceController.text),
          category: _selectedCategory,
          imageUrl: _imageUrl,
        );
        final p = resp['product'] as Map<String, dynamic>;
        final product = Product(
          id: p['id'],
          name: p['name'],
          description: p['description'] ?? '',
          price: double.parse(p['price'].toString()),
          imageUrl: p['image_url'] ?? '',
          category: Category(
            id: catId,
            name: _selectedCategory,
            icon: _categoryIcons[_selectedCategory] ?? '📦',
          ),
          merchantId: p['merchant_id'],
          merchantName: user?.name ?? 'My Store',
          status: ProductStatus.approved,
        );
        ref.read(globalProductsProvider.notifier).addProduct(product);
      }

      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? 'Product updated!' : 'Product posted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Product' : 'Post New Product')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            // Image picker
            GestureDetector(
              onTap: _isUploadingImage ? null : _pickImage,
              child: Container(
                height: 200,
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white10 : Colors.grey[100],
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: const Color(0xFF1A237E).withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: _buildImageArea(),
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Product Name',
                prefixIcon: Icon(Icons.shopping_bag_outlined),
              ),
              validator: (v) => v == null || v.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Category',
                prefixIcon: Icon(Icons.category_outlined),
              ),
              items: _categories
                  .map((c) => DropdownMenuItem(
                        value: c,
                        child: Text('${_categoryIcons[c]} $c'),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _selectedCategory = v!),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _priceController,
              decoration: const InputDecoration(
                labelText: 'Price (ETB)',
                prefixIcon: Icon(Icons.payments_outlined),
                prefixText: 'ETB ',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Required';
                if (double.tryParse(v) == null) return 'Enter a valid number';
                return null;
              },
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _descController,
              decoration: const InputDecoration(
                labelText: 'Description',
                prefixIcon: Icon(Icons.description_outlined),
                hintText: 'Describe your product...',
                alignLabelWithHint: true,
              ),
              maxLines: 4,
              validator: (v) => v == null || v.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: (_isLoading || _isUploadingImage) ? null : _submit,
              child: _isLoading
                  ? const SizedBox(height: 20, width: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(_isEditing ? 'Save Changes' : 'Post Product'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageArea() {
    if (_isUploadingImage) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Uploading to Cloudinary...', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    if (_imagePreviewBytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(_imagePreviewBytes!, fit: BoxFit.cover),
            Positioned(
              bottom: 8, right: 8,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                child: const Icon(Icons.edit, color: Colors.white, size: 16),
              ),
            ),
            if (_imageUrl != null)
              Positioned(
                top: 8, right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.cloud_done, color: Colors.white, size: 12),
                      SizedBox(width: 4),
                      Text('Uploaded', style: TextStyle(color: Colors.white, fontSize: 10)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (_imageUrl != null && _imageUrl!.startsWith('http')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(_imageUrl!, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _placeholder()),
            Positioned(
              bottom: 8, right: 8,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                child: const Icon(Icons.edit, color: Colors.white, size: 16),
              ),
            ),
          ],
        ),
      );
    }

    return _placeholder();
  }

  Widget _placeholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_a_photo_outlined, size: 48,
              color: const Color(0xFF1A237E).withOpacity(0.5)),
          const SizedBox(height: 8),
          const Text('Tap to add product photo',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const Text('JPG or PNG, max 2MB',
              style: TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }
}
