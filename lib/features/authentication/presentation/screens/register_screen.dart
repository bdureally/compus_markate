import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_marketplace/features/authentication/presentation/providers/auth_provider.dart';
import 'package:campus_marketplace/core/services/api_service.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _universityController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _obscurePassword = true;
  String _selectedRole = 'student';
  bool _isLoading = false;
  bool _agreedToTerms = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _universityController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreedToTerms) {
      setState(() => _error = 'You must agree to the terms and conditions to continue.');
      return;
    }
    setState(() { _isLoading = true; _error = null; });

    try {
      await ref.read(authProvider.notifier).register(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        role: _selectedRole,
        universityName: _universityController.text.trim().isNotEmpty
            ? _universityController.text.trim() : null,
        phone: _phoneController.text.trim().isNotEmpty
            ? _phoneController.text.trim() : null,
      );

      if (!mounted) return;

      if (_selectedRole == 'merchant') {
        await ref.read(authProvider.notifier).logout();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registered! Wait for admin approval before logging in.'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 4),
          ),
        );
        context.go('/login');
        return;
      }

      context.go('/student');
    } on ApiException catch (e) {
      setState(() { _error = e.message; _isLoading = false; });
    } catch (_) {
      setState(() { _error = 'Connection failed. Is the server running?'; _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Create Account'), backgroundColor: Colors.transparent),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Join Campus Market',
                    style: theme.textTheme.displayLarge?.copyWith(
                        fontSize: 28, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('Enter your details to get started',
                    style: theme.textTheme.bodyLarge?.copyWith(color: theme.hintColor)),
                const SizedBox(height: 32),
                if (_error != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 24),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: theme.colorScheme.error.withOpacity(0.2)),
                    ),
                    child: Row(children: [
                      Icon(Icons.error_outline, color: theme.colorScheme.error, size: 20),
                      const SizedBox(width: 12),
                      Expanded(child: Text(_error!,
                          style: TextStyle(color: theme.colorScheme.onErrorContainer, fontSize: 13))),
                    ]),
                  ),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline)),
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password (min 6 chars)',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword
                          ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (v) => v == null || v.length < 6 ? 'Min 6 characters' : null,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _universityController,
                  decoration: const InputDecoration(
                      labelText: 'University (optional)', prefixIcon: Icon(Icons.school_outlined)),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                      labelText: 'Phone (optional)', prefixIcon: Icon(Icons.phone_outlined)),
                  keyboardType: TextInputType.phone,
                  onFieldSubmitted: (_) => _register(),
                ),
                const SizedBox(height: 32),
                Text('Register as:',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'student', label: Text('Student'), icon: Icon(Icons.person_outline)),
                    ButtonSegment(value: 'merchant', label: Text('Merchant'), icon: Icon(Icons.store_outlined)),
                  ],
                  selected: {_selectedRole},
                  onSelectionChanged: (s) => setState(() {
                    _selectedRole = s.first;
                    _agreedToTerms = false; // reset on role change
                  }),
                ),
                const SizedBox(height: 16),

                // Merchant-only notice
                if (_selectedRole == 'merchant')
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.orange.withOpacity(0.2)),
                    ),
                    child: const Row(children: [
                      Icon(Icons.info_outline, color: Colors.orange, size: 18),
                      SizedBox(width: 10),
                      Expanded(child: Text(
                          'Merchant accounts require admin approval before you can list products.',
                          style: TextStyle(color: Colors.orange, fontSize: 13))),
                    ]),
                  ),

                // Terms section — shown for both roles
                _TermsSection(
                  role: _selectedRole,
                  agreed: _agreedToTerms,
                  onChanged: (v) => setState(() => _agreedToTerms = v),
                ),

                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: _isLoading ? null : _register,
                  child: _isLoading
                      ? const SizedBox(height: 24, width: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                      : const Text('Create Account'),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Already have an account?', style: TextStyle(color: theme.hintColor)),
                    TextButton(onPressed: () => context.pop(), child: const Text('Login')),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Expandable Terms & Conditions ─────────────────────────────────────────────
class _TermsSection extends StatefulWidget {
  final String role;
  final bool agreed;
  final ValueChanged<bool> onChanged;
  const _TermsSection({required this.role, required this.agreed, required this.onChanged});

  @override
  State<_TermsSection> createState() => _TermsSectionState();
}

class _TermsSectionState extends State<_TermsSection> {
  bool _expanded = false;

  static const _merchantTerms = '''1. Registration
• Merchant eligibility: Only merchants who meet the platform's requirements may register.
• Account creation: Merchants must provide accurate information during registration.

2. Posting Products
• Product listing: Merchants may post products for sale on the platform.
• Compliance: All posted materials must comply with applicable laws and platform policies.

3. Fees and Payments
• Posting fee: For every product posted, the merchant must pay 2% of the product's listed price as a posting fee.
• Payment method: Fees will be automatically deducted or invoiced at the time of posting.
• Non-refundable: Posting fees are non-refundable, even if the product is later removed.

4. Merchant Obligations
• Accuracy: Merchants must ensure product details and prices are correct.
• Responsibility: Merchants are responsible for all costs, taxes, and obligations related to their products.

5. Platform Rights
• Suspension: The platform reserves the right to suspend or terminate merchant accounts for violations.
• Fee adjustments: The platform may revise posting fees with prior notice.''';

  static const _studentTerms = '''1. Registration
• Eligibility: Students must provide accurate personal and academic information during registration.
• Approval: The institution reserves the right to accept or reject applications at its discretion.

2. Fees and Payments
• Non-refundable payments: All registration fees, tuition fees, and related payments are strictly non-refundable under any circumstances.
• Payment schedule: Students must adhere to the payment deadlines set by the institution.
• Outstanding balances: Failure to settle balances may result in suspension of services or denial of access to classes.

3. Student Obligations
• Compliance: Students must comply with institutional policies, codes of conduct, and academic regulations.
• Accuracy of information: Students are responsible for ensuring that all submitted information is correct and up to date.
• Responsibility: Students are accountable for their own academic progress and financial obligations.

4. Institution Rights
• Policy enforcement: The institution reserves the right to enforce disciplinary measures for violations.
• Fee adjustments: The institution may revise fees or policies with prior notice.
• Termination: The institution may suspend or terminate a student's registration for non-compliance or non-payment.''';

  @override
  Widget build(BuildContext context) {
    final terms = widget.role == 'merchant' ? _merchantTerms : _studentTerms;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: widget.agreed
              ? Colors.green.withOpacity(0.4)
              : Colors.grey.withOpacity(0.3),
        ),
        color: widget.agreed ? Colors.green.withOpacity(0.04) : Colors.transparent,
      ),
      child: Column(
        children: [
          // Checkbox + More/Less toggle
          InkWell(
            onTap: () => widget.onChanged(!widget.agreed),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Checkbox(
                    value: widget.agreed,
                    onChanged: (v) => widget.onChanged(v ?? false),
                    activeColor: Colors.green,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  const SizedBox(width: 4),
                  const Expanded(
                    child: Text('Do you agree to the terms?',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _expanded = !_expanded),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _expanded ? 'Less' : 'More',
                          style: const TextStyle(
                              color: Color(0xFF1A237E),
                              fontSize: 12,
                              fontWeight: FontWeight.w600),
                        ),
                        Icon(
                          _expanded ? Icons.expand_less : Icons.expand_more,
                          color: const Color(0xFF1A237E),
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Expandable terms text
          if (_expanded)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(
                terms,
                style: const TextStyle(fontSize: 12, height: 1.7, color: Colors.grey),
              ),
            ),
        ],
      ),
    );
  }
}
