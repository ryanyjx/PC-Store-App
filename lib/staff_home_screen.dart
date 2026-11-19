import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import 'services/cloudinary_service.dart';

// ======================================================
// CATEGORY AND BRAND OPTIONS
// ======================================================

const List<String> productCategories = [
  'GPU',
  'CPU',
  'RAM',
  'Storage',
  'Motherboard',
  'Power Supply',
  'Cooling',
  'Case',
];

const Map<String, List<String>> categoryBrands = {
  'GPU': [
    'ASUS',
    'MSI',
    'Gigabyte',
    'Zotac',
    'Sapphire',
    'PowerColor',
    'XFX',
  ],
  'CPU': [
    'AMD',
    'Intel',
  ],
  'RAM': [
    'Corsair',
    'Kingston',
    'G.Skill',
    'Crucial',
    'TeamGroup',
  ],
  'Storage': [
    'Samsung',
    'Western Digital',
    'Seagate',
    'Kingston',
  ],
  'Motherboard': [
    'ASUS',
    'MSI',
    'Gigabyte',
  ],
  'Power Supply': [
    'Corsair',
    'Seasonic',
    'Cooler Master',
    'Thermaltake',
  ],
  'Cooling': [
    'Noctua',
    'DeepCool',
    'Arctic',
    'Cooler Master',
  ],
  'Case': [
    'NZXT',
    'Lian Li',
    'Corsair',
    'Fractal Design',
    'Cooler Master',
    'Thermaltake',
    'Phanteks',
  ],
};

final List<String> allProductBrands =
    categoryBrands.values.expand((brands) => brands).toSet().toList()..sort();

// ======================================================
// STAFF HOME SCREEN
// ======================================================

class StaffHomeScreen extends StatefulWidget {
  const StaffHomeScreen({super.key});

  @override
  State<StaffHomeScreen> createState() => _StaffHomeScreenState();
}

class _StaffHomeScreenState extends State<StaffHomeScreen> {
  int selectedIndex = 0;

  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';
  String? selectedBrandFilter;
  String? selectedCategoryFilter;

  late final Stream<QuerySnapshot> productsStream =
      FirebaseFirestore.instance.collection('products').snapshots();

  late final Stream<QuerySnapshot> usersStream =
      FirebaseFirestore.instance.collection('users').snapshots();

  final List<String> pageTitles = [
    'Manage Products',
    'Manage Users',
  ];

