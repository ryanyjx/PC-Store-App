import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const Color _bgColor = Color(0xFF0D1117);
const Color _cardColor = Color(0xFF1A2230);
const Color _blue = Color(0xFF3D7BFF);

CollectionReference<Map<String, dynamic>> get _suppliersRef =>
    FirebaseFirestore.instance.collection('suppliers');

/// True when the logged-in user's document has role == 'staff'.
Future<bool> _isCurrentUserStaff() async {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) return false;

  try {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    return doc.data()?['role'] == 'staff';
  } catch (_) {
    return false;
  }
}

/// Who made a change, saved on the supplier record for the audit trail.
String _currentStaffLabel() {
  final user = FirebaseAuth.instance.currentUser;

  return user?.email ?? user?.uid ?? 'unknown';
}

class Supplier {
  final String id;
  final String name;
  final String registrationNo;
  final String contactPerson;
  final String email;
  final String phone;
  final String address;
  final String productsSupplied;
  final String notes;

  const Supplier({
    required this.id,
    required this.name,
    required this.registrationNo,
    required this.contactPerson,
    required this.email,
    required this.phone,
    required this.address,
    required this.productsSupplied,
    required this.notes,
  });

  factory Supplier.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    String read(String key) => (data[key] ?? '').toString();

    return Supplier(
      id: doc.id,
      name: read('name'),
      registrationNo: read('registrationNo'),
      contactPerson: read('contactPerson'),
      email: read('email'),
      phone: read('phone'),
      address: read('address'),
      productsSupplied: read('productsSupplied'),
      notes: read('notes'),
    );
  }
}

InputDecoration _inputDecoration(String label, IconData icon) {
  return InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: Colors.white54),
    prefixIcon: Icon(icon, color: Colors.white54),
    filled: true,
    fillColor: _cardColor,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: _blue),
    ),
  );
}

