import 'package:flutter/material.dart';
import 'product_details_screen.dart';

// Same options as Staff Portal.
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
  'CPU': ['AMD', 'Intel'],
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
  'Motherboard': ['ASUS', 'MSI', 'Gigabyte'],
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

class ProductsScreen extends StatefulWidget {
  final List<Map<String, dynamic>> products;
  final Function(Map<String, dynamic>, int) onAddToCart;

  const ProductsScreen({
    super.key,
    required this.products,
    required this.onAddToCart,
  });

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final TextEditingController searchController = TextEditingController();

  String searchQuery = '';
  String selectedCategory = 'All Categories';
  String selectedBrand = 'All Brands';

  RangeValues priceRange = const RangeValues(0, 10000);

  List<String> get availableBrands {
    if (selectedCategory == 'All Categories') {
      return categoryBrands.values.expand((brands) => brands).toSet().toList()
        ..sort();
    }

    return categoryBrands[selectedCategory] ?? [];
  }

  List<Map<String, dynamic>> get filteredProducts {
    return widget.products.where((product) {
      final name = (product['name'] ?? '').toString().toLowerCase();
      final category = (product['category'] ?? '').toString();
      final brand = (product['brand'] ?? '').toString();
      final price = (product['price'] as num?)?.toDouble() ?? 0;

      final matchesSearch = name.contains(searchQuery.toLowerCase());

      final matchesCategory =
          selectedCategory == 'All Categories' || category == selectedCategory;

      final matchesBrand =
          selectedBrand == 'All Brands' || brand == selectedBrand;

      final matchesPrice = price >= priceRange.start && price <= priceRange.end;

      return matchesSearch && matchesCategory && matchesBrand && matchesPrice;
    }).toList();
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
            size: 50,
            color: Colors.white54,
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
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D1117),
        title: const Text(
          'Find Products',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),

            TextField(
              controller: searchController,
              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search product name...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: const Color(0xFF1A2230),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),

            const SizedBox(height: 20),

            // BRAND LEFT, CATEGORY RIGHT
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'BRAND',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: selectedBrand,
                        isExpanded: true,
                        dropdownColor: const Color(0xFF1A2230),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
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
                          ...availableBrands.map((brand) {
                            return DropdownMenuItem(
                              value: brand,
                              child: Text(brand),
                            );
                          }),
                        ],
                        onChanged: (value) {
                          setState(() {
                            selectedBrand = value ?? 'All Brands';
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CATEGORY',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        value: selectedCategory,
                        isExpanded: true,
                        dropdownColor: const Color(0xFF1A2230),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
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
                            selectedCategory = value ?? 'All Categories';

                            // Reset brand when category changes.
                            selectedBrand = 'All Brands';
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            const Text(
              'PRICE RANGE',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'RM ${priceRange.start.toStringAsFixed(0)}',
                  style: const TextStyle(color: Colors.grey),
                ),
                Text(
                  'RM ${priceRange.end.toStringAsFixed(0)}',
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),

            RangeSlider(
              values: priceRange,
              min: 0,
              max: 10000,
              divisions: 100,
              activeColor: const Color(0xFF3D7BFF),
              onChanged: (values) {
                setState(() {
                  priceRange = values;
                });
              },
            ),

            const SizedBox(height: 20),

            Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${filteredProducts.length} products found',
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            ),

            const SizedBox(height: 16),

            if (filteredProducts.isEmpty)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(
                  child: Text(
                    'No products found.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filteredProducts.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.78,
                ),
                itemBuilder: (context, index) {
                  final product = filteredProducts[index];
                  final price = (product['price'] as num?)?.toDouble() ?? 0;

                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProductDetailsScreen(
                            product: product,
                            onAddToCart: widget.onAddToCart,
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
                              child: buildProductImage(product),
                            ),
                          ),
                          Text(
                            product['brand']?.toString() ?? 'Unknown Brand',
                            style: const TextStyle(
                              color: Colors.grey,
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
                },
              ),
          ],
        ),
      ),
    );
  }
}
