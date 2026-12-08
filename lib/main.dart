// ignore_for_file: prefer_const_constructors

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'product_details_screen.dart';
import 'cart_screen.dart';
import 'products_screen.dart';
import 'auth_screen.dart';
import 'profile_screen.dart';
import 'order_history_screen.dart';
import 'staff_home_screen.dart';
import 'address_screen.dart';
import 'services/paypal_service.dart';
import 'services/google_auth_service.dart';

var globalCartItems = [
  {'a': null as dynamic}
]..clear();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const PCStoreApp());
}

class PCStoreApp extends StatelessWidget {
  const PCStoreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PC Store',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0D1117),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3D7BFF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.idTokenChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF0D1117),
            body: Center(
              child: CircularProgressIndicator(
                color: Color(0xFF3D7BFF),
              ),
            ),
          );
        }

        if (snapshot.hasData) {
          final user = snapshot.data!;

          return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            future: FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .get(),
            builder: (context, accountSnapshot) {
              if (accountSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  backgroundColor: Color(0xFF0D1117),
                  body: Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF3D7BFF),
                    ),
                  ),
                );
              }

              if (accountSnapshot.hasError) {
                return const Scaffold(
                  backgroundColor: Color(0xFF0D1117),
                  body: Center(
                    child: Text(
                      'Unable to load account information.',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                );
              }

              final accountData = accountSnapshot.data?.data();

              if (accountData?['isDeleted'] == true) {
                return const DeletedAccountScreen();
              }

              if (accountData?['isBlocked'] == true) {
                return const BlockedAccountScreen();
              }

              if (!user.emailVerified) {
                return const VerificationScreen();
              }

              final role = accountData?['role'];

              if (role == 'staff') {
                return const StaffHomeScreen();
              }

              return const HomeScreen();
            },
          );
        }

        return const AuthScreen();
      },
    );
  }
}