  Future<void> logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A2230),
          title: const Text(
            'Confirm Logout',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            'Are you sure you want to log out of the Staff Portal?',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Log Out'),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
    }
  }

  Future<void> deleteProduct(String productId, String productName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A2230),
          title: const Text(
            'Delete Product?',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            'Are you sure you want to delete "$productName"? This action cannot be undone.',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    try {
      await FirebaseFirestore.instance
          .collection('products')
          .doc(productId)
          .delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product deleted successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete product: $e'),
        ),
      );
    }
  }

  Future<void> toggleUserBlock(
    String userId,
    bool currentlyBlocked,
  ) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'isBlocked': !currentlyBlocked,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            currentlyBlocked
                ? 'User unblocked successfully!'
                : 'User blocked successfully!',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update user: $e')),
      );
    }
  }

  Future<void> deleteUser(
    String userId,
    String userName,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A2230),
          title: const Text(
            'Delete User?',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            'Are you sure you want to delete $userName? '
            'This account will no longer be able to access the PC Store.',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'isDeleted': true,
        'deletedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('User deleted successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete user: $e')),
      );
    }
  }

  void openEditProduct(
    String productId,
    Map<String, dynamic> product,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return EditProductDialog(
          productId: productId,
          product: product,
        );
      },
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2230),
        title: const Text(
          'Staff Portal',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: logout,
          ),
        ],
      ),
      floatingActionButton: selectedIndex == 0
          ? FloatingActionButton(
              backgroundColor: const Color(0xFF3D7BFF),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) {
                    return const AddProductDialog();
                  },
                );
              },
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
      body: selectedIndex == 0
          ? StreamBuilder<QuerySnapshot>(
              stream: productsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF3D7BFF),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Unable to load products.',
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                      'No products found.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  );
                }

                final products = snapshot.data!.docs;

                final filteredProducts = products.where((doc) {
                  final product = doc.data() as Map<String, dynamic>;

                  final name = (product['name'] ?? '').toString().toLowerCase();
                  final brand = (product['brand'] ?? '').toString();
                  final category = (product['category'] ?? '').toString();

                  final matchesName = name.contains(searchQuery.toLowerCase());

                  final matchesBrand = selectedBrandFilter == null ||
                      brand == selectedBrandFilter;

                  final matchesCategory = selectedCategoryFilter == null ||
                      category == selectedCategoryFilter;

                  return matchesName && matchesBrand && matchesCategory;
                }).toList();

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Column(
                        children: [
                          // SEARCH BY PRODUCT NAME
                          TextField(
                            controller: searchController,
                            onChanged: (value) {
                              setState(() {
                                searchQuery = value.trim();
                              });
                            },
                            style: const TextStyle(color: Colors.white),
                            decoration: InputDecoration(
                              hintText: 'Search by product name...',
                              hintStyle: const TextStyle(color: Colors.white54),
                              prefixIcon: const Icon(
                                Icons.search,
                                color: Colors.white54,
                              ),
                              suffixIcon: searchQuery.isEmpty
                                  ? null
                                  : IconButton(
                                      icon: const Icon(
                                        Icons.clear,
                                        color: Colors.white54,
                                      ),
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

                          const SizedBox(height: 12),

                          // BRAND AND CATEGORY DROPDOWNS
                          Row(
                            children: [
                              // BRAND FILTER
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: selectedBrandFilter ?? 'All Brands',
                                  dropdownColor: const Color(0xFF1A2230),
                                  style: const TextStyle(color: Colors.white),
                                  decoration: InputDecoration(
                                    labelText: 'Brand',
                                    labelStyle:
                                        const TextStyle(color: Colors.white70),
                                    filled: true,
                                    fillColor: const Color(0xFF1A2230),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 14,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  items: [
                                    const DropdownMenuItem(
                                      value: 'All Brands',
                                      child: Text('All Brands'),
                                    ),
                                    ...allProductBrands.map((brand) {
                                      return DropdownMenuItem(
                                        value: brand,
                                        child: Text(brand),
                                      );
                                    }),
                                  ],
                                  onChanged: (value) {
                                    setState(() {
                                      selectedBrandFilter =
                                          value == 'All Brands' ? null : value;
                                    });
                                  },
                                ),
                              ),

                              const SizedBox(width: 10),

                              // CATEGORY FILTER
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: selectedCategoryFilter ??
                                      'All Categories',
                                  dropdownColor: const Color(0xFF1A2230),
                                  style: const TextStyle(color: Colors.white),
                                  decoration: InputDecoration(
                                    labelText: 'Category',
                                    labelStyle:
                                        const TextStyle(color: Colors.white70),
                                    filled: true,
                                    fillColor: const Color(0xFF1A2230),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 14,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  items: [
                                    const DropdownMenuItem(
                                      value: 'All Categories',
                                      child: Text('All Categories'),
                                    ),
                                    ...productCategories.map((category) {
                                      return DropdownMenuItem(
                                        value: category,
                                        child: Text(category),
                                      );
                                    }),
                                  ],
                                  onChanged: (value) {
                                    setState(() {
                                      selectedCategoryFilter =
                                          value == 'All Categories'
                                              ? null
                                              : value;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: filteredProducts.isEmpty
                          ? const Center(
                              child: Text(
                                'No matching products found.',
                                style: TextStyle(color: Colors.white70),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: filteredProducts.length,
                              itemBuilder: (context, index) {
                                final document = filteredProducts[index];
                                final product =
                                    document.data() as Map<String, dynamic>;

                                final productId = document.id;
                                final productName =
                                    product['name']?.toString() ??
                                        'Unnamed Product';
                                final brand = product['brand']?.toString() ??
                                    'Unknown Brand';
                                final category =
                                    product['category']?.toString() ??
                                        'No Category';

                                final price = double.tryParse(
                                      product['price']?.toString() ?? '',
                                    ) ??
                                    0;

                                final stock = int.tryParse(
                                      product['stock']?.toString() ?? '',
                                    ) ??
                                    0;

                                final imageUrl =
                                    product['imageUrl']?.toString() ?? '';

                                return Card(
                                  color: const Color(0xFF1A2230),
                                  margin: const EdgeInsets.only(bottom: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: Container(
                                            width: 85,
                                            height: 85,
                                            color: const Color(0xFF0D1117),
                                            child: imageUrl.isNotEmpty
                                                ? Image.network(
                                                    imageUrl,
                                                    fit: BoxFit.contain,
                                                    errorBuilder: (
                                                      context,
                                                      error,
                                                      stackTrace,
                                                    ) {
                                                      return const Icon(
                                                        Icons
                                                            .image_not_supported_outlined,
                                                        color: Colors.white54,
                                                        size: 35,
                                                      );
                                                    },
                                                  )
                                                : const Icon(
                                                    Icons
                                                        .image_not_supported_outlined,
                                                    color: Colors.white54,
                                                    size: 35,
                                                  ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                brand,
                                                style: const TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                productName,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                category,
                                                style: const TextStyle(
                                                  color: Colors.white54,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                'RM ${price.toStringAsFixed(2)}',
                                                style: const TextStyle(
                                                  color: Color(0xFF3D7BFF),
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Text(
                                                'Stock: $stock',
                                                style: const TextStyle(
                                                  color: Colors.white70,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              if (product['isFeatured'] == true)
                                                const Padding(
                                                  padding:
                                                      EdgeInsets.only(top: 4),
                                                  child: Text(
                                                    'Featured Product',
                                                    style: TextStyle(
                                                      color: Colors.amber,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              tooltip: 'Edit Product',
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                                color: Color(0xFF3D7BFF),
                                              ),
                                              onPressed: () {
                                                openEditProduct(
                                                  productId,
                                                  product,
                                                );
                                              },
                                            ),
                                            IconButton(
                                              tooltip: 'Delete Product',
                                              icon: const Icon(
                                                Icons.delete_outline,
                                                color: Colors.redAccent,
                                              ),
                                              onPressed: () {
                                                deleteProduct(
                                                  productId,
                                                  productName,
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            )
          : StreamBuilder<QuerySnapshot>(
              stream: usersStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF3D7BFF),
                    ),
                  );
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'Unable to load users.',
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: Text(
                      'No users found.',
                      style: TextStyle(color: Colors.white70),
                    ),
                  );
                }

                final customerDocs = snapshot.data!.docs.where((doc) {
                  final user = doc.data() as Map<String, dynamic>;
                  return user['role'] == 'customer' &&
                      user['isDeleted'] != true;
                }).toList();

                final filteredUsers = customerDocs.where((doc) {
                  final user = doc.data() as Map<String, dynamic>;

                  final name =
                      (user['fullName'] ?? '').toString().toLowerCase();
                  final email = (user['email'] ?? '').toString().toLowerCase();

                  final query = searchQuery.toLowerCase();

                  return name.contains(query) || email.contains(query);
                }).toList();

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: TextField(
                        controller: searchController,
                        onChanged: (value) {
                          setState(() {
                            searchQuery = value.trim();
                          });
                        },
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: 'Search users by name or email...',
                          hintStyle: const TextStyle(color: Colors.white54),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: Colors.white54,
                          ),
                          filled: true,
                          fillColor: const Color(0xFF1A2230),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: filteredUsers.isEmpty
                          ? const Center(
                              child: Text(
                                'No customers found.',
                                style: TextStyle(color: Colors.white70),
                              ),
                            )
                          : ListView.builder(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: filteredUsers.length,
                              itemBuilder: (context, index) {
                                final document = filteredUsers[index];
                                final user =
                                    document.data() as Map<String, dynamic>;

                                final userId = document.id;
                                final name = user['fullName']?.toString() ??
                                    'Unknown User';
                                final email =
                                    user['email']?.toString() ?? 'No email';
                                final isBlocked = user['isBlocked'] == true;

                                return Card(
                                  color: const Color(0xFF1A2230),
                                  margin: const EdgeInsets.only(bottom: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const CircleAvatar(
                                              backgroundColor:
                                                  Color(0xFF0D1117),
                                              child: Icon(
                                                Icons.person,
                                                color: Color(0xFF3D7BFF),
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
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 16,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    email,
                                                    style: const TextStyle(
                                                      color: Colors.white70,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Icon(
                                              isBlocked
                                                  ? Icons.block
                                                  : Icons.check_circle,
                                              color: isBlocked
                                                  ? Colors.redAccent
                                                  : Colors.green,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          isBlocked ? 'Blocked' : 'Active',
                                          style: TextStyle(
                                            color: isBlocked
                                                ? Colors.redAccent
                                                : Colors.green,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const Divider(color: Colors.white24),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: () {
                                                  toggleUserBlock(
                                                    userId,
                                                    isBlocked,
                                                  );
                                                },
                                                icon: Icon(
                                                  isBlocked
                                                      ? Icons.lock_open
                                                      : Icons.block,
                                                ),
                                                label: Text(
                                                  isBlocked
                                                      ? 'Unblock'
                                                      : 'Block',
                                                ),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor: isBlocked
                                                      ? Colors.green
                                                      : Colors.orange,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: () {
                                                  deleteUser(userId, name);
                                                },
                                                icon: const Icon(
                                                    Icons.delete_outline),
                                                label: const Text('Delete'),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor:
                                                      Colors.redAccent,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF1A2230),
        selectedItemColor: const Color(0xFF3D7BFF),
        unselectedItemColor: Colors.white54,
        currentIndex: selectedIndex,
        onTap: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.inventory_2_outlined),
            label: 'Products',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            label: 'Users',
          ),
        ],
      ),
    );
  }
}

// ======================================================
// ADD PRODUCT DIALOG
// ======================================================

class AddProductDialog extends StatefulWidget {
  const AddProductDialog({super.key});

  @override
  State<AddProductDialog> createState() => _AddProductDialogState();
}

class _AddProductDialogState extends State<AddProductDialog> {
  File? selectedImage;
  bool isUploading = false;

  final ImagePicker imagePicker = ImagePicker();

  final nameController = TextEditingController();
  final priceController = TextEditingController();
  final stockController = TextEditingController();
  final descriptionController = TextEditingController();

  String? selectedCategory;
  String? selectedBrand;
  bool isFeatured = false;

  Future<void> pickProductImage() async {
    if (isUploading) return;

    final XFile? image = await imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (image != null && mounted) {
      setState(() {
        selectedImage = File(image.path);
      });
    }
  }

  Future<void> addProduct() async {
    if (isUploading) return;

    if (selectedImage == null ||
        selectedBrand == null ||
        nameController.text.trim().isEmpty ||
        selectedCategory == null ||
        descriptionController.text.trim().isEmpty ||
        priceController.text.trim().isEmpty ||
        stockController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all fields and select an image.'),
        ),
      );
      return;
    }

    final price = double.tryParse(priceController.text.trim());
    final stock = int.tryParse(stockController.text.trim());

    if (price == null || price <= 0 || stock == null || stock < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid price and stock quantity.'),
        ),
      );
      return;
    }

    setState(() {
      isUploading = true;
    });

    try {
      final imageUrl = await CloudinaryService.uploadProductImage(
        selectedImage!,
      );

      await FirebaseFirestore.instance.collection('products').add({
        'brand': selectedBrand,
        'name': nameController.text.trim(),
        'category': selectedCategory,
        'description': descriptionController.text.trim(),
        'price': price,
        'stock': stock,
        'imageUrl': imageUrl,
        'isFeatured': isFeatured,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product added successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add product: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isUploading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    priceController.dispose();
    stockController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1A2230),
      title: const Text(
        'Add Product',
        style: TextStyle(color: Colors.white),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: isUploading ? null : pickProductImage,
              child: Container(
                height: 160,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF0D1117),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white24),
                ),
                child: selectedImage == null
                    ? const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate_outlined,
                            color: Color(0xFF3D7BFF),
                            size: 40,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Tap to select product image',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          selectedImage!,
                          fit: BoxFit.contain,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),

            buildField(nameController, 'Product Name'),

            // CATEGORY DROPDOWN
            DropdownButtonFormField<String>(
              value: selectedCategory,
              dropdownColor: const Color(0xFF1A2230),
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Category',
                labelStyle: TextStyle(color: Colors.white70),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.white24),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF3D7BFF)),
                ),
              ),
              items: productCategories.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(category),
                );
              }).toList(),
              onChanged: isUploading
                  ? null
                  : (value) {
                      setState(() {
                        selectedCategory = value;
                        selectedBrand = null;
                      });
                    },
            ),
            const SizedBox(height: 12),

            // BRAND DROPDOWN
            DropdownButtonFormField<String>(
              value: selectedBrand,
              dropdownColor: const Color(0xFF1A2230),
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Brand',
                labelStyle: TextStyle(color: Colors.white70),
                enabledBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.white24),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Color(0xFF3D7BFF)),
                ),
              ),
              hint: const Text(
                'Select a brand',
                style: TextStyle(color: Colors.white54),
              ),
              items: selectedCategory == null
                  ? []
                  : categoryBrands[selectedCategory]!.map((brand) {
                      return DropdownMenuItem(
                        value: brand,
                        child: Text(brand),
                      );
                    }).toList(),
              onChanged: isUploading || selectedCategory == null
                  ? null
                  : (value) {
                      setState(() {
                        selectedBrand = value;
                      });
                    },
            ),
            const SizedBox(height: 12),

            buildField(
              descriptionController,
              'Product Description',
              maxLines: 4,
            ),
            buildField(
              priceController,
              'Price (RM)',
              isNumber: true,
            ),
            buildField(
              stockController,
              'Stock Quantity',
              isNumber: true,
            ),

            CheckboxListTile(
              value: isFeatured,
              activeColor: const Color(0xFF3D7BFF),
              checkColor: Colors.white,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Featured Product',
                style: TextStyle(color: Colors.white),
              ),
              subtitle: const Text(
                'Display this product on the customer Home page.',
                style: TextStyle(color: Colors.white54),
              ),
              onChanged: isUploading
                  ? null
                  : (value) {
                      setState(() {
                        isFeatured = value ?? false;
                      });
                    },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: isUploading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: isUploading ? null : addProduct,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF3D7BFF),
            foregroundColor: Colors.white,
          ),
          child: isUploading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Add Product'),
        ),
      ],
    );
  }

  Widget buildField(
    TextEditingController controller,
    String label, {
    bool isNumber = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: isNumber
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          enabledBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: Colors.white24),
          ),
          focusedBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xFF3D7BFF)),
          ),
        ),
      ),
    );
  }
}

