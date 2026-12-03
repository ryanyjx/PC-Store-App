import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const Color _bgColor = Color(0xFF0D1117);
const Color _cardColor = Color(0xFF1A2230);
const Color _blue = Color(0xFF3D7BFF);

const List<String> _malaysianStates = [
  'Johor',
  'Kedah',
  'Kelantan',
  'Melaka',
  'Negeri Sembilan',
  'Pahang',
  'Penang',
  'Perak',
  'Perlis',
  'Sabah',
  'Sarawak',
  'Selangor',
  'Terengganu',
  'Kuala Lumpur',
  'Labuan',
  'Putrajaya',
];

DocumentReference<Map<String, dynamic>>? orderReference(String orderId) {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) return null;

  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .collection('orders')
      .doc(orderId);
}

String formatOrderDate(dynamic value) {
  if (value is Timestamp) {
    final date = value.toDate();

    String two(int number) => number.toString().padLeft(2, '0');

    return '${two(date.day)}/${two(date.month)}/${date.year}  '
        '${two(date.hour)}:${two(date.minute)}';
  }

  return 'Just now';
}

Color orderStatusColor(String status) {
  switch (status.toLowerCase()) {
    case 'confirmed':
      return _blue;
    case 'shipped':
      return Colors.orangeAccent;
    case 'completed':
      return Colors.green;
    case 'cancelled':
      return Colors.redAccent;
    default:
      return Colors.white54;
  }
}

class OrderStatusChip extends StatelessWidget {
  final String status;

  const OrderStatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final color = orderStatusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Order detail
// ---------------------------------------------------------------------------

class OrderDetailScreen extends StatelessWidget {
  final String orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  Widget _plainScaffold(Widget body) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _bgColor,
        title: const Text(
          'Order Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: body,
    );
  }

