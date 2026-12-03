import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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

  double get cartTotal {
    double total = 0;

    for (final item in widget.cartItems) {
      final product = item['product'] as Map<String, dynamic>;
      final quantity = (item['quantity'] as num).toInt();

      total += ((product['price'] as num?)?.toDouble() ?? 0) * quantity;
    }

    return total;
  }

  double get finalTotal {
    return (cartTotal - _selectedDiscount).clamp(0, cartTotal).toDouble();
  }

  void _selectVoucher(String? voucherId, double discount) {
    setState(() {
      _selectedVoucherId = voucherId;
      _selectedDiscount = discount;
    });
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
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('vouchers')
          .where('status', isEqualTo: 'Unused')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: CircularProgressIndicator(
                color: Color(0xFF3D7BFF),
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return const Text(
            'Unable to load your vouchers.',
            style: TextStyle(color: Colors.redAccent),
          );
        }

        final vouchers = snapshot.data?.docs ?? [];

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1A2230),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.local_offer_outlined,
                    color: Color(0xFF3D7BFF),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Apply Voucher',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (vouchers.isEmpty)
                const Text(
                  'You have no unused vouchers. Redeem vouchers using your membership points!',
                  style: TextStyle(
                    color: Colors.white54,
                    height: 1.5,
                  ),
                )
              else ...[
                const Text(
                  'Choose one of your claimed vouchers:',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 12),
                ...vouchers.map((voucherDoc) {
                  final voucher = voucherDoc.data();
                  final voucherId = voucherDoc.id;
                  final name = voucher['name']?.toString() ?? 'Voucher';
                  final discount =
                      (voucher['discount'] as num?)?.toDouble() ?? 0;
                  final points = (voucher['pointsUsed'] as num?)?.toInt() ?? 0;

                  final isSelected = _selectedVoucherId == voucherId;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF263F70)
                          : const Color(0xFF222D3D),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF3D7BFF)
                            : Colors.white12,
                      ),
                    ),
                    child: ListTile(
                      leading: const Icon(
                        Icons.confirmation_number_outlined,
                        color: Color(0xFF3D7BFF),
                        size: 30,
                      ),
                      title: Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      subtitle: Text(
                        'RM ${discount.toStringAsFixed(2)} off • $points points used',
                        style: const TextStyle(color: Colors.white70),
                      ),
                      trailing: isSelected
                          ? const Icon(
                              Icons.check_circle,
                              color: Color(0xFF3D7BFF),
                            )
                          : const Icon(
                              Icons.circle_outlined,
                              color: Colors.white54,
                            ),
                      onTap: _checkingOut
                          ? null
                          : () {
                              _selectVoucher(
                                isSelected ? null : voucherId,
                                isSelected ? 0 : discount,
                              );
                            },
                    ),
                  );
                }),
                if (_selectedVoucherId != null)
                  TextButton.icon(
                    onPressed:
                        _checkingOut ? null : () => _selectVoucher(null, 0),
                    icon: const Icon(Icons.close),
                    label: const Text('Remove applied voucher'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D1117),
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
                            color: const Color(0xFF1A2230),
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
                                        color: Color(0xFF3D7BFF),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        IconButton(
                                          onPressed: quantity > 1
                                              ? () {
                                                  setState(() {
                                                    item['quantity'] =
                                                        quantity - 1;
                                                  });
                                                }
                                              : null,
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
                                          onPressed: quantity < stock
                                              ? () {
                                                  setState(() {
                                                    item['quantity'] =
                                                        quantity + 1;
                                                  });
                                                }
                                              : null,
                                          icon: const Icon(Icons.add),
                                          iconSize: 18,
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          onPressed: () {
                                            setState(() {
                                              widget.cartItems.removeAt(index);
                                            });
                                          },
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
                    color: Color(0xFF1A2230),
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
                              style: TextStyle(color: Colors.greenAccent),
                            ),
                            Text(
                              '- RM ${_selectedDiscount.clamp(0, cartTotal).toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Colors.greenAccent,
                              ),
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
                              color: Color(0xFF3D7BFF),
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
                            backgroundColor: const Color(0xFF3D7BFF),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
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
