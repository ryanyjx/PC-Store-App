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

          if (!user.emailVerified) {
            return const VerificationScreen();
          }

          return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            future: FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .get(),
            builder: (context, roleSnapshot) {
              if (roleSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  backgroundColor: Color(0xFF0D1117),
                  body: Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF3D7BFF),
                    ),
                  ),
                );
              }

              if (roleSnapshot.hasError) {
                return const Scaffold(
                  backgroundColor: Color(0xFF0D1117),
                  body: Center(
                    child: Text(
                      'Unable to load account permissions.',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                );
              }

              final role = roleSnapshot.data?.data()?['role'];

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

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;
  bool isCheckingOut = false;

  List<Map<String, dynamic>> cartItems = [];

  int get cartItemCount {
    int count = 0;

    for (final item in cartItems) {
      count += item['quantity'] as int;
    }

    return count;
  }

  final List<Map<String, dynamic>> products = [
    {
      'name': 'GeForce RTX 5070 Gaming Trio White',
      'brand': 'MSI',
      'price': 2899.00,
      'image': 'assets/images/MSI GeForce RTX 5070 Gaming Trio White.png',
      'description':
          'Powered by NVIDIA Blackwell architecture, the MSI GeForce RTX 5070 delivers excellent gaming performance with ray tracing, DLSS 4 and advanced graphics capabilities. Ideal for high-quality gaming and demanding creative workloads.',
      'category': 'GPU',
      'stock': 10,
    },
    {
      'name': 'Ryzen 7 9800X3D',
      'brand': 'AMD',
      'price': 2199.00,
      'image': 'assets/images/AMD_Ryzen_7_9800X3D.png',
      'category': 'CPU',
      'description':
          'A powerful 8-core, 16-thread desktop processor featuring AMD 3D V-Cache technology. Designed for exceptional gaming performance, smooth multitasking and demanding applications.',
      'stock': 15,
    },
    {
      'name': 'Vengeance DDR5 32GB',
      'brand': 'Corsair',
      'price': 599.00,
      'image': 'assets/images/Vengeance-RGB-DDR5.png',
      'category': 'RAM',
      'description':
          'High-performance DDR5 memory designed for modern gaming PCs and demanding workloads. Offers fast data transfer speeds, improved efficiency and reliable multitasking performance.',
      'stock': 20,
    },
    {
      'name': 'Samsung 990 PRO 2TB',
      'brand': 'Samsung',
      'price': 799.00,
      'image': 'assets/images/SamSung_990_Pro_2TB_SSD.png',
      'category': 'Storage',
      'description':
          'A high-performance PCIe 4.0 NVMe SSD offering exceptional read and write speeds. Perfect for faster game loading, quick file transfers and responsive system performance, with 2TB of storage capacity.',
      'stock': 15,
    },
  ];

  void addToCart(Map<String, dynamic> product, int quantity) {
    setState(() {
      final existingIndex = cartItems.indexWhere(
        (item) => item['product']['name'] == product['name'],
      );

      if (existingIndex != -1) {
        cartItems[existingIndex]['quantity'] += quantity;
      } else {
        cartItems.add({
          'product': product,
          'quantity': quantity,
        });
      }
    });
  }

  Future<void> checkout() async {
    if (cartItems.isEmpty || isCheckingOut) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Purchase'),
          content: Text(
            'Your total is RM ${cartItems.fold<double>(
              0,
              (total, item) {
                final product = item['product'] as Map<String, dynamic>;
                final quantity = item['quantity'] as int;

                return total + (product['price'] as num) * quantity;
              },
            ).toStringAsFixed(2)}.\n\nDo you want to confirm this purchase?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      isCheckingOut = true;
    });

    try {
      final total = cartItems.fold<double>(
        0,
        (sum, item) {
          final product = item['product'] as Map<String, dynamic>;
          final quantity = item['quantity'] as int;

          return sum + (product['price'] as num) * quantity;
        },
      );

      final pointsEarned = total.floor();

      final orderItems = cartItems.map((item) {
        final product = item['product'] as Map<String, dynamic>;

        return {
          'name': product['name'],
          'brand': product['brand'],
          'price': product['price'],
          'image': product['image'],
          'quantity': item['quantity'],
        };
      }).toList();

      final userRef =
          FirebaseFirestore.instance.collection('users').doc(user.uid);

      final orderRef = userRef.collection('orders').doc();

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final userSnapshot = await transaction.get(userRef);

        final currentPoints =
            (userSnapshot.data()?['points'] as num?)?.toInt() ?? 0;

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
          'total': total,
          'pointsEarned': pointsEarned,
          'createdAt': FieldValue.serverTimestamp(),
          'status': 'Confirmed',
        });
      });

      if (!mounted) return;

      setState(() {
        cartItems.clear();
        selectedIndex = 3;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Purchase confirmed! You earned $pointsEarned points.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Checkout failed: $e'),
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

  @override
  Widget build(BuildContext context) {
    final displayedProducts = products;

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
                )
              : selectedIndex == 3
                  ? const OrderHistoryScreen()
                  : selectedIndex == 4
                      ? const ProfileScreen()
                      : SafeArea(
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
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: displayedProducts.length,
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: 0.78,
                                ),
                                itemBuilder: (context, index) {
                                  final product = displayedProducts[index];

                                  return ProductCard(
                                    product: product,
                                    onAddToCart: addToCart,
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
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

  @override
  Widget build(BuildContext context) {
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
                child: product['image'] is String &&
                        (product['image'] as String).isNotEmpty
                    ? Image.asset(
                        product['image'] as String,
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
                      )
                    : const Icon(
                        Icons.image_not_supported,
                        size: 50,
                        color: Colors.white54,
                      ),
              ),
            ),
            Text(
              product['brand'] as String,
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              product['name'] as String,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'RM ${(product['price'] as num).toStringAsFixed(2)}',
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