Future<bool> _confirmDeleteSupplier(
  BuildContext context,
  Supplier supplier,
) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: _cardColor,
      title: const Text(
        'Delete supplier',
        style: TextStyle(color: Colors.white),
      ),
      content: Text(
        'Delete "${supplier.name}"? This cannot be undone.',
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
            'Delete',
            style: TextStyle(color: Colors.redAccent),
          ),
        ),
      ],
    ),
  );

  if (confirm != true) return false;

  try {
    await _suppliersRef.doc(supplier.id).delete();

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('"${supplier.name}" deleted')),
      );
    }
    return true;
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
    return false;
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Message({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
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
}

// ---------------------------------------------------------------------------
// Supplier list
// ---------------------------------------------------------------------------

class StaffSuppliersScreen extends StatefulWidget {
  final bool embedded;

  const StaffSuppliersScreen({
    super.key,
    this.embedded = false,
  });

  @override
  State<StaffSuppliersScreen> createState() => _StaffSuppliersScreenState();
}

class _StaffSuppliersScreenState extends State<StaffSuppliersScreen> {
  late final Future<bool> _staffFuture;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _suppliersStream;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _staffFuture = _isCurrentUserStaff();
    _suppliersStream = _suppliersRef.snapshots();
  }

  void _openForm([Supplier? supplier]) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SupplierFormScreen(supplier: supplier),
      ),
    );
  }

  void _openDetails(Supplier supplier) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SupplierDetailScreen(supplierId: supplier.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: widget.embedded
          ? null
          : AppBar(
              backgroundColor: const Color(0xFF1A2230),
              title: const Text(
                'Manage Suppliers',
                style: TextStyle(color: Colors.white),
              ),
            ),
      body: FutureBuilder<bool>(
        future: _staffFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: _blue),
            );
          }

          if (snapshot.data != true) {
            return const _Message(
              icon: Icons.lock_outline,
              text: 'Staff access only.',
            );
          }

          return _buildContent();
        },
      ),
      floatingActionButton: FutureBuilder<bool>(
        future: _staffFuture,
        builder: (context, snapshot) {
          if (snapshot.data != true) return const SizedBox.shrink();

          return FloatingActionButton.extended(
            backgroundColor: _blue,
            foregroundColor: Colors.white,
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add),
            label: const Text('Add Supplier'),
          );
        },
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            onChanged: (value) {
              setState(() {
                _search = value.trim().toLowerCase();
              });
            },
            style: const TextStyle(color: Colors.white),
            decoration: _inputDecoration(
              'Search by name, contact or products',
              Icons.search,
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _suppliersStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _Message(
                  icon: Icons.error_outline,
                  text: 'Could not load suppliers.\n'
                      'The Firebase rules must allow staff to read and write '
                      'the suppliers collection.\n\n${snapshot.error}',
                );
              }

              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: _blue),
                );
              }

              final suppliers = snapshot.data!.docs
                  .map((doc) => Supplier.fromDoc(doc))
                  .toList();

              suppliers.sort(
                (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
              );

              final filtered = suppliers.where((supplier) {
                if (_search.isEmpty) return true;

                return supplier.name.toLowerCase().contains(_search) ||
                    supplier.contactPerson.toLowerCase().contains(_search) ||
                    supplier.registrationNo.toLowerCase().contains(_search) ||
                    supplier.productsSupplied.toLowerCase().contains(_search);
              }).toList();

              if (filtered.isEmpty) {
                return _Message(
                  icon: Icons.local_shipping_outlined,
                  text: suppliers.isEmpty
                      ? 'No suppliers yet.\nTap "Add Supplier" to create one.'
                      : 'No suppliers match your search.',
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final supplier = filtered[index];

                  return _SupplierCard(
                    supplier: supplier,
                    onOpen: () => _openDetails(supplier),
                    onEdit: () => _openForm(supplier),
                    onDelete: () => _confirmDeleteSupplier(context, supplier),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SupplierCard extends StatelessWidget {
  final Supplier supplier;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _SupplierCard({
    required this.supplier,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      if (supplier.contactPerson.isNotEmpty) supplier.contactPerson,
      if (supplier.phone.isNotEmpty) supplier.phone,
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        onTap: onOpen,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            color: _blue.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.local_shipping_outlined, color: _blue),
        ),
        title: Text(
          supplier.name.isEmpty ? '(No name)' : supplier.name,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitleParts.join('  •  '),
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined, color: Colors.white70),
              onPressed: onEdit,
            ),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Supplier details
// ---------------------------------------------------------------------------

class SupplierDetailScreen extends StatelessWidget {
  final String supplierId;

  const SupplierDetailScreen({super.key, required this.supplierId});

  Widget _plainScaffold(Widget body) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2230),
        title: const Text(
          'Supplier Details',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: body,
    );
  }

  Widget _infoCard(String label, String value) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value.isEmpty ? '-' : value,
            style: const TextStyle(color: Colors.white, fontSize: 15),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _suppliersRef.doc(supplierId).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _plainScaffold(
            _Message(
              icon: Icons.error_outline,
              text: 'Could not load supplier.\n${snapshot.error}',
            ),
          );
        }

        if (!snapshot.hasData) {
          return _plainScaffold(
            const Center(child: CircularProgressIndicator(color: _blue)),
          );
        }

        final doc = snapshot.data!;

        if (!doc.exists) {
          return _plainScaffold(
            const _Message(
              icon: Icons.info_outline,
              text: 'This supplier no longer exists.',
            ),
          );
        }

        final supplier = Supplier.fromDoc(doc);
        final data = doc.data() ?? <String, dynamic>{};
        final updatedBy =
            (data['updatedBy'] ?? data['createdBy'] ?? '').toString();

        return Scaffold(
          backgroundColor: _bgColor,
          appBar: AppBar(
            backgroundColor: const Color(0xFF1A2230),
            title: const Text(
              'Supplier Details',
              style: TextStyle(color: Colors.white),
            ),
            actions: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined, color: Colors.white),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          SupplierFormScreen(supplier: supplier),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'Delete',
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                onPressed: () async {
                  final deleted = await _confirmDeleteSupplier(
                    context,
                    supplier,
                  );

                  if (deleted && context.mounted) {
                    Navigator.pop(context);
                  }
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _infoCard('Supplier name', supplier.name),
              _infoCard('Registration no.', supplier.registrationNo),
              _infoCard('Contact person', supplier.contactPerson),
              _infoCard('Phone', supplier.phone),
              _infoCard('Email', supplier.email),
              _infoCard('Address', supplier.address),
              _infoCard('Products supplied', supplier.productsSupplied),
              _infoCard('Notes', supplier.notes),
              _infoCard('Last changed by', updatedBy),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Add / Edit form
// ---------------------------------------------------------------------------

class SupplierFormScreen extends StatefulWidget {
  /// null = add a new supplier, non-null = edit this supplier.
  final Supplier? supplier;

  const SupplierFormScreen({super.key, this.supplier});

  @override
  State<SupplierFormScreen> createState() => _SupplierFormScreenState();
}

class _SupplierFormScreenState extends State<SupplierFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _registrationNo;
  late final TextEditingController _contactPerson;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _address;
  late final TextEditingController _products;
  late final TextEditingController _notes;

  bool _saving = false;

  bool get _isEditing => widget.supplier != null;

  // Option C: Quick-fill Malaysian supplier hub presets
  final _addressPresets = const [
    {
      'label': 'KL - Lowyat Plaza',
      'address':
          'Lot 3-12, Plaza Low Yat, Jalan Bukit Bintang, 55100 Kuala Lumpur, Wilayah Persekutuan',
    },
    {
      'label': 'Selangor - PJ Tech Park',
      'address':
          'No. 18, Jalan Tandang, Seksyen 51, 46050 Petaling Jaya, Selangor',
    },
    {
      'label': 'Selangor - Subang Hi-Tech',
      'address':
          'Lot 22, Subang Hi-Tech Industrial Park, 47500 Subang Jaya, Selangor',
    },
    {
      'label': 'Penang - Bayan Lepas',
      'address':
          'Plot 45, Bayan Lepas Free Industrial Zone, 11900 Bayan Lepas, Pulau Pinang',
    },
    {
      'label': 'Johor - Tebrau Industrial',
      'address':
          'No. 8, Jalan Firma 2, Kawasan Perindustrian Tebrau IV, 81100 Johor Bahru, Johor',
    },
  ];

  @override
  void initState() {
    super.initState();
    final s = widget.supplier;

    _name = TextEditingController(text: s?.name ?? '');
    _registrationNo = TextEditingController(text: s?.registrationNo ?? '');
    _contactPerson = TextEditingController(text: s?.contactPerson ?? '');
    _phone = TextEditingController(text: s?.phone ?? '');
    _email = TextEditingController(text: s?.email ?? '');
    _address = TextEditingController(text: s?.address ?? '');
    _products = TextEditingController(text: s?.productsSupplied ?? '');
    _notes = TextEditingController(text: s?.notes ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _registrationNo.dispose();
    _contactPerson.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    _products.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  /// True if another supplier already has the same value in [field].
  Future<bool> _alreadyUsed(String field, String value) async {
    final result =
        await _suppliersRef.where(field, isEqualTo: value).limit(2).get();

    return result.docs.any((doc) => doc.id != widget.supplier?.id);
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  /// Validates 12-digit SSM Company Registration Number (any 12 digits accepted).
  String? _validateRegistrationNo(String? value) {
    final cleaned = (value ?? '').replaceAll(RegExp(r'[\s\-]'), '').trim();
    if (cleaned.isEmpty) {
      return 'Company registration no. is required';
    }
    if (!RegExp(r'^\d{12}$').hasMatch(cleaned)) {
      return 'Must be 12 digits (e.g. 202301012345 or 012345678901)';
    }
    return null;
  }

  /// Validates Malaysian phone numbers (digits only, 9 to 11 digits starting with 0).
  String? _validateMalaysiaPhone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'[\s\-]'), '').trim();
    if (digits.isEmpty) {
      return 'Phone number is required';
    }
    if (!RegExp(r'^0\d{8,10}$').hasMatch(digits)) {
      return 'Must be 9-11 digits starting with 0 (e.g. 0123456789)';
    }
    return null;
  }

  /// Validates email address containing '@' and ending with '.com' (or '.com.my').
  String? _validateEmail(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) {
      return 'Email is required';
    }
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.com(\.my)?$',
      caseSensitive: false,
    );
    if (!emailRegex.hasMatch(text)) {
      return 'Enter a valid email ending with .com (e.g. sales@supplier.com)';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
    });

    final name = _name.text.trim();
    final registrationNo =
        _registrationNo.text.replaceAll(RegExp(r'[\s\-]'), '').trim();
    final cleanPhone = _phone.text.replaceAll(RegExp(r'[\s\-]'), '').trim();

    try {
      // Stop duplicate suppliers by name or SSM registration number.
      if (await _alreadyUsed('nameLower', name.toLowerCase())) {
        if (!mounted) return;
        setState(() {
          _saving = false;
        });
        _showMessage('A supplier with this name already exists.');
        return;
      }

      if (await _alreadyUsed('registrationNo', registrationNo)) {
        if (!mounted) return;
        setState(() {
          _saving = false;
        });
        _showMessage(
            'A supplier with this registration number already exists.');
        return;
      }

      final data = {
        'name': name,
        'nameLower': name.toLowerCase(),
        'registrationNo': registrationNo,
        'contactPerson': _contactPerson.text.trim(),
        'phone': cleanPhone,
        'email': _email.text.trim().toLowerCase(),
        'address': _address.text.trim(),
        'productsSupplied': _products.text.trim(),
        'notes': _notes.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': _currentStaffLabel(),
      };

      if (_isEditing) {
        await _suppliersRef.doc(widget.supplier!.id).update(data);
      } else {
        data['createdAt'] = FieldValue.serverTimestamp();
        data['createdBy'] = _currentStaffLabel();
        await _suppliersRef.add(data);
      }

      if (!mounted) return;

      _showMessage(_isEditing ? 'Supplier updated' : 'Supplier added');

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      _showMessage('Save failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2230),
        title: Text(
          _isEditing ? 'Edit Supplier' : 'Add Supplier',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              TextFormField(
                controller: _name,
                style: const TextStyle(color: Colors.white),
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration('Supplier name *', Icons.business),
                validator: (value) => _required(value, 'Supplier name'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _registrationNo,
                style: const TextStyle(color: Colors.white),
                keyboardType: TextInputType.number,
                maxLength: 12,
                decoration: _inputDecoration(
                  'Company registration no. (12 digits) *',
                  Icons.badge_outlined,
                ).copyWith(
                  hintText: 'e.g. 202301012345',
                  hintStyle: const TextStyle(color: Colors.white38),
                  helperText: 'Format: 12-digit SSM No. (e.g. 202301012345)',
                  helperStyle: const TextStyle(color: Colors.white54),
                  counterStyle: const TextStyle(color: Colors.white54),
                ),
                validator: _validateRegistrationNo,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _contactPerson,
                style: const TextStyle(color: Colors.white),
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration(
                  'Contact person *',
                  Icons.person_outline,
                ),
                validator: (value) => _required(value, 'Contact person'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phone,
                style: const TextStyle(color: Colors.white),
                keyboardType: TextInputType.phone,
                maxLength: 11,
                decoration: _inputDecoration(
                  'Phone (Malaysia) *',
                  Icons.phone_outlined,
                ).copyWith(
                  hintText: 'e.g. 0123456789',
                  hintStyle: const TextStyle(color: Colors.white38),
                  helperText:
                      'Format: 9-11 digits starting with 0 (e.g. 0123456789)',
                  helperStyle: const TextStyle(color: Colors.white54),
                  counterStyle: const TextStyle(color: Colors.white54),
                ),
                validator: _validateMalaysiaPhone,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _email,
                style: const TextStyle(color: Colors.white),
                keyboardType: TextInputType.emailAddress,
                decoration: _inputDecoration(
                  'Email (e.g. sales@supplier.com) *',
                  Icons.email_outlined,
                ),
                validator: _validateEmail,
              ),
              const SizedBox(height: 16),
              const Text(
                'Quick-fill supplier hub address (or type below):',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _addressPresets.map((preset) {
                  return ActionChip(
                    backgroundColor: _cardColor,
                    side: const BorderSide(color: _blue, width: 0.8),
                    label: Text(
                      preset['label']!,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                    onPressed: () {
                      setState(() {
                        _address.text = preset['address']!;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _address,
                style: const TextStyle(color: Colors.white),
                maxLines: 2,
                textCapitalization: TextCapitalization.words,
                decoration: _inputDecoration(
                  'Address *',
                  Icons.location_on_outlined,
                ),
                validator: (value) => _required(value, 'Address'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _products,
                style: const TextStyle(color: Colors.white),
                maxLines: 2,
                decoration: _inputDecoration(
                  'Products supplied (e.g. GPU, RAM)',
                  Icons.inventory_2_outlined,
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notes,
                style: const TextStyle(color: Colors.white),
                maxLines: 3,
                decoration: _inputDecoration('Notes', Icons.notes),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: _saving
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _isEditing ? 'Save Changes' : 'Add Supplier',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