  Widget _message(IconData icon, String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: Colors.white24),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemImage(Map<String, dynamic> item) {
    final imageUrl = item['imageUrl']?.toString() ?? '';
    final oldImage = item['image']?.toString() ?? '';

    const fallback = Icon(
      Icons.image_not_supported,
      size: 28,
      color: Colors.white54,
    );

    Widget child = fallback;

    if (imageUrl.isNotEmpty) {
      child = Image.network(
        imageUrl,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    } else if (oldImage.isNotEmpty) {
      child = Image.asset(
        oldImage,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }

    return Container(
      height: 56,
      width: 56,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
      ),
      child: child,
    );
  }

  Widget _itemTile(Map<String, dynamic> item) {
    final price = (item['price'] as num?)?.toDouble() ?? 0;
    final quantity = (item['quantity'] as num?)?.toInt() ?? 0;
    final brand = item['brand']?.toString() ?? '';
    final name = item['name']?.toString() ?? 'Unnamed Product';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          _itemImage(item),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (brand.isNotEmpty)
                  Text(
                    brand,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  'RM ${price.toStringAsFixed(2)} x $quantity',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            'RM ${(price * quantity).toStringAsFixed(2)}',
            style: const TextStyle(
              color: _blue,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white54,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _summaryRow(
    String label,
    String amount, {
    Color color = Colors.white70,
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              color: color,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cancelOrder(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    final orderRef = orderReference(orderId);

    if (user == null || orderRef == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _cardColor,
        title: const Text('Cancel order'),
        content: const Text(
          'Do you want to cancel this order? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep Order'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Cancel Order',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final userRef =
        FirebaseFirestore.instance.collection('users').doc(user.uid);

    try {
      final cancelled = await FirebaseFirestore.instance
          .runTransaction<bool>((transaction) async {
        final orderSnapshot = await transaction.get(orderRef);
        final orderData = orderSnapshot.data();

        if (orderData == null || orderData['status'] != 'Confirmed') {
          return false;
        }

        final userSnapshot = await transaction.get(userRef);

        final currentPoints =
            (userSnapshot.data()?['points'] as num?)?.toInt() ?? 0;
        final pointsEarned = (orderData['pointsEarned'] as num?)?.toInt() ?? 0;

        final newPoints =
            currentPoints - pointsEarned < 0 ? 0 : currentPoints - pointsEarned;

        transaction.update(orderRef, {
          'status': 'Cancelled',
          'cancelledAt': FieldValue.serverTimestamp(),
        });

        transaction.set(
          userRef,
          {
            'points': newPoints,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );

        return true;
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            cancelled
                ? 'Order cancelled.'
                : 'This order can no longer be cancelled.',
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cancel failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final orderRef = orderReference(orderId);

    if (orderRef == null) {
      return _plainScaffold(
        _message(Icons.lock_outline, 'Please log in to view your orders.'),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: orderRef.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _plainScaffold(
            _message(
              Icons.error_outline,
              'Could not load this order.\n${snapshot.error}',
            ),
          );
        }

        if (!snapshot.hasData) {
          return _plainScaffold(
            const Center(child: CircularProgressIndicator(color: _blue)),
          );
        }

        final order = snapshot.data!.data();

        if (order == null) {
          return _plainScaffold(
            _message(Icons.info_outline, 'This order no longer exists.'),
          );
        }

        final status = order['status']?.toString() ?? 'Confirmed';
        final canChange = status == 'Confirmed';

        final total = (order['total'] as num?)?.toDouble() ?? 0;
        final subtotal = (order['subtotal'] as num?)?.toDouble() ?? total;
        final discount = (order['discount'] as num?)?.toDouble() ?? 0;
        final voucherName = order['voucherName']?.toString() ?? '';

        final hasVoucher = discount > 0;

        final pointsEarned = (order['pointsEarned'] as num?)?.toInt() ?? 0;

        final rawItems = (order['items'] as List?) ?? <dynamic>[];
        final items = rawItems
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();

        final address = order['shippingAddress'] is Map
            ? Map<String, dynamic>.from(order['shippingAddress'] as Map)
            : <String, dynamic>{};

        final addressText = address.isEmpty
            ? 'No delivery address saved for this order.'
            : '${address['address'] ?? ''}\n'
                '${address['postalCode'] ?? ''}, ${address['state'] ?? ''}';

        final shortId = orderId.length >= 6
            ? orderId.substring(0, 6).toUpperCase()
            : orderId.toUpperCase();

        return Scaffold(
          backgroundColor: _bgColor,
          appBar: AppBar(
            backgroundColor: _bgColor,
            title: const Text(
              'Order Details',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Order #$shortId',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formatOrderDate(order['createdAt']),
                            style: const TextStyle(color: Colors.white54),
                          ),
                        ],
                      ),
                    ),
                    OrderStatusChip(status: status),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _sectionTitle('ITEMS'),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  children: [
                    for (final item in items) _itemTile(item),
                    const Divider(color: Colors.white12),

                    // Order price breakdown
                    _summaryRow(
                      'Subtotal',
                      'RM ${subtotal.toStringAsFixed(2)}',
                    ),

                    if (hasVoucher) ...[
                      _summaryRow(
                        voucherName.isNotEmpty
                            ? 'Voucher: $voucherName'
                            : 'Voucher Discount',
                        '- RM ${discount.toStringAsFixed(2)}',
                        color: Colors.greenAccent,
                      ),
                    ],

                    const Divider(color: Colors.white12),

                    _summaryRow(
                      'Total Paid',
                      'RM ${total.toStringAsFixed(2)}',
                      color: _blue,
                      bold: true,
                    ),

                    const Divider(color: Colors.white12),

                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Points earned',
                            style: TextStyle(color: Colors.white54),
                          ),
                          Text(
                            '$pointsEarned',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _sectionTitle('DELIVERY ADDRESS'),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _cardColor,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(addressText, style: const TextStyle(height: 1.4)),
                    if (canChange) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => EditOrderAddressScreen(
                                orderId: orderId,
                                currentAddress: address,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit Address'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              if (canChange)
                SizedBox(
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: () => _cancelOrder(context),
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text(
                      'Cancel Order',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                )
              else
                Text(
                  status == 'Cancelled'
                      ? 'This order has been cancelled.'
                      : 'This order can no longer be changed.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white54),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Update order address
// ---------------------------------------------------------------------------

class EditOrderAddressScreen extends StatefulWidget {
  final String orderId;
  final Map<String, dynamic> currentAddress;

  const EditOrderAddressScreen({
    super.key,
    required this.orderId,
    required this.currentAddress,
  });

  @override
  State<EditOrderAddressScreen> createState() => _EditOrderAddressScreenState();
}

class _EditOrderAddressScreenState extends State<EditOrderAddressScreen> {
  late final TextEditingController addressController;
  late final TextEditingController postalCodeController;

  String? selectedState;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();

    addressController = TextEditingController(
      text: widget.currentAddress['address']?.toString() ?? '',
    );
    postalCodeController = TextEditingController(
      text: widget.currentAddress['postalCode']?.toString() ?? '',
    );

    final savedState = widget.currentAddress['state']?.toString();

    if (_malaysianStates.contains(savedState)) {
      selectedState = savedState;
    }
  }

  @override
  void dispose() {
    addressController.dispose();
    postalCodeController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> saveAddress() async {
    final address = addressController.text.trim();
    final postalCode = postalCodeController.text.trim();

    if (address.isEmpty || postalCode.isEmpty || selectedState == null) {
      _showMessage('Please complete all address fields.');
      return;
    }

    if (!RegExp(r'^\d{5}$').hasMatch(postalCode)) {
      _showMessage('Please enter a valid 5-digit postal code.');
      return;
    }

    final orderRef = orderReference(widget.orderId);

    if (orderRef == null) return;

    setState(() {
      isSaving = true;
    });

    try {
      final updated = await FirebaseFirestore.instance
          .runTransaction<bool>((transaction) async {
        final snapshot = await transaction.get(orderRef);

        if (snapshot.data()?['status'] != 'Confirmed') {
          return false;
        }

        transaction.update(orderRef, {
          'shippingAddress': {
            'address': address,
            'postalCode': postalCode,
            'state': selectedState,
          },
          'addressUpdatedAt': FieldValue.serverTimestamp(),
        });

        return true;
      });

      if (!mounted) return;

      _showMessage(
        updated
            ? 'Delivery address updated.'
            : 'This order can no longer be changed.',
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      _showMessage('Failed to update address: $e');
    }
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      prefixIcon: Icon(icon, color: Colors.white54),
      filled: true,
      fillColor: _cardColor,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.white24),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _blue),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _bgColor,
        title: const Text(
          'Edit Delivery Address',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'This changes the delivery address of this order only.',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: addressController,
            maxLines: 3,
            style: const TextStyle(color: Colors.white),
            decoration: _decoration(
              'Full Address',
              Icons.location_on_outlined,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: postalCodeController,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: Colors.white),
            decoration: _decoration(
              'Postal Code',
              Icons.markunread_mailbox_outlined,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: selectedState,
            dropdownColor: _cardColor,
            style: const TextStyle(color: Colors.white),
            decoration: _decoration(
              'State / Federal Territory',
              Icons.map_outlined,
            ),
            hint: const Text(
              'Select your state',
              style: TextStyle(color: Colors.white54),
            ),
            items: _malaysianStates.map((state) {
              return DropdownMenuItem(
                value: state,
                child: Text(state),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                selectedState = value;
              });
            },
          ),
          const SizedBox(height: 30),
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: isSaving ? null : saveAddress,
              icon: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                isSaving ? 'Saving...' : 'Save Address',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
