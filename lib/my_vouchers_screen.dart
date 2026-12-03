import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MyVouchersScreen extends StatelessWidget {
  const MyVouchersScreen({super.key});

  static const Color backgroundColor = Color(0xFF0D1117);
  static const Color cardColor = Color(0xFF1A2230);
  static const Color blueColor = Color(0xFF3D7BFF);

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        backgroundColor: backgroundColor,
        body: Center(
          child: Text(
            'Please log in to view your vouchers.',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('My Vouchers'),
        backgroundColor: backgroundColor,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('vouchers')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Unable to load vouchers.',
                style: TextStyle(color: Colors.red),
              ),
            );
          }

          final vouchers = snapshot.data?.docs ?? [];

          if (vouchers.isEmpty) {
            return const Center(
              child: Text(
                'You haven\'t redeemed any vouchers yet.',
                style: TextStyle(color: Colors.white70),
              ),
            );
          }

          // Unused vouchers first, then Used vouchers.
          // Within each group, newest redemption appears first.
          vouchers.sort((a, b) {
            final statusA = a.data()['status'] ?? 'Unused';
            final statusB = b.data()['status'] ?? 'Unused';

            if (statusA != statusB) {
              if (statusA == 'Unused') return -1;
              if (statusB == 'Unused') return 1;
            }

            final dateA = a.data()['redeemedAt'];
            final dateB = b.data()['redeemedAt'];

            final timeA = dateA is Timestamp ? dateA.toDate() : DateTime(2000);

            final timeB = dateB is Timestamp ? dateB.toDate() : DateTime(2000);

            return timeB.compareTo(timeA);
          });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: vouchers.length,
            itemBuilder: (context, index) {
              final doc = vouchers[index];
              final voucher = doc.data();
              final redeemedAt = voucher['redeemedAt'];

              final date = redeemedAt is Timestamp ? redeemedAt.toDate() : null;

              final dateText = date == null
                  ? 'Date unavailable'
                  : '${date.day.toString().padLeft(2, '0')}/'
                      '${date.month.toString().padLeft(2, '0')}/'
                      '${date.year}';

              final status = voucher['status'] ?? 'Unused';

              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.confirmation_number,
                          color: blueColor,
                          size: 28,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            voucher['name'] ?? 'Discount Voucher',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          status,
                          style: TextStyle(
                            color: status == 'Unused'
                                ? Colors.greenAccent
                                : Colors.grey,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Voucher Code: ${doc.id.toUpperCase()}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Points Used: ${voucher['pointsUsed'] ?? 0}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Redeemed On: $dateText',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
