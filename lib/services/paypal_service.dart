import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:webview_flutter/webview_flutter.dart';

/// PayPal SANDBOX settings (demo money only).
///
/// Get these from https://developer.paypal.com/dashboard
/// > Apps & Credentials > Sandbox > your app.
///
/// NOTE: keeping the secret inside the app is fine for a sandbox demo or an
/// assignment, but a real shop must create/capture orders on a server instead,
/// because anyone can extract the secret from an APK.
class PayPalConfig {
  static const String clientId = 'BAA6bXhNO8GwPC2IZeeY7_ceG9XdkbjnDmxspeRBG03x-TXfwYncqi4DGddF1GhqNIOGYPZr_qmdxuhmZQ';
  static const String secret = 'EMbXBhSyvR47XNUwpw27A6unyP6Z8XLBBKY4PCgDcBwJKA-SjeMreicWPxlUGTT77OiMfkfSOwmYtdzg';

  static const String baseUrl = 'https://api-m.sandbox.paypal.com';

  /// Currency charged on PayPal. The shop prices are in RM, so MYR is used.
  /// If PayPal ever rejects MYR for your sandbox account, change this to
  /// 'USD' (and convert the amount in PayPalService.pay).
  static const String currency = 'MYR';

  /// PayPal sends the WebView to one of these after the buyer approves or
  /// cancels. The app intercepts them, so the pages are never really opened.
  static const String returnUrl = 'https://example.com/paypal/success';
  static const String cancelUrl = 'https://example.com/paypal/cancel';
}

class PayPalResult {
  final bool success;
  final String? orderId;
  final String? captureId;
  final String? message;

  const PayPalResult.success({required this.orderId, required this.captureId})
      : success = true,
        message = null;

  const PayPalResult.failed(this.message)
      : success = false,
        orderId = null,
        captureId = null;
}

class _PayPalOrder {
  final String id;
  final String approveUrl;

  const _PayPalOrder(this.id, this.approveUrl);
}

class PayPalService {
  /// Runs the whole payment: create order -> buyer approves in a WebView ->
  /// capture the money. Never throws; check [PayPalResult.success].
  static Future<PayPalResult> pay({
    required BuildContext context,
    required double amount,
  }) async {
    final navigator = Navigator.of(context);

    try {
      final token = await _getAccessToken();
      final order = await _createOrder(token, amount);

      final approved = await navigator.push<bool>(
        MaterialPageRoute(
          builder: (_) => PayPalCheckoutScreen(approveUrl: order.approveUrl),
        ),
      );

      if (approved != true) {
        return const PayPalResult.failed(
          'Payment was cancelled. No order was placed.',
        );
      }

      final captureId = await _captureOrder(token, order.id);

      return PayPalResult.success(orderId: order.id, captureId: captureId);
    } catch (e) {
      return PayPalResult.failed(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  static Future<String> _getAccessToken() async {
    final credentials = base64Encode(
      utf8.encode('${PayPalConfig.clientId}:${PayPalConfig.secret}'),
    );

    final response = await http.post(
      Uri.parse('${PayPalConfig.baseUrl}/v1/oauth2/token'),
      headers: {
        'Authorization': 'Basic $credentials',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: 'grant_type=client_credentials',
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Could not connect to PayPal (${response.statusCode}). '
        'Check the sandbox Client ID and Secret in paypal_service.dart.',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['access_token'] as String;
  }

  static Future<_PayPalOrder> _createOrder(String token, double amount) async {
    final response = await http.post(
      Uri.parse('${PayPalConfig.baseUrl}/v2/checkout/orders'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'intent': 'CAPTURE',
        'purchase_units': [
          {
            'description': 'PC Store order',
            'amount': {
              'currency_code': PayPalConfig.currency,
              'value': amount.toStringAsFixed(2),
            },
          },
        ],
        'payment_source': {
          'paypal': {
            'experience_context': {
              'brand_name': 'PC Store',
              'landing_page': 'LOGIN',
              'user_action': 'PAY_NOW',
              'shipping_preference': 'NO_SHIPPING',
              'return_url': PayPalConfig.returnUrl,
              'cancel_url': PayPalConfig.cancelUrl,
            },
          },
        },
      }),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(_errorMessage(response, 'Could not create PayPal order'));
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final links = (data['links'] as List<dynamic>?) ?? <dynamic>[];

    String? approveUrl;
    for (final link in links) {
      final rel = link['rel'];
      if (rel == 'payer-action' || rel == 'approve') {
        approveUrl = link['href'] as String?;
        break;
      }
    }

    if (approveUrl == null) {
      throw Exception('PayPal did not return a payment link.');
    }

    return _PayPalOrder(data['id'] as String, approveUrl);
  }

  static Future<String> _captureOrder(String token, String orderId) async {
    final response = await http.post(
      Uri.parse('${PayPalConfig.baseUrl}/v2/checkout/orders/$orderId/capture'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: '{}',
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(_errorMessage(response, 'PayPal payment failed'));
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    if (data['status'] != 'COMPLETED') {
      throw Exception('Payment was not completed (${data['status']}).');
    }

    try {
      final captures = data['purchase_units'][0]['payments']['captures'];
      return captures[0]['id'] as String;
    } catch (_) {
      return orderId;
    }
  }

  static String _errorMessage(http.Response response, String fallback) {
    try {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final details = data['details'] as List<dynamic>?;
      final issue = (details != null && details.isNotEmpty)
          ? (details[0]['description'] ?? details[0]['issue'])
          : null;

      return '$fallback: ${issue ?? data['message'] ?? response.statusCode}';
    } catch (_) {
      return '$fallback (${response.statusCode}).';
    }
  }
}

/// Opens PayPal's login/approve page. Pops `true` when the buyer approved,
/// `false` / `null` when they cancelled or went back.
class PayPalCheckoutScreen extends StatefulWidget {
  final String approveUrl;

  const PayPalCheckoutScreen({super.key, required this.approveUrl});

  @override
  State<PayPalCheckoutScreen> createState() => _PayPalCheckoutScreenState();
}

class _PayPalCheckoutScreenState extends State<PayPalCheckoutScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _finished = false;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onNavigationRequest: (request) {
            if (request.url.startsWith(PayPalConfig.returnUrl)) {
              _finish(true);
              return NavigationDecision.prevent;
            }

            if (request.url.startsWith(PayPalConfig.cancelUrl)) {
              _finish(false);
              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.approveUrl));
  }

  void _finish(bool approved) {
    if (_finished || !mounted) return;
    _finished = true;
    Navigator.of(context).pop(approved);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PayPal (Sandbox)'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => _finish(false),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_loading)
            const Align(
              alignment: Alignment.topCenter,
              child: LinearProgressIndicator(),
            ),
        ],
      ),
    );
  }
}
