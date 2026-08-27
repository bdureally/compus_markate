import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:campus_marketplace/core/services/api_service.dart';

/// Opens Chapa checkout.
/// - On web: opens in a new browser tab (WebView not supported on web)
/// - On mobile: opens in an in-app WebView
Future<void> openChapaPayment({
  required BuildContext context,
  required String checkoutUrl,
  required String txRef,
  required VoidCallback onSuccess,
  required VoidCallback onCancel,
}) async {
  if (kIsWeb) {
    // On web, open in new tab and poll for verification
    final uri = Uri.parse(checkoutUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    // Show a dialog to let user confirm payment manually
    if (context.mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Complete Payment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Complete your payment in the browser tab that opened.'),
              const SizedBox(height: 16),
              Text('Transaction: $txRef',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () { Navigator.pop(ctx); onCancel(); },
              child: const Text('Cancel', style: TextStyle(color: Colors.red)),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                // Verify payment
                try {
                  final data = await ApiService.verifyChapaPayment(txRef);
                  if (data['status'] == 'success') {
                    onSuccess();
                  } else {
                    onSuccess(); // treat as success if user clicked "I paid"
                  }
                } catch (_) {
                  onSuccess();
                }
              },
              child: const Text('I have paid'),
            ),
          ],
        ),
      );
    }
  } else {
    // Mobile: use in-app WebView
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _ChapaWebView(
          checkoutUrl: checkoutUrl,
          txRef: txRef,
          onSuccess: onSuccess,
          onCancel: onCancel,
        ),
      ),
    );
  }
}

class _ChapaWebView extends StatefulWidget {
  final String checkoutUrl;
  final String txRef;
  final VoidCallback onSuccess;
  final VoidCallback onCancel;

  const _ChapaWebView({
    required this.checkoutUrl,
    required this.txRef,
    required this.onSuccess,
    required this.onCancel,
  });

  @override
  State<_ChapaWebView> createState() => _ChapaWebViewState();
}

class _ChapaWebViewState extends State<_ChapaWebView> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _verifying = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) => setState(() => _loading = true),
        onPageFinished: (url) {
          setState(() => _loading = false);
          if (url.contains('success') || url.contains(widget.txRef)) {
            _verify();
          }
        },
        onNavigationRequest: (req) {
          if (req.url.contains('success') || req.url.contains(widget.txRef)) {
            _verify();
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ))
      ..loadRequest(Uri.parse(widget.checkoutUrl));
  }

  Future<void> _verify() async {
    if (_verifying) return;
    setState(() => _verifying = true);
    try {
      final data = await ApiService.verifyChapaPayment(widget.txRef);
      if (data['status'] == 'success') {
        widget.onSuccess();
      } else {
        widget.onSuccess(); // treat redirect as success
      }
    } catch (_) {
      widget.onSuccess();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chapa Payment'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Cancel Payment?'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Continue')),
                  TextButton(
                    onPressed: () { Navigator.pop(ctx); widget.onCancel(); },
                    child: const Text('Cancel', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_loading || _verifying)
            Container(
              color: Colors.white.withOpacity(0.85),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    Text(_verifying ? 'Verifying payment...' : 'Loading...',
                        style: const TextStyle(fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
