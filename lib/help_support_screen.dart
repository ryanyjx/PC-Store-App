import 'package:flutter/material.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  static const Color blue = Color(0xFF3D7BFF);
  static const Color cardColor = Color(0xFF1A2230);

  Widget faq(String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ExpansionTile(
        iconColor: blue,
        collapsedIconColor: Colors.white54,
        title: Text(
          question,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(
            answer,
            style: const TextStyle(
              color: Colors.white70,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D1117),
        title: const Text(
          'Help & Support',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(
            Icons.support_agent,
            color: blue,
            size: 65,
          ),
          const SizedBox(height: 12),
          const Text(
            'How can we help you?',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Find answers to common questions about PC Store.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54),
          ),
          const SizedBox(height: 30),
          const Text(
            'FREQUENTLY ASKED QUESTIONS',
            style: TextStyle(
              color: Colors.white54,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 14),
          faq(
            'How do I place an order?',
            'Browse the Products page, select the items you want, '
                'add them to your cart and proceed to checkout. '
                'You will need to provide a delivery address and complete payment.',
          ),
          faq(
            'What payment method is available?',
            'PC Store currently supports PayPal checkout.',
          ),
          faq(
            'Where can I view my orders?',
            'Open the History tab at the bottom of the app to view '
                'your previous orders and their statuses.',
          ),
          faq(
            'How do I earn membership points?',
            'You earn membership points when you successfully '
                'complete a purchase. Your points are based on the '
                'purchase total.',
          ),
          faq(
            'How do I redeem my membership points?',
            'Open My Profile, select Membership Points & Rewards, '
                'and choose an available voucher to redeem.',
          ),
          faq(
            'How do I change my delivery address?',
            'Open My Profile, select My Address, and update your '
                'delivery address details.',
          ),
          faq(
            'What should I do if my payment succeeds but my order '
                'does not appear?',
            'Do not immediately make another payment. Check your '
                'payment transaction and contact the store administrator '
                'for assistance.',
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Column(
              children: [
                Icon(Icons.contact_support, color: blue, size: 32),
                SizedBox(height: 10),
                Text(
                  'Still need help?',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Please contact the PC Store administrator '
                  'for further assistance at'
                  'ryanyap07@gmail.com',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white54,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
