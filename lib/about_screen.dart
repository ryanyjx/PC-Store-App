import 'package:flutter/material.dart';

const Color _bgColor = Color(0xFF0D1117);
const Color _cardColor = Color(0xFF1A2230);
const Color _blue = Color(0xFF3D7BFF);

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Widget _infoTile(IconData icon, String title, String value) {
    return Card(
      color: _cardColor,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: _blue),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          value,
          style: const TextStyle(color: Colors.white70),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        title: const Text('About PC Store'),
        backgroundColor: _bgColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 30),
          const Center(
            child: Icon(
              Icons.computer,
              size: 85,
              color: _blue,
            ),
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'PC STORE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'Your One-Stop PC Components Store',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70),
            ),
          ),
          const SizedBox(height: 35),
          _infoTile(
            Icons.info_outline,
            'Application',
            'PC Store',
          ),
          _infoTile(
            Icons.numbers,
            'Version',
            '1.0.0',
          ),
          _infoTile(
            Icons.shopping_bag_outlined,
            'What We Offer',
            'PC components, online shopping and membership rewards.',
          ),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              '© 2026 PC Store. All rights reserved.',
              textAlign: TextAlign.center,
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
