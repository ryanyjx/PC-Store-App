import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AccountDetailsScreen extends StatefulWidget {
  const AccountDetailsScreen({super.key});

  @override
  State<AccountDetailsScreen> createState() => _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends State<AccountDetailsScreen> {
  final Color blue = const Color(0xFF3D7BFF);
  final Color cardColor = const Color(0xFF1A2230);

  final user = FirebaseAuth.instance.currentUser;

  Widget accountField({
    required String label,
    required String value,
    required IconData icon,
    bool editable = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(icon, color: blue, size: 21),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                  ),
                ),
              ),
              if (editable)
                IconButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('$label editing will be added next.'),
                      ),
                    );
                  },
                  icon: Icon(
                    Icons.edit_outlined,
                    color: blue,
                    size: 20,
                  ),
                ),
            ],
          ),
          const Divider(color: Colors.white12),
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
          'Account Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFF263A59),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Personal Information',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 25),
                  accountField(
                    label: 'Full Name',
                    value: user?.displayName?.isNotEmpty == true
                        ? user!.displayName!
                        : 'Not provided',
                    icon: Icons.person_outline,
                    editable: true,
                  ),
                  accountField(
                    label: 'Email Address',
                    value: user?.email ?? 'No email available',
                    icon: Icons.email_outlined,
                    editable: true,
                  ),
                  accountField(
                    label: 'Phone Number',
                    value: user?.phoneNumber ?? 'Not provided',
                    icon: Icons.phone_outlined,
                    editable: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFF263A59),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Security',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Icon(
                        Icons.lock_outline,
                        color: blue,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Password',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Password changing will be added next.',
                              ),
                            ),
                          );
                        },
                        child: Text(
                          'Change',
                          style: TextStyle(color: blue),
                        ),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white12),
                  Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: blue,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Email Verification',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Text(
                        user?.emailVerified == true
                            ? 'Verified'
                            : 'Not Verified',
                        style: TextStyle(
                          color: user?.emailVerified == true
                              ? Colors.greenAccent
                              : Colors.orangeAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
