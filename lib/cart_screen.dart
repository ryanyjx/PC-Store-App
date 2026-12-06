import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

const Color _bgColor = Color(0xFF0D1117);
const Color _cardColor = Color(0xFF1A2230);
const Color _blue = Color(0xFF3D7BFF);
const Color _green = Color(0xFF65D6A0);

class CartScreen extends StatefulWidget {
  final List<Map<String, dynamic>> cartItems;
  final Future<void> Function({
    required double discount,
    String? voucherId,
  }) onCheckout;

  const CartScreen({
    super.key,
    required this.cartItems,
    required this.onCheckout,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _checkingOut = false;

  String? _selectedVoucherId;
  double _selectedDiscount = 0;
  String? _selectedVoucherName;

  double get cartTotal {
    double total = 0;

    for (final item in widget.cartItems) {
      final product = item['product'] as Map<String, dynamic>;
      final quantity = (item['quantity'] as num).toInt();
      final price = (product['price'] as num?)?.toDouble() ?? 0;

      total += price * quantity;
    }

    return total;
  }

  double get finalTotal {
    return (cartTotal - _selectedDiscount).clamp(0, cartTotal).toDouble();
  }

  CollectionReference<Map<String, dynamic>> get _voucherCollection {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('vouchers');
  }

  void _selectVoucher({
    required String voucherId,
    required String name,
    required double discount,
  }) {
    setState(() {
      _selectedVoucherId = voucherId;
      _selectedVoucherName = name;
      _selectedDiscount = discount;
    });
  }

  void _removeVoucher() {
    setState(() {
      _selectedVoucherId = null;
      _selectedVoucherName = null;
      _selectedDiscount = 0;
    });
  }

  Future<void> _confirmRemoveItem(int index, String productName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _cardColor,
        title: const Text(
          'Remove Item',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Remove "$productName" from your cart?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Remove',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() {
      widget.cartItems.removeAt(index);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('"$productName" removed from cart.')),
    );
  }

  Widget buildProductImage(Map<String, dynamic> product) {
    final imageUrl = product['imageUrl']?.toString() ?? '';
    final oldImage = product['image']?.toString() ?? '';

    if (imageUrl.isNotEmpty) {
      return Image.network(
        imageUrl,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return const Icon(
            Icons.image_not_supported,
            color: Colors.white54,
            size: 35,
          );
        },
      );
    }

    if (oldImage.isNotEmpty) {
      return Image.asset(
        oldImage,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return const Icon(
            Icons.image_not_supported,
            color: Colors.white54,
            size: 35,
          );
        },
      );
    }

