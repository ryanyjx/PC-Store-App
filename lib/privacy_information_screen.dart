import 'package:flutter/material.dart';

const Color _bgColor = Color(0xFF0D1117);
const Color _cardColor = Color(0xFF1A2230);
const Color _blue = Color(0xFF3D7BFF);

class PrivacyInformationScreen extends StatelessWidget {
  const PrivacyInformationScreen({super.key});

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
        title: const Text('Privacy Information'),
        backgroundColor: _bgColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Icon(
            Icons.privacy_tip_outlined,
            color: _blue,
            size: 55,
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'Your Privacy Matters',
              style: TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'PC Store respects your privacy. This page explains '
            'the information used when you access our shopping app.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white70,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          _buildSection(
            '1. Account Information',
            'We store account details such as your name and email '
                'address to manage your PC Store account and provide '
                'shopping services.',
          ),
          _buildSection(
            '2. Delivery Information',
            'Your delivery address, postal code and state are used '
                'to process and deliver your orders.',
          ),
          _buildSection(
            '3. Order Information',
            'We keep records of your purchases, order history, '
                'payment status and membership points to manage your '
                'shopping activities.',
          ),
          _buildSection(
            '4. Payment Information',
            'Payments are processed through PayPal. PC Store stores '
                'payment references and transaction status for order '
                'records. Do not share your PayPal password with anyone.',
          ),
          _buildSection(
            '5. Information Security',
            'PC Store uses Firebase services to manage account and '
                'shopping data. Access to certain administrative '
                'information is restricted to authorized staff.',
          ),
          _buildSection(
            '6. Your Choices',
            'You can update your account details and delivery '
                'information through your Profile page. You can also '
                'manage your promotional notification preference in Settings.',
          ),
          _buildSection(
            '7. Contact',
            'For questions about privacy or your account information, '
                'please contact the PC Store administrator.',
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'PC Store • Privacy Information',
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