class DeletedAccountScreen extends StatelessWidget {
  const DeletedAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.person_off,
                color: Colors.redAccent,
                size: 80,
              ),
              const SizedBox(height: 24),
              const Text(
                'Account Deleted',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'This account is no longer available. '
                'Please contact the store administrator.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: () async {
                  await GoogleAuthService.signOut();
                },
                child: const Text('Sign Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BlockedAccountScreen extends StatelessWidget {
  const BlockedAccountScreen({super.key});

  Future<void> signOut() async {
    await GoogleAuthService.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.block,
                color: Colors.redAccent,
                size: 80,
              ),
              const SizedBox(height: 24),
              const Text(
                'Account Blocked',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Your account has been blocked by the store administrator. '
                'Please contact the administrator for assistance.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: signOut,
                child: const Text('Sign Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;
  bool isCheckingOut = false;

  var cartItems = globalCartItems;

  int get cartItemCount {
    int count = 0;

    for (final item in cartItems) {
      count += (item['quantity'] as num).toInt();
    }

    return count;
  }

  void addToCart(Map<String, dynamic> product, int quantity) {
    setState(() {
      final productId = product['productId'];

      final existingIndex = cartItems.indexWhere((item) {
        final existingProduct = item['product'] as Map<String, dynamic>;

        if (productId != null && existingProduct['productId'] != null) {
          return existingProduct['productId'] == productId;
        }

        return existingProduct['name'] == product['name'];
      });

      if (existingIndex != -1) {
        final stock = (product['stock'] as num?)?.toInt() ?? 0;
        final mergedQuantity =
            (cartItems[existingIndex]['quantity'] as int) + quantity;

        cartItems[existingIndex]['quantity'] =
            (stock > 0 && mergedQuantity > stock) ? stock : mergedQuantity;
      } else {
        cartItems.add({
          'product': product,
          'quantity': quantity,
        });
      }
    });
  }

  Future<void> checkout({
    required double discount,
    String? voucherId,
  }) async {
    if (cartItems.isEmpty || isCheckingOut) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final userRef =
        FirebaseFirestore.instance.collection('users').doc(user.uid);

    // Get the customer's delivery address.
    final userDocument = await userRef.get();

    final userData = userDocument.data() ?? <String, dynamic>{};

    final deliveryAddress = (userData['address'] ?? '').toString().trim();

    final deliveryPostalCode = (userData['postalCode'] ?? '').toString().trim();

    final deliveryState = (userData['state'] ?? '').toString().trim();

    if (!mounted) return;

    if (deliveryAddress.isEmpty ||
        deliveryPostalCode.isEmpty ||
        deliveryState.isEmpty) {
      final goToAddress = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Delivery address required'),
            content: const Text(
              'Please add your delivery address before checking out, '
              'so we know where to send your order.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Add Address'),
              ),
            ],
          );
        },
      );

      if (goToAddress == true && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const AddressScreen(),
          ),
        );
      }

      return;
    }

    // Check the current stock of every item.
    for (final item in cartItems) {
      final product = item['product'] as Map<String, dynamic>;

      final productId = (product['productId'] ?? '').toString();

      if (productId.isEmpty) continue;

      final productDocument = await FirebaseFirestore.instance
          .collection('products')
          .doc(productId)
          .get();

      if (!mounted) return;

      final currentStock =
          (productDocument.data()?['stock'] as num?)?.toInt() ?? 0;

      final wantedQuantity = (item['quantity'] as num).toInt();

      if (!productDocument.exists || currentStock <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${product['name']} is no longer available. '
              'Please remove it from your cart.',
            ),
          ),
        );
        return;
      }

      if (wantedQuantity > currentStock) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Only $currentStock of ${product['name']} left. '
              'Please reduce the quantity in your cart.',
            ),
          ),
        );
        return;
      }
    }

    // Calculate the subtotal before applying the voucher.
    final subtotal = cartItems.fold<double>(
      0,
      (sum, item) {
        final product = item['product'] as Map<String, dynamic>;

        final quantity = (item['quantity'] as num).toInt();

        final price = (product['price'] as num?)?.toDouble() ?? 0;

        return sum + (price * quantity);
      },
    );

    setState(() {
      isCheckingOut = true;
    });

    PayPalResult? payment;

    try {
      DocumentReference<Map<String, dynamic>>? voucherRef;
      String? voucherName;
      double actualDiscount = 0;

      // Verify the selected voucher using Firestore.
      if (voucherId != null) {
        voucherRef = userRef.collection('vouchers').doc(voucherId);

        final voucherDocument = await voucherRef.get();

        if (!voucherDocument.exists) {
          throw Exception('The selected voucher could not be found.');
        }

        final voucherData = voucherDocument.data()!;

        if (voucherData['status'] != 'Unused') {
          throw Exception(
            'This voucher has already been used or is unavailable.',
          );
        }

        actualDiscount = (voucherData['discount'] as num?)?.toDouble() ?? 0;

        voucherName = (voucherData['name'] ?? 'Membership Voucher').toString();

        if ((actualDiscount - discount).abs() > 0.01) {
          throw Exception(
            'The voucher discount has changed. Please select it again.',
          );
        }
      } else if (discount > 0) {
        throw Exception('Please select a valid voucher.');
      }

      // Never allow a discount larger than the cart subtotal.
      actualDiscount = actualDiscount.clamp(0.0, subtotal).toDouble();

      final total = (subtotal - actualDiscount).clamp(0.0, subtotal).toDouble();

      // Points are calculated from the amount actually paid.
      final pointsEarned = total.floor();

      if (!mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Confirm Purchase'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Subtotal: RM ${subtotal.toStringAsFixed(2)}'),
                if (actualDiscount > 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Voucher discount: -RM '
                    '${actualDiscount.toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.greenAccent),
                  ),
                ],
                const Divider(height: 24),
                Text(
                  'Total: RM ${total.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  total > 0
                      ? 'You will pay with PayPal. Continue?'
                      : 'Your voucher covers the full amount. '
                          'Continue placing your order?',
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
                child: Text(
                  total > 0 ? 'Pay with PayPal' : 'Place Order',
                ),
              ),
            ],
          );
        },
      );

      if (confirmed != true || !mounted) return;

      final orderItems = cartItems.map((item) {
        final product = item['product'] as Map<String, dynamic>;

        return {
          'productId': product['productId'] ?? '',
          'name': product['name'],
          'brand': product['brand'],
          'price': product['price'],
          'image': product['image'] ?? '',
          'imageUrl': product['imageUrl'] ?? '',
          'quantity': item['quantity'],
        };
      }).toList();

      // Only call PayPal when there is an amount to pay.
      if (total > 0) {
        final paymentResult = await PayPalService.pay(
          context: context,
          amount: total,
        );

        payment = paymentResult;

        if (!mounted) return;

        if (!paymentResult.success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                paymentResult.message ?? 'Payment was not completed.',
              ),
            ),
          );
          return;
        }
      }

      final orderRef = userRef.collection('orders').doc();

      // Save the order and mark the voucher as used in one transaction.
      final selectedVoucherRef = voucherRef;

      await FirebaseFirestore.instance.runTransaction(
        (transaction) async {
          final userSnapshot = await transaction.get(userRef);

          final currentPoints =
              (userSnapshot.data()?['points'] as num?)?.toInt() ?? 0;

          // Re-check the voucher inside the transaction.
          if (selectedVoucherRef != null) {
            final voucherSnapshot = await transaction.get(selectedVoucherRef);

            if (!voucherSnapshot.exists ||
                voucherSnapshot.data()?['status'] != 'Unused') {
              throw Exception(
                'This voucher is no longer available. '
                'Please contact support if payment was already made.',
              );
            }

            final latestDiscount =
                (voucherSnapshot.data()?['discount'] as num?)?.toDouble() ?? 0;

            if ((latestDiscount - actualDiscount).abs() > 0.01) {
              throw Exception('The voucher discount is no longer valid.');
            }

            transaction.update(selectedVoucherRef, {
              'status': 'Used',
              'usedAt': FieldValue.serverTimestamp(),
            });
          }

          transaction.set(
            userRef,
            {
              'points': currentPoints + pointsEarned,
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );

          transaction.set(orderRef, {
            'items': orderItems,
            'subtotal': subtotal,
            'discount': actualDiscount,
            'voucherId': voucherId,
            'voucherName': voucherName,
            'total': total,
            'pointsEarned': pointsEarned,
            'createdAt': FieldValue.serverTimestamp(),
            'status': 'Confirmed',
            'paymentMethod':
                total > 0 ? 'PayPal (Sandbox)' : 'Membership Voucher',
            'paymentStatus': 'Paid',
            'paypalOrderId': payment?.orderId ?? '',
            'paypalCaptureId': payment?.captureId ?? '',
            'shippingAddress': {
              'address': deliveryAddress,
              'postalCode': deliveryPostalCode,
              'state': deliveryState,
            },
          });
        },
      );

      if (!mounted) return;

      setState(() {
        cartItems.clear();
        selectedIndex = 3;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            total > 0
                ? 'Payment successful! Order confirmed and you earned '
                    '$pointsEarned points.'
                : 'Order confirmed! Your voucher covered the full amount.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            payment?.success == true
                ? 'Your PayPal payment went through (ID: '
                    '${payment?.orderId}) but the order could not be saved: $e'
                : 'Checkout failed: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isCheckingOut = false;
        });
      }
    }
  }

  Widget buildHomePage(List<Map<String, dynamic>> products) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'BUILD YOUR',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Text(
            'DREAM PC.',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF3D7BFF),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Find the perfect components for your setup.',
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF1749A5),
                  Color(0xFF3D7BFF),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'UPGRADE YOUR SETUP',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'POWER UP\nYOUR GAMING.',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      selectedIndex = 1;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                  ),
                  child: const Text('Shop Now'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'Featured Products',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          if (products.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No products available yet.',
                  style: TextStyle(color: Colors.white54),
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.78,
              ),
              itemBuilder: (context, index) {
                final product = products[index];

                return ProductCard(
                  product: product,
                  onAddToCart: addToCart,
                );
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('products').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: const Color(0xFF0D1117),
            body: Center(
              child: Text(
                'Unable to load products: ${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF0D1117),
            body: Center(
              child: CircularProgressIndicator(
                color: Color(0xFF3D7BFF),
              ),
            ),
          );
        }

        final products = snapshot.data!.docs.map((doc) {
          return <String, dynamic>{
            ...doc.data(),
            'productId': doc.id,
          };
        }).toList();

        final featuredProducts = products.where((product) {
          return product['isFeatured'] == true;
        }).toList();

        return Scaffold(
          appBar: selectedIndex == 1 ||
                  selectedIndex == 2 ||
                  selectedIndex == 3 ||
                  selectedIndex == 4
              ? null
              : AppBar(
                  backgroundColor: const Color(0xFF0D1117),
                  title: const Row(
                    children: [
                      Icon(
                        Icons.computer,
                        color: Color(0xFF3D7BFF),
                        size: 28,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'PC STORE',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(Icons.notifications_outlined),
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
          body: selectedIndex == 1
              ? ProductsScreen(
                  products: products,
                  onAddToCart: addToCart,
                )
              : selectedIndex == 2
              ? CartScreen(
            cartItems: cartItems,
            onCheckout: checkout,
            onCartUpdated: () => setState(() {}),
          )
                  : selectedIndex == 3
                      ? const OrderHistoryScreen()
                      : selectedIndex == 4
                          ? const ProfileScreen()
                          : buildHomePage(featuredProducts),
          bottomNavigationBar: NavigationBar(
            backgroundColor: const Color(0xFF151C27),
            indicatorColor: const Color(0xFF263F70),
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) {
              setState(() {
                selectedIndex = index;
              });
            },
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home),
                label: 'Home',
              ),
              NavigationDestination(
                icon: const Icon(Icons.grid_view),
                selectedIcon: const Icon(Icons.grid_view),
                label: 'Products',
              ),
              NavigationDestination(
                icon: Badge(
                  label: Text('$cartItemCount'),
                  isLabelVisible: cartItemCount > 0,
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
                selectedIcon: Badge(
                  label: Text('$cartItemCount'),
                  isLabelVisible: cartItemCount > 0,
                  child: const Icon(Icons.shopping_cart),
                ),
                label: 'Cart',
              ),
              NavigationDestination(
                icon: const Icon(Icons.history),
                selectedIcon: const Icon(Icons.history),
                label: 'History',
              ),
              NavigationDestination(
                icon: const Icon(Icons.person_outline),
                selectedIcon: const Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}

class ProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final Function(Map<String, dynamic>, int) onAddToCart;

  const ProductCard({
    super.key,
    required this.product,
    required this.onAddToCart,
  });

  Widget buildProductImage() {
    final imageUrl = product['imageUrl']?.toString() ?? '';
    final oldImage = product['image']?.toString() ?? '';

    if (imageUrl.isNotEmpty) {
      return Image.network(
        imageUrl,
        height: 120,
        width: 120,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return const Icon(
            Icons.image_not_supported,
            size: 50,
            color: Colors.white54,
          );
        },
      );
    }

    if (oldImage.isNotEmpty) {
      return Image.asset(
        oldImage,
        height: 120,
        width: 120,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return const Icon(
            Icons.image_not_supported,
            size: 50,
            color: Colors.white54,
          );
        },
      );
    }

    return const Icon(
      Icons.image_not_supported,
      size: 50,
      color: Colors.white54,
    );
  }

  @override
  Widget build(BuildContext context) {
    final price = (product['price'] as num?)?.toDouble() ?? 0;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailsScreen(
              product: product,
              onAddToCart: onAddToCart,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2230),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Center(
                child: buildProductImage(),
              ),
            ),
            Text(
              product['brand']?.toString() ?? 'Unknown Brand',
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              product['name']?.toString() ?? 'Unnamed Product',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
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
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