    return const Icon(
      Icons.image_not_supported,
      color: Colors.white54,
      size: 35,
    );
  }

  Widget _buildVoucherSection() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream:
          _voucherCollection.where('status', isEqualTo: 'Unused').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text(
            'Unable to load vouchers.',
            style: TextStyle(color: Colors.redAccent),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 70,
            child: Center(
              child: CircularProgressIndicator(color: _blue),
            ),
          );
        }

        final vouchers = snapshot.data?.docs ?? [];

        // Clear the selection if the selected voucher is no longer available.
        if (_selectedVoucherId != null &&
            !vouchers.any((doc) => doc.id == _selectedVoucherId)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _selectedVoucherId != null) {
              _removeVoucher();
            }
          });
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF263F70),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.local_offer_outlined,
                      color: _blue,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Membership Voucher',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Save more with your reward points',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${vouchers.length} available',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_selectedVoucherId != null &&
                  vouchers.any((doc) => doc.id == _selectedVoucherId))
                _buildSelectedVoucher()
              else
                _buildChooseVoucher(vouchers.length),
            ],
          ),
        );
      },
    );
  }

  Widget _buildChooseVoucher(int voucherCount) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: _checkingOut || voucherCount == 0 ? null : _showVoucherSheet,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF222D3D),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.confirmation_number_outlined,
              color: _blue,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    voucherCount == 0
                        ? 'No vouchers available'
                        : 'Choose a voucher',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    voucherCount == 0
                        ? 'Redeem one using your membership points'
                        : 'Tap to view your claimed vouchers',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            if (voucherCount > 0)
              const Icon(
                Icons.arrow_forward_ios,
                size: 15,
                color: Colors.white54,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedVoucher() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF17352F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _green.withOpacity(0.45),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle,
                color: _green,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Voucher applied',
                  style: TextStyle(
                    color: _green,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              TextButton(
                onPressed: _checkingOut ? null : _showVoucherSheet,
                child: const Text(
                  'Change',
                  style: TextStyle(color: _green),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.local_offer,
                color: _green,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedVoucherName ?? 'Membership Voucher',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Discount applied to your order',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '-RM ${_selectedDiscount.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: _green,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _checkingOut ? null : _removeVoucher,
              style: TextButton.styleFrom(
                foregroundColor: Colors.white60,
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('Remove voucher'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showVoucherSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _cardColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _voucherCollection
                .where('status', isEqualTo: 'Unused')
                .snapshots(),
            builder: (context, snapshot) {
              final vouchers = snapshot.data?.docs ?? [];

              return Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  MediaQuery.of(context).viewInsets.bottom + 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Choose a Voucher',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Select one voucher to apply to your order.',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(color: _blue),
                        ),
                      )
                    else if (snapshot.hasError)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Unable to load vouchers.',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      )
                    else if (vouchers.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(
                          child: Text(
                            'No unused vouchers available.',
                            style: TextStyle(color: Colors.white54),
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: vouchers.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final doc = vouchers[index];
                            final voucher = doc.data();

                            final name =
                                voucher['name']?.toString() ?? 'Voucher';
                            final discount =
                                (voucher['discount'] as num?)?.toDouble() ?? 0;
                            final points =
                                (voucher['pointsUsed'] as num?)?.toInt() ?? 0;

                            final selected = _selectedVoucherId == doc.id;

                            return InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                _selectVoucher(
                                  voucherId: doc.id,
                                  name: name,
                                  discount: discount,
                                );

                                Navigator.pop(sheetContext);
                              },
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? const Color(0xFF263F70)
                                      : const Color(0xFF222D3D),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selected ? _blue : Colors.white12,
                                    width: selected ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF17352F),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.local_offer,
                                        color: _green,
                                        size: 25,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '$points points redeemed',
                                            style: const TextStyle(
                                              color: Colors.white54,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          'RM ${discount.toStringAsFixed(0)}',
                                          style: const TextStyle(
                                            color: _green,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 17,
                                          ),
                                        ),
                                        const Text(
                                          'OFF',
                                          style: TextStyle(
                                            color: Colors.white54,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      selected
                                          ? Icons.check_circle
                                          : Icons.circle_outlined,
                                      color: selected ? _blue : Colors.white38,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () => Navigator.pop(sheetContext),
                        child: const Text(
                          'Close',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _bgColor,
        title: const Text(
          'My Cart',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: widget.cartItems.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 80,
                    color: Colors.white38,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Your cart is empty',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Add some products to get started.',
                    style: TextStyle(color: Colors.white54),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      ...List.generate(widget.cartItems.length, (index) {
                        final item = widget.cartItems[index];
                        final product = item['product'] as Map<String, dynamic>;
                        final quantity = (item['quantity'] as num).toInt();
                        final stock = (product['stock'] as num?)?.toInt() ?? 0;
                        final price =
                            (product['price'] as num?)?.toDouble() ?? 0;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _cardColor,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 90,
                                height: 90,
                                child: buildProductImage(product),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      product['brand']?.toString() ??
                                          'Unknown Brand',
                                      style: const TextStyle(
                                        color: Colors.white54,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      product['name']?.toString() ??
                                          'Unnamed Product',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'RM ${price.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        color: _blue,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        IconButton(
                                          onPressed:
                                              _checkingOut || quantity <= 1
                                                  ? null
                                                  : () {
                                                      setState(() {
                                                        item['quantity'] =
                                                            quantity - 1;
                                                      });
                                                    },
                                          icon: const Icon(Icons.remove),
                                          iconSize: 18,
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        Text(
                                          '$quantity',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        IconButton(
                                          onPressed:
                                              _checkingOut || quantity >= stock
                                                  ? null
                                                  : () {
                                                      setState(() {
                                                        item['quantity'] =
                                                            quantity + 1;
                                                      });
                                                    },
                                          icon: const Icon(Icons.add),
                                          iconSize: 18,
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          onPressed: _checkingOut
                                              ? null
                                              : () => _confirmRemoveItem(
                                            index,
                                            product['name']
                                                ?.toString() ??
                                                'this product',
                                          ),
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: Colors.redAccent,
                                          ),
                                          tooltip: 'Remove from cart',
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      _buildVoucherSection(),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: _cardColor,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Subtotal',
                            style: TextStyle(color: Colors.white70),
                          ),
                          Text('RM ${cartTotal.toStringAsFixed(2)}'),
                        ],
                      ),
                      if (_selectedVoucherId != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Voucher Discount',
                              style: TextStyle(color: _green),
                            ),
                            Text(
                              '- RM ${_selectedDiscount.clamp(0, cartTotal).toStringAsFixed(2)}',
                              style: const TextStyle(color: _green),
                            ),
                          ],
                        ),
                      ],
                      const Divider(height: 24, color: Colors.white24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'RM ${finalTotal.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: _blue,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _checkingOut
                              ? null
                              : () async {
                                  setState(() {
                                    _checkingOut = true;
                                  });

                                  try {
                                    await widget.onCheckout(
                                      discount: _selectedDiscount
                                          .clamp(0, cartTotal)
                                          .toDouble(),
                                      voucherId: _selectedVoucherId,
                                    );
                                  } finally {
                                    if (mounted) {
                                      setState(() {
                                        _checkingOut = false;
                                      });
                                    }
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _blue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              vertical: 16,
                            ),
                          ),
                          child: _checkingOut
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Checkout',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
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