// ======================================================
// EDIT PRODUCT DIALOG
// ======================================================

class EditProductDialog extends StatefulWidget {
  final String productId;
  final Map<String, dynamic> product;

  const EditProductDialog({
    super.key,
    required this.productId,
    required this.product,
  });

  @override
  State<EditProductDialog> createState() => _EditProductDialogState();
}

class _EditProductDialogState extends State<EditProductDialog> {
  File? selectedImage;
  bool isSaving = false;

  final ImagePicker imagePicker = ImagePicker();

  late final TextEditingController nameController;
  late final TextEditingController descriptionController;
  late final TextEditingController priceController;
  late final TextEditingController stockController;

  String? selectedCategory;
  String? selectedBrand;
  bool isFeatured = false;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(
      text: widget.product['name']?.toString() ?? '',
    );

    descriptionController = TextEditingController(
      text: widget.product['description']?.toString() ?? '',
    );

    priceController = TextEditingController(
      text: widget.product['price']?.toString() ?? '',
    );

    stockController = TextEditingController(
      text: widget.product['stock']?.toString() ?? '',
    );

    selectedCategory = widget.product['category']?.toString();

    final existingBrand = widget.product['brand']?.toString();

    if (selectedCategory != null &&
        categoryBrands[selectedCategory] != null &&
        categoryBrands[selectedCategory]!.contains(existingBrand)) {
      selectedBrand = existingBrand;
    }

