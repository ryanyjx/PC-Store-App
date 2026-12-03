import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

typedef OrderEntry = Map<String, dynamic>;

class StaffOrdersScreen extends StatefulWidget {
  const StaffOrdersScreen({super.key});

  @override
  State<StaffOrdersScreen> createState() => _StaffOrdersScreenState();
}
class _StaffOrdersScreenState extends State<StaffOrdersScreen> {
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  String selectedStatusFilter = 'All';
  int _refreshTick = 0;

  final List<String> statusOptions = [
    'All',
    'Confirmed',
    'Shipped',
    'Completed',
    'Cancelled',
  ];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return const Color(0xFF3D7BFF);
      case 'shipped':
        return Colors.orangeAccent;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.redAccent;
      default:
        return Colors.white70;
    }
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp is Timestamp) {
      final dt = timestamp.toDate().toLocal();
      final day = dt.day.toString().padLeft(2, '0');
      final month = dt.month.toString().padLeft(2, '0');
      final year = dt.year;
      final hour = dt.hour.toString().padLeft(2, '0');
      final min = dt.minute.toString().padLeft(2, '0');
      return '$day/$month/$year $hour:$min';
    }
    return 'Unknown date';
  }

  Future<void> _updateOrderStatus({
    required String userId,
    required String orderId,
    required String currentStatus,
    required String newStatus,
    required int pointsEarned,
  }) async {
    if (currentStatus == newStatus) return;

    try {
      final firestore = FirebaseFirestore.instance;
      final userRef = firestore.collection('users').doc(userId);
      final orderRef = userRef.collection('orders').doc(orderId);

      await firestore.runTransaction((transaction) async {
        // 1. ALL READS FIRST
        final orderSnap = await transaction.get(orderRef);
        if (!orderSnap.exists) {
          throw Exception('Order not found.');
        }

        final shouldDeductPoints = newStatus == 'Cancelled' &&
            currentStatus != 'Cancelled' &&
            pointsEarned > 0;

        DocumentSnapshot? userSnap;
        if (shouldDeductPoints) {
          userSnap = await transaction.get(userRef);
        }

        // 2. ALL WRITES AFTER READS
        transaction.update(orderRef, {
          'status': newStatus,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Deduct earned loyalty points if staff cancels an active order
        if (shouldDeductPoints && userSnap?.exists == true) {
          final userData = userSnap?.data() as Map<String, dynamic>?;
          final currentPoints = (userData?['points'] as num?)?.toInt() ?? 0;
          final rawPoints = currentPoints - pointsEarned;
          final updatedPoints = rawPoints.clamp(0, 999999999);
          transaction.update(userRef, {'points': updatedPoints});
        }
      });

      if (!mounted) return;

      // Immediately re-fetch orders so the badge updates right away
      setState(() {
        _refreshTick++;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order status updated to $newStatus')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update order: $e')),
      );
    }
  }

  void _openOrderDetailsDialog(OrderEntry entry) {
    final String orderId = entry['orderId'];
    final String userId = entry['userId'];
    final String customerName = entry['customerName'];
    final String customerEmail = entry['customerEmail'];
    final Map<String, dynamic> order = entry['order'];

    String selectedStatus = (order['status'] ?? 'Confirmed').toString();
    final List<dynamic> items = (order['items'] as List<dynamic>?) ?? [];
    final double total = (order['total'] as num?)?.toDouble() ?? 0.0;
    final int pointsEarned = (order['pointsEarned'] as num?)?.toInt() ?? 0;
    final String address = _extractAddress(order);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF1A2230),
              title: Text(
                'Order #${orderId.substring(0, orderId.length > 8 ? 8 : orderId.length).toUpperCase()}',
                style: const TextStyle(color: Colors.white),
              ),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 420,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _infoRow('Customer', customerName),
                      _infoRow('Email', customerEmail),
                      _infoRow('Date', _formatDate(order['createdAt'])),
                      _infoRow('Delivery Address', address),
                      const Divider(color: Colors.white24, height: 24),
                      const Text(
                        'Items Ordered',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...items.map((item) {
                        final map = item as Map<String, dynamic>;
                        final name = map['name']?.toString() ?? 'Item';
                        final qty = (map['quantity'] as num?)?.toInt() ?? 1;
                        final price = (map['price'] as num?)?.toDouble() ?? 0.0;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '$name (x$qty)',
                                  style: const TextStyle(color: Colors.white70),
                                ),
                              ),
                              Text(
                                'RM ${(price * qty).toStringAsFixed(2)}',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                        );
                      }),
                      const Divider(color: Colors.white24, height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Amount',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'RM ${total.toStringAsFixed(2)}',
                            style: const TextStyle(
                              color: Color(0xFF3D7BFF),
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Update Order Status',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: ['Confirmed', 'Shipped', 'Completed', 'Cancelled']
                            .contains(selectedStatus)
                            ? selectedStatus
                            : 'Confirmed',
                        dropdownColor: const Color(0xFF0D1117),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: const Color(0xFF0D1117),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Confirmed',
                            child: Text('Confirmed'),
                          ),
                          DropdownMenuItem(
                            value: 'Shipped',
                            child: Text('Shipped'),
                          ),
                          DropdownMenuItem(
                            value: 'Completed',
                            child: Text('Completed'),
                          ),
                          DropdownMenuItem(
                            value: 'Cancelled',
                            child: Text('Cancelled'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() {
                              selectedStatus = val;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Close'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3D7BFF),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final oldStatus =
                    (order['status'] ?? 'Confirmed').toString();
                    Navigator.pop(dialogContext);
                    await _updateOrderStatus(
                      userId: userId,
                      orderId: orderId,
                      currentStatus: oldStatus,
                      newStatus: selectedStatus,
                      pointsEarned: pointsEarned,
                    );
                  },
                  child: const Text('Update Status'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _extractAddress(Map<String, dynamic> order) {
    final addr = order['deliveryAddress'];
    if (addr is Map<String, dynamic>) {
      final line = addr['address'] ?? addr['street'] ?? '';
      final postcode = addr['postalCode'] ?? addr['postcode'] ?? '';
      final state = addr['state'] ?? '';
      return [line, postcode, state]
          .where((e) => e.toString().trim().isNotEmpty)
          .join(', ');
    }
    if (addr is String && addr.trim().isNotEmpty) {
      return addr;
    }
    return 'No delivery address recorded';
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(
                color: Colors.white54,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, usersSnapshot) {
        if (usersSnapshot.connectionState == ConnectionState.waiting &&
            !usersSnapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF3D7BFF)),
          );
        }

        if (usersSnapshot.hasError) {
          return Center(
            child: Text(
              'Unable to load customer orders: ${usersSnapshot.error}',
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          );
        }

        final userDocs = usersSnapshot.data?.docs ?? [];

        return FutureBuilder<List<OrderEntry>>(
          key: ValueKey('orders_$_refreshTick'),
          future: _fetchAllOrders(userDocs),
          builder: (context, ordersSnapshot) {
            if (ordersSnapshot.connectionState == ConnectionState.waiting &&
                !ordersSnapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xFF3D7BFF)),
              );
            }

            if (ordersSnapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Unable to load orders: ${ordersSnapshot.error}',
                    style: const TextStyle(color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            final allOrders = ordersSnapshot.data ?? [];

            final filteredOrders = allOrders.where((entry) {
              final order = entry['order'] as Map<String, dynamic>;
              final status = (order['status'] ?? 'Confirmed').toString();
              final orderId = entry['orderId'].toString().toLowerCase();
              final name = entry['customerName'].toString().toLowerCase();
              final email = entry['customerEmail'].toString().toLowerCase();
              final query = searchQuery.toLowerCase();

              final matchesStatus = selectedStatusFilter == 'All' ||
                  status.toLowerCase() == selectedStatusFilter.toLowerCase();

              final matchesQuery = query.isEmpty ||
                  orderId.contains(query) ||
                  name.contains(query) ||
                  email.contains(query);

              return matchesStatus && matchesQuery;
            }).toList();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Column(
                    children: [
                      TextField(
                        controller: searchController,
                        onChanged: (value) {
                          setState(() {
                            searchQuery = value.trim();
                          });
                        },
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Search by Order ID, customer, or email...',
                          hintStyle: const TextStyle(color: Colors.white54),
                          prefixIcon:
                          const Icon(Icons.search, color: Colors.white54),
                          suffixIcon: searchQuery.isEmpty
                              ? null
                              : IconButton(
                            icon: const Icon(Icons.clear,
                                color: Colors.white54),
                            onPressed: () {
                              searchController.clear();
                              setState(() {
                                searchQuery = '';
                              });
                            },
                          ),
                          filled: true,
                          fillColor: const Color(0xFF1A2230),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: statusOptions.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final status = statusOptions[index];
                            final isSelected = selectedStatusFilter == status;
                            return ChoiceChip(
                              label: Text(status),
                              selected: isSelected,
                              selectedColor: const Color(0xFF3D7BFF),
                              backgroundColor: const Color(0xFF1A2230),
                              labelStyle: TextStyle(
                                color:
                                isSelected ? Colors.white : Colors.white70,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              onSelected: (_) {
                                setState(() {
                                  selectedStatusFilter = status;
                                });
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filteredOrders.isEmpty
                      ? const Center(
                    child: Text(
                      'No customer orders found.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  )
                      : RefreshIndicator(
                    onRefresh: () async {
                      setState(() {
                        _refreshTick++;
                      });
                    },
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: filteredOrders.length,
                      itemBuilder: (context, index) {
                        final entry = filteredOrders[index];
                        final order =
                        entry['order'] as Map<String, dynamic>;
                        final String orderId = entry['orderId'];
                        final String status =
                        (order['status'] ?? 'Confirmed').toString();
                        final double total =
                            (order['total'] as num?)?.toDouble() ?? 0.0;
                        final List<dynamic> items =
                            (order['items'] as List<dynamic>?) ?? [];

                        return Card(
                          color: const Color(0xFF1A2230),
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _openOrderDetailsDialog(entry),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Order #${orderId.substring(0, orderId.length > 8 ? 8 : orderId.length).toUpperCase()}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                      Container(
                                        padding:
                                        const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _statusColor(status)
                                              .withOpacity(0.18),
                                          borderRadius:
                                          BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          status,
                                          style: TextStyle(
                                            color: _statusColor(status),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${entry['customerName']} (${entry['customerEmail']})',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _formatDate(order['createdAt']),
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const Divider(
                                      color: Colors.white24, height: 18),
                                  Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${items.length} item(s) • RM ${total.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          color: Color(0xFF3D7BFF),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const Row(
                                        children: [
                                          Text(
                                            'Manage',
                                            style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12,
                                            ),
                                          ),
                                          Icon(
                                            Icons.chevron_right,
                                            color: Colors.white70,
                                            size: 18,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<List<OrderEntry>> _fetchAllOrders(
      List<QueryDocumentSnapshot> userDocs,
      ) async {
    final List<OrderEntry> results = [];

    for (final userDoc in userDocs) {
      final userData = userDoc.data() as Map<String, dynamic>;
      if (userData['isDeleted'] == true) continue;

      final ordersSnap = await FirebaseFirestore.instance
          .collection('users')
          .doc(userDoc.id)
          .collection('orders')
          .get();

      for (final orderDoc in ordersSnap.docs) {
        results.add({
          'userId': userDoc.id,
          'customerName':
          userData['fullName']?.toString() ?? 'Unknown Customer',
          'customerEmail': userData['email']?.toString() ?? 'No email',
          'orderId': orderDoc.id,
          'order': orderDoc.data(),
        });
      }
    }

    results.sort((a, b) {
      final aTime = (a['order'] as Map<String, dynamic>)['createdAt'];
      final bTime = (b['order'] as Map<String, dynamic>)['createdAt'];
      if (aTime is Timestamp && bTime is Timestamp) {
        return bTime.compareTo(aTime);
      }
      return 0;
    });

    return results;
  }
}