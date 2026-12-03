import 'package:flutter/material.dart';

const Color _bgColor = Color(0xFF0D1117);
const Color _cardColor = Color(0xFF1A2230);
const Color _blue = Color(0xFF3D7BFF);

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  Widget _buildSection(String title, String content) {
    return Card(
      color: _cardColor,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: _blue,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              content,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        title: const Text('Terms & Conditions'),
        backgroundColor: _bgColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Icon(
            Icons.description_outlined,
            color: _blue,
            size: 55,
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'PC Store Terms & Conditions',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Please read these terms before using PC Store.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 24),
          _buildSection(
            '1. Account Responsibility',
            'Customers are responsible for maintaining the security '
                'of their accounts and providing accurate account information.',
          ),
          _buildSection(
            '2. Product Information',
            'Product prices, descriptions, images and stock availability '
                'are displayed for reference and may change. Orders are '
                'subject to available stock.',
          ),
          _buildSection(
            '3. Orders and Payments',
            'Customers must review their cart and order details before '
                'confirming a purchase. Payments are processed through '
                'the available PayPal payment service.',
          ),
          _buildSection(
            '4. Delivery',
            'Customers must provide a complete and accurate delivery '
                'address. Incorrect address information may affect delivery.',
          ),
          _buildSection(
            '5. Membership Rewards',
            'Membership points are awarded according to the PC Store '
                'rewards system. Points may be redeemed for eligible '
                'vouchers subject to their requirements.',
          ),
          _buildSection(
            '6. Returns and Refunds',
            'Customers should contact the PC Store administrator '
                'for assistance with damaged, incorrect or problematic orders. '
                'Refunds and returns are subject to store review and policy.',
          ),
          _buildSection(
            '7. Account Restrictions',
            'PC Store administrators may restrict or disable accounts '
                'that violate store rules or misuse the application.',
          ),
          _buildSection(
            '8. Changes to These Terms',
            'PC Store may update these terms when necessary. '
                'Customers should review this page for the latest version.',
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'PC Store • Terms & Conditions',
              style: TextStyle(
                color: Colors.white38,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
