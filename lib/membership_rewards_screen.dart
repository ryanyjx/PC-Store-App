import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'my_vouchers_screen.dart';

class MembershipRewardsScreen extends StatelessWidget {
  const MembershipRewardsScreen({super.key});

  static const Color backgroundColor = Color(0xFF0D1117);
  static const Color cardColor = Color(0xFF1A2230);
  static const Color primaryBlue = Color(0xFF3D7BFF);

  final List<Map<String, dynamic>> rewards = const [
    {
      'name': 'RM5 Discount Voucher',
      'description': 'Get RM5 off your purchase.',
      'points': 500,
      'icon': Icons.local_offer,
    },
    {
      'name': 'RM10 Discount Voucher',
      'description': 'Get RM10 off your purchase.',
      'points': 1000,
      'icon': Icons.confirmation_number,
    },
    {
      'name': 'RM20 Discount Voucher',
      'description': 'Get RM20 off your purchase.',
      'points': 2000,
      'icon': Icons.card_giftcard,
    },
    {
      'name': 'RM50 Discount Voucher',
      'description': 'Get RM50 off your purchase.',
      'points': 5000,
      'icon': Icons.workspace_premium,
    },
  ];

  Future<void> redeemReward(
    BuildContext context,
    Map<String, dynamic> reward,
  ) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final requiredPoints = reward['points'] as int;

    // Ask the customer to confirm before redeeming.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Text(
            'Confirm Redemption',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to redeem ${reward['name']}?',
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Points to be deducted',
                      style: TextStyle(color: Colors.white60),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$requiredPoints Points',
                      style: const TextStyle(
                        color: primaryBlue,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'This redemption cannot be undone.',
                style: TextStyle(
                  color: Colors.orangeAccent,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirm Redeem'),
            ),
          ],
        );
      },
    );

    // Stop if the customer cancels or closes the dialog.
    if (confirmed != true || !context.mounted) return;

    final userRef =
        FirebaseFirestore.instance.collection('users').doc(user.uid);

    final voucherRef = userRef.collection('vouchers').doc();

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final userSnapshot = await transaction.get(userRef);

        if (!userSnapshot.exists) {
          throw Exception('Account not found.');
        }

        final currentPoints =
            (userSnapshot.data()?['points'] as num?)?.toInt() ?? 0;

        if (currentPoints < requiredPoints) {
          throw Exception('You do not have enough points.');
        }

        transaction.update(userRef, {
          'points': currentPoints - requiredPoints,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        transaction.set(voucherRef, {
          'name': reward['name'],
          'discount': reward['points'] == 500
              ? 5
              : reward['points'] == 1000
                  ? 10
                  : reward['points'] == 2000
                      ? 20
                      : 50,
          'pointsUsed': requiredPoints,
          'status': 'Unused',
          'redeemedAt': FieldValue.serverTimestamp(),
        });
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${reward['name']} redeemed successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in to view your rewards.')),
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        title: const Text(
          'Membership Rewards',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load membership points.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: primaryBlue),
            );
          }

          final userData = snapshot.data?.data() ?? {};
          final points = (userData['points'] as num?)?.toInt() ?? 0;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF1749A5),
                      primaryBlue,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.stars,
                      color: Colors.white,
                      size: 36,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'YOUR MEMBERSHIP POINTS',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$points Points',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Earn 1 point for every RM1 spent.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const MyVouchersScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.confirmation_number),
                  label: const Text('View My Vouchers'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3D7BFF),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Redeem Your Points',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              ...rewards.map((reward) {
                final requiredPoints = reward['points'] as int;
                final canRedeem = points >= requiredPoints;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: primaryBlue.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          reward['icon'] as IconData,
                          color: primaryBlue,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              reward['name'] as String,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              reward['description'] as String,
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '$requiredPoints Points',
                              style: const TextStyle(
                                color: primaryBlue,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: canRedeem
                            ? () => redeemReward(context, reward)
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryBlue,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey.shade800,
                          disabledForegroundColor: Colors.white38,
                        ),
                        child: const Text('Redeem'),
                      ),
                    ],
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
