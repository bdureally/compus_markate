import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_marketplace/features/shopping_cart/presentation/providers/cart_provider.dart';
import 'package:campus_marketplace/features/orders/presentation/providers/order_providers.dart';
import 'package:campus_marketplace/features/authentication/presentation/providers/auth_provider.dart';
import 'package:campus_marketplace/core/services/api_service.dart';
import 'package:campus_marketplace/core/providers/notification_provider.dart';
import 'package:campus_marketplace/core/services/cloudinary_service.dart';
import 'package:campus_marketplace/core/services/chapa_service.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  int _currentStep = 0;
  String _selectedPayment = 'cash';
  bool _isPlacingOrder = false;
  String? _screenshotUrl;
  Uint8List? _screenshotPreview;
  bool _uploadingScreenshot = false;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _universityController = TextEditingController();
  final _campusController = TextEditingController();
  final _locationController = TextEditingController();
  final _instructionsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider);
    if (user != null) {
      _nameController.text = user.name;
      _phoneController.text = user.phone ?? '';
      _universityController.text = user.university ?? '';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _universityController.dispose();
    _campusController.dispose();
    _locationController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartItems = ref.watch(cartProvider);
    final total = ref.watch(cartProvider.notifier).totalAmount;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Form(
        key: _formKey,
        child: Stepper(
          type: StepperType.horizontal,
          currentStep: _currentStep,
          onStepContinue: _onContinue,
          onStepCancel: () { if (_currentStep > 0) setState(() => _currentStep--); },
          controlsBuilder: (context, details) => Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isPlacingOrder ? null : details.onStepContinue,
                    child: _isPlacingOrder
                        ? const SizedBox(height: 20, width: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : Text(_currentStep == 2 ? 'Place Order' : 'Continue'),
                  ),
                ),
                if (_currentStep > 0) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: details.onStepCancel,
                      child: const Text('Back'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          steps: [
            Step(
              title: const Text('Info'),
              isActive: _currentStep >= 0,
              state: _currentStep > 0 ? StepState.complete : StepState.indexed,
              content: _buildDeliveryForm(),
            ),
            Step(
              title: const Text('Payment'),
              isActive: _currentStep >= 1,
              state: _currentStep > 1 ? StepState.complete : StepState.indexed,
              content: _buildPaymentStep(),
            ),
            Step(
              title: const Text('Screenshot'),
              isActive: _currentStep >= 2,
              state: _currentStep > 2 ? StepState.complete : StepState.indexed,
              content: _buildScreenshotStep(),
            ),
            Step(
              title: const Text('Confirm'),
              isActive: _currentStep >= 3,
              content: _buildConfirmStep(cartItems, total),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeliveryForm() {
    return Column(
      children: [
        TextFormField(
          controller: _nameController,
          decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline)),
          validator: (v) => v == null || v.isEmpty ? 'Required' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _phoneController,
          decoration: const InputDecoration(labelText: 'Phone Number', prefixIcon: Icon(Icons.phone_outlined)),
          keyboardType: TextInputType.phone,
          validator: (v) => v == null || v.isEmpty ? 'Required' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _universityController,
          decoration: const InputDecoration(labelText: 'University Name', prefixIcon: Icon(Icons.school_outlined)),
          validator: (v) => v == null || v.isEmpty ? 'Required' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _campusController,
          decoration: const InputDecoration(labelText: 'Campus Name', prefixIcon: Icon(Icons.location_city_outlined)),
          validator: (v) => v == null || v.isEmpty ? 'Required' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _locationController,
          decoration: const InputDecoration(labelText: 'Delivery Location (Dorm/Block/Room)', prefixIcon: Icon(Icons.location_on_outlined)),
          validator: (v) => v == null || v.isEmpty ? 'Required' : null,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _instructionsController,
          decoration: const InputDecoration(
            labelText: 'Delivery Instructions (optional)',
            prefixIcon: Icon(Icons.notes_outlined),
            hintText: 'e.g. Call me when you arrive',
          ),
          maxLines: 2,
        ),
      ],
    );
  }

  Widget _buildPaymentStep() {
    final theme = Theme.of(context);

    // Payment options with account details
    final methods = [
      _PaymentOption(
        id: 'cash',
        icon: Icons.money,
        label: 'Cash on Delivery',
        subtitle: 'Pay when you receive',
        details: null,
      ),
      _PaymentOption(
        id: 'cbe',
        icon: Icons.account_balance,
        label: 'CBE (Commercial Bank)',
        subtitle: 'Bank transfer',
        details: 'Account No: 1000438499378',
      ),
      _PaymentOption(
        id: 'abyssinia',
        icon: Icons.account_balance_outlined,
        label: 'Bank of Abyssinia',
        subtitle: 'Bank transfer',
        details: 'Account No: 12324498',
      ),
      _PaymentOption(
        id: 'telebirr',
        icon: Icons.phone_android,
        label: 'Telebirr',
        subtitle: 'Mobile money',
        details: 'Phone: 0949373883',
      ),
      _PaymentOption(
        id: 'mpesa',
        icon: Icons.smartphone,
        label: 'M-Pesa',
        subtitle: 'Mobile money',
        details: 'Phone: 0788365423',
      ),
      _PaymentOption(
        id: 'chapa',
        icon: Icons.payment,
        label: 'Chapa',
        subtitle: 'Pay online — Telebirr, CBE, cards & more',
        details: null,
        isChapa: true,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Select Payment Method',
            style: TextStyle(fontWeight: FontWeight.bold, color: theme.hintColor, fontSize: 12)),
        const SizedBox(height: 12),
        ...methods.map((m) {
          final isSelected = _selectedPayment == m.id;
          return GestureDetector(
            onTap: () => setState(() => _selectedPayment = m.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? theme.colorScheme.primary : theme.dividerColor,
                  width: isSelected ? 2 : 1,
                ),
                color: isSelected ? theme.colorScheme.primary.withOpacity(0.05) : null,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? theme.colorScheme.primary.withOpacity(0.1)
                          : theme.dividerColor.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(m.icon,
                        color: isSelected ? theme.colorScheme.primary : theme.hintColor,
                        size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.label,
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: isSelected ? theme.colorScheme.primary : null)),
                        Text(m.subtitle,
                            style: TextStyle(color: theme.hintColor, fontSize: 12)),
                        if (isSelected && m.details != null) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.copy_outlined,
                                    size: 14, color: theme.colorScheme.primary),
                                const SizedBox(width: 6),
                                Text(m.details!,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: theme.colorScheme.primary)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text('Please transfer the total amount to this account before placing your order.',
                              style: TextStyle(color: theme.hintColor, fontSize: 11)),
                        ],
                      ],
                    ),
                  ),
                  if (isSelected)
                    Icon(Icons.check_circle, color: theme.colorScheme.primary, size: 20),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildScreenshotStep() {
    final isCash = _selectedPayment == 'cash';

    if (isCash) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.green.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.green.withOpacity(0.3)),
        ),
        child: const Row(children: [
          Icon(Icons.check_circle_outline, color: Colors.green),
          SizedBox(width: 12),
          Expanded(child: Text('Cash on delivery — no screenshot needed.',
              style: TextStyle(color: Colors.green, fontWeight: FontWeight.w500))),
        ]),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Upload Payment Screenshot',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 6),
        Text(
          'Please transfer the amount to the selected account, then upload a screenshot of your payment confirmation. (Optional: you can also upload this later from your "My Orders" screen).',
          style: TextStyle(color: Colors.grey[600], fontSize: 13),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _uploadingScreenshot ? null : _pickScreenshot,
          child: Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _screenshotUrl != null
                    ? Colors.green
                    : const Color(0xFF1A237E).withOpacity(0.4),
                width: 2,
              ),
              color: _screenshotUrl != null
                  ? Colors.green.withOpacity(0.04)
                  : Colors.grey.withOpacity(0.05),
            ),
            child: _buildScreenshotPreview(),
          ),
        ),
        if (_screenshotUrl != null) ...[
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 16),
            const SizedBox(width: 6),
            const Text('Screenshot uploaded successfully!',
                style: TextStyle(color: Colors.green, fontWeight: FontWeight.w500, fontSize: 13)),
          ]),
        ],
      ],
    );
  }

  Widget _buildScreenshotPreview() {
    if (_uploadingScreenshot) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Uploading...', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }
    if (_screenshotPreview != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(_screenshotPreview!, fit: BoxFit.cover),
            Positioned(
              bottom: 8, right: 8,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                child: const Icon(Icons.edit, color: Colors.white, size: 14),
              ),
            ),
          ],
        ),
      );
    }
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.upload_file_outlined, size: 44,
              color: const Color(0xFF1A237E).withOpacity(0.5)),
          const SizedBox(height: 8),
          const Text('Tap to upload screenshot',
              style: TextStyle(fontWeight: FontWeight.bold)),
          const Text('JPG or PNG', style: TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }

  Future<void> _pickScreenshot() async {
    setState(() => _uploadingScreenshot = true);
    try {
      final picked = await CloudinaryService.pickImage();
      if (picked == null) { setState(() => _uploadingScreenshot = false); return; }
      final (bytes, name) = picked;
      setState(() => _screenshotPreview = bytes);
      final url = await CloudinaryService.uploadBytes(
          bytes, name, folder: 'campus_marketplace/payment_screenshots');
      setState(() { _screenshotUrl = url; _uploadingScreenshot = false; });
    } catch (e) {
      setState(() => _uploadingScreenshot = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Widget _buildConfirmStep(cartItems, double total) {
    return Column(
      children: [
        _SummaryCard('Delivery Details', [
          ('Name', _nameController.text),
          ('Phone', _phoneController.text),
          ('University', _universityController.text),
          ('Campus', _campusController.text),
          ('Location', _locationController.text),
          if (_instructionsController.text.isNotEmpty)
            ('Instructions', _instructionsController.text),
        ]),
        const SizedBox(height: 12),
        _SummaryCard('Payment', [('Method', _paymentLabel(_selectedPayment))]),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Order Summary', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                ...cartItems.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text('${item.product.name} ×${item.quantity}',
                              style: const TextStyle(fontSize: 13))),
                          Text('ETB ${item.totalPrice.toStringAsFixed(0)}',
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    )),
                const Divider(),
                _TotalRow('Subtotal', 'ETB ${total.toStringAsFixed(0)}'),
                _TotalRow('Delivery Fee', 'ETB 20'),
                const Divider(),
                _TotalRow('Total', 'ETB ${(total + 20).toStringAsFixed(0)}',
                    bold: true, color: Theme.of(context).colorScheme.primary),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _paymentLabel(String id) {
    switch (id) {
      case 'cash': return 'Cash on Delivery';
      case 'cbe': return 'CBE — Acc: 1000438499378';
      case 'abyssinia': return 'Bank of Abyssinia — Acc: 12324498';
      case 'telebirr': return 'Telebirr — 0949373883';
      case 'mpesa': return 'M-Pesa — 0788365423';
      default: return id;
    }
  }

  void _onContinue() {
    if (_currentStep == 0) {
      if (_formKey.currentState!.validate()) setState(() => _currentStep++);
    } else if (_currentStep == 1) {
      setState(() => _currentStep++);
    } else if (_currentStep == 2) {
      // Screenshot step — optional during checkout
      setState(() => _currentStep++);
    } else {
      _placeOrder();
    }
  }

  Future<void> _placeOrder() async {
    final cartItems = ref.read(cartProvider);
    final user = ref.read(authProvider);
    if (cartItems.isEmpty || user == null) return;

    // Handle Chapa separately — open WebView
    if (_selectedPayment == 'chapa') {
      await _initiateChapaPayment();
      return;
    }

    setState(() => _isPlacingOrder = true);

    try {
      final merchantId = cartItems.first.product.merchantId;
      final total = ref.read(cartProvider.notifier).totalAmount + 20;

      await ApiService.createOrder({
        'merchant_id': merchantId,
        'items': cartItems.map((i) => {
          'product_id': i.product.id,
          'quantity': i.quantity,
        }).toList(),
        'university_name': _universityController.text.trim(),
        'campus_name': _campusController.text.trim(),
        'phone_number': _phoneController.text.trim(),
        'delivery_location': _locationController.text.trim(),
        'delivery_instructions': _instructionsController.text.trim(),
        'payment_method': _selectedPayment == 'cash' ? 'cash' : 'mobile',
        if (_screenshotUrl != null) 'payment_screenshot': _screenshotUrl,
      });

      await ref.read(orderProvider.notifier).refresh();
      await ref.read(notificationProvider.notifier).refresh();
      await ref.read(cartProvider.notifier).clearCart();

      if (mounted) {
        setState(() => _isPlacingOrder = false);
        _showSuccess();
        Future.microtask(() {
          if (Navigator.canPop(context)) Navigator.pop(context);
          context.go('/student');
        });
      }
    } on ApiException catch (e) {
      setState(() => _isPlacingOrder = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      setState(() => _isPlacingOrder = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _initiateChapaPayment() async {
    final cartItems = ref.read(cartProvider);
    final user = ref.read(authProvider);
    if (cartItems.isEmpty || user == null) return;

    setState(() => _isPlacingOrder = true);

    try {
      final total = ref.read(cartProvider.notifier).totalAmount + 20;
      final txRef = 'CAMPUS-${DateTime.now().millisecondsSinceEpoch}';
      final nameParts = user.name.split(' ');

      final data = await ApiService.initializeChapaPayment(
        amount: total,
        email: user.email,
        firstName: nameParts.first,
        lastName: nameParts.length > 1 ? nameParts.last : 'User',
        txRef: txRef,
        phoneNumber: _phoneController.text.trim(),
      );

      final checkoutUrl = data['checkout_url'] as String;
      setState(() => _isPlacingOrder = false);

      if (!mounted) return;

      await openChapaPayment(
        context: context,
        checkoutUrl: checkoutUrl,
        txRef: txRef,
        onSuccess: () => _createOrderAfterChapa(txRef),
        onCancel: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Payment cancelled'), backgroundColor: Colors.orange),
          );
        },
      );
    } on ApiException catch (e) {
      setState(() => _isPlacingOrder = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      setState(() => _isPlacingOrder = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Chapa error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _createOrderAfterChapa(String txRef) async {
    final cartItems = ref.read(cartProvider);
    final user = ref.read(authProvider);
    if (cartItems.isEmpty || user == null) return;

    setState(() => _isPlacingOrder = true);
    try {
      final merchantId = cartItems.first.product.merchantId;

      await ApiService.createOrder({
        'merchant_id': merchantId,
        'items': cartItems.map((i) => {
          'product_id': i.product.id,
          'quantity': i.quantity,
        }).toList(),
        'university_name': _universityController.text.trim(),
        'campus_name': _campusController.text.trim(),
        'phone_number': _phoneController.text.trim(),
        'delivery_location': _locationController.text.trim(),
        'delivery_instructions': _instructionsController.text.trim(),
        'payment_method': 'mobile',
        'payment_screenshot': 'chapa:$txRef', // mark as Chapa payment
      });

      await ref.read(orderProvider.notifier).refresh();
      await ref.read(notificationProvider.notifier).refresh();
      await ref.read(cartProvider.notifier).clearCart();

      if (mounted) {
        setState(() => _isPlacingOrder = false);
        _showSuccess();
        // Navigate back to home after showing success
        Future.microtask(() => context.go('/student'));
      }
    } catch (e) {
      setState(() => _isPlacingOrder = false);
    }
  }

  void _showSuccess() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(color: Color(0xFF388E3C), shape: BoxShape.circle),
              child: const Icon(Icons.check, color: Colors.white, size: 40),
            ),
            const SizedBox(height: 20),
            const Text('Payment Completed!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text(
              'Your payment was successful. You\'ll be notified when the merchant confirms the order.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () { Navigator.pop(ctx); context.go('/student'); },
            child: const Text('Back to Home'),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final List<(String, String)> rows;
  const _SummaryCard(this.title, this.rows);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 10),
            ...rows.map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 90, child: Text(r.$1, style: const TextStyle(color: Colors.grey, fontSize: 12))),
                      Expanded(child: Text(r.$2, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13))),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? color;
  const _TotalRow(this.label, this.value, {this.bold = false, this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          Text(value, style: TextStyle(
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            color: color, fontSize: bold ? 16 : 14,
          )),
        ],
      ),
    );
  }
}

class _PaymentOption {
  final String id;
  final IconData icon;
  final String label;
  final String subtitle;
  final String? details;
  final bool isChapa;

  const _PaymentOption({
    required this.id,
    required this.icon,
    required this.label,
    required this.subtitle,
    this.details,
    this.isChapa = false,
  });
}