    isFeatured = widget.product['isFeatured'] == true;
  }

  Future<void> pickProductImage() async {
    if (isSaving) return;

    final XFile? image = await imagePicker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (image != null && mounted) {
      setState(() {
        selectedImage = File(image.path);
      });
    }
  }

  Future<void> updateProduct() async {
    if (isSaving) return;

    if (selectedBrand == null ||
        nameController.text.trim().isEmpty ||
        selectedCategory == null ||
        descriptionController.text.trim().isEmpty ||
        priceController.text.trim().isEmpty ||
        stockController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all product details.'),
        ),
      );
      return;
    }

    final price = double.tryParse(priceController.text.trim());
    final stock = int.tryParse(stockController.text.trim());

    if (price == null || price <= 0 || stock == null || stock < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid price and stock quantity.'),
        ),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      String? imageUrl = widget.product['imageUrl']?.toString();

      if (selectedImage != null) {
        imageUrl = await CloudinaryService.uploadProductImage(
          selectedImage!,
        );
      }

      await FirebaseFirestore.instance
          .collection('products')
          .doc(widget.productId)
          .update({
        'brand': selectedBrand,
        'name': nameController.text.trim(),
        'category': selectedCategory,
        'description': descriptionController.text.trim(),
        'price': price,
        'stock': stock,
        'isFeatured': isFeatured,
        if (imageUrl != null) 'imageUrl': imageUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product updated successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update product: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    stockController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = widget.product['imageUrl']?.toString();

    return AlertDialog(
      backgroundColor: const Color(0xFF1A2230),
      title: const Text(
        'Edit Product',
        style: TextStyle(color: Colors.white),
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: isSaving ? null : pickProductImage,
                child: Container(
                  height: 160,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D1117),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: selectedImage != null
                        ? Image.file(
                            selectedImage!,
                            fit: BoxFit.contain,
                          )
                        : imageUrl != null && imageUrl.isNotEmpty
                            ? Image.network(
                                imageUrl,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(
                                    Icons.image_not_supported_outlined,
                                    color: Colors.white54,
                                    size: 40,
                                  );
                                },
                              )
                            : const Icon(
                                Icons.add_photo_alternate_outlined,
                                color: Color(0xFF3D7BFF),
                                size: 40,
                              ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              buildField(nameController, 'Product Name'),

              // CATEGORY DROPDOWN
              DropdownButtonFormField<String>(
                value: productCategories.contains(selectedCategory)
                    ? selectedCategory
                    : null,
                dropdownColor: const Color(0xFF1A2230),
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Category',
                  labelStyle: TextStyle(color: Colors.white70),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white24),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Color(0xFF3D7BFF),
                    ),
                  ),
                ),
                items: productCategories.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Text(category),
                  );
                }).toList(),
                onChanged: isSaving
                    ? null
                    : (value) {
                        setState(() {
                          selectedCategory = value;
                          selectedBrand = null;
                        });
                      },
              ),
              const SizedBox(height: 12),

              // BRAND DROPDOWN
              DropdownButtonFormField<String>(
                value: selectedBrand,
                dropdownColor: const Color(0xFF1A2230),
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Brand',
                  labelStyle: TextStyle(color: Colors.white70),
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white24),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Color(0xFF3D7BFF),
                    ),
                  ),
                ),
                hint: const Text(
                  'Select a brand',
                  style: TextStyle(color: Colors.white54),
                ),
                items: selectedCategory == null ||
                        categoryBrands[selectedCategory] == null
                    ? []
                    : categoryBrands[selectedCategory]!.map((brand) {
                        return DropdownMenuItem(
                          value: brand,
                          child: Text(brand),
                        );
                      }).toList(),
                onChanged: isSaving || selectedCategory == null
                    ? null
                    : (value) {
                        setState(() {
                          selectedBrand = value;
                        });
                      },
              ),
              const SizedBox(height: 12),

              buildField(
                descriptionController,
                'Product Description',
                maxLines: 4,
              ),
              buildField(
                priceController,
                'Price (RM)',
                isNumber: true,
              ),
              buildField(
                stockController,
                'Stock Quantity',
                isNumber: true,
              ),

              CheckboxListTile(
                value: isFeatured,
                activeColor: const Color(0xFF3D7BFF),
                checkColor: Colors.white,
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Featured Product',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: const Text(
                  'Display this product on the customer Home page.',
                  style: TextStyle(color: Colors.white54),
                ),
                onChanged: isSaving
                    ? null
                    : (value) {
                        setState(() {
                          isFeatured = value ?? false;
                        });
                      },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: isSaving ? null : updateProduct,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF3D7BFF),
            foregroundColor: Colors.white,
          ),
          child: isSaving
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Save Changes'),
        ),
      ],
    );
  }

  Widget buildField(
    TextEditingController controller,
    String label, {
    bool isNumber = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: isNumber
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.white70),
          enabledBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: Colors.white24),
          ),
          focusedBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xFF3D7BFF)),
          ),
        ),
      ),
    );
  }
}
