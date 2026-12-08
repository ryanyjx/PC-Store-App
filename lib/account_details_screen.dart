import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'services/google_auth_service.dart';

class AccountDetailsScreen extends StatefulWidget {
  const AccountDetailsScreen({super.key});

  @override
  State<AccountDetailsScreen> createState() => _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends State<AccountDetailsScreen> {
  final Color blue = const Color(0xFF3D7BFF);
  final Color cardColor = const Color(0xFF1A2230);

  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  String? phoneNumber;
  bool isLoadingPhone = true;

  @override
  void initState() {
    super.initState();
    loadPhoneNumber();
  }

  // Load phone number from Firestore
  Future<void> loadPhoneNumber() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() {
          isLoadingPhone = false;
        });
      }
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final data = doc.data();

      if (!mounted) return;

      setState(() {
        phoneNumber = data?['phoneNumber']?.toString() ?? user.phoneNumber;
        isLoadingPhone = false;
      });
    } catch (e) {
      debugPrint('Unable to load phone number: $e');

      if (!mounted) return;

      setState(() {
        phoneNumber = user.phoneNumber;
        isLoadingPhone = false;
      });
    }
  }

  Widget accountField({
    required String label,
    required String value,
    required IconData icon,
    bool editable = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(icon, color: blue, size: 21),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                  ),
                ),
              ),
              if (editable)
                IconButton(
                  onPressed: () {
                    if (label == 'Full Name') {
                      editFullName();
                    } else if (label == 'Email Address') {
                      editEmail();
                    } else if (label == 'Phone Number') {
                      editPhoneNumber();
                    }
                  },
                  icon: Icon(
                    Icons.edit_outlined,
                    color: blue,
                    size: 20,
                  ),
                ),
            ],
          ),
          const Divider(color: Colors.white12),
        ],
      ),
    );
  }

  // Update full name
  Future<void> editFullName() async {
    nameController.text = FirebaseAuth.instance.currentUser?.displayName ?? '';

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Text(
            'Edit Full Name',
            style: TextStyle(color: Colors.white),
          ),
          content: TextField(
            controller: nameController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Enter your full name',
              hintStyle: TextStyle(color: Colors.white54),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  nameController.text.trim(),
                );
              },
              child: Text('Save', style: TextStyle(color: blue)),
            ),
          ],
        );
      },
    );

    if (newName == null || newName.isEmpty) return;

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) return;

      await user.updateDisplayName(newName);

      // Keep the Firestore fullName field updated as well.
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'fullName': newName,
      }, SetOptions(merge: true));

      await user.reload();

      if (!mounted) return;

      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Name updated successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update name: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  // Change email address
  Future<void> editEmail() async {
    if (GoogleAuthService.isGoogleOnly(FirebaseAuth.instance.currentUser)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'You signed in with Google, so your email is managed by your '
            'Google account.',
          ),
        ),
      );
      return;
    }

    emailController.clear();
    passwordController.clear();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Text(
            'Change Email Address',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'New Email Address',
                  labelStyle: TextStyle(color: Colors.white70),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: passwordController,
                obscureText: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Current Password',
                  labelStyle: TextStyle(color: Colors.white70),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text('Continue', style: TextStyle(color: blue)),
            ),
          ],
        );
      },
    );

    if (result != true || !mounted) return;

    final newEmail = emailController.text.trim();
    final password = passwordController.text.trim();

    if (newEmail.isEmpty ||
        !RegExp(r'^[^@]+@[^@]+\.[^@]+$').hasMatch(newEmail) ||
        password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid email and your password.'),
        ),
      );
      return;
    }

    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null || currentUser.email == null) return;

      final credential = EmailAuthProvider.credential(
        email: currentUser.email!,
        password: password,
      );

      await currentUser.reauthenticateWithCredential(credential);
      await currentUser.verifyBeforeUpdateEmail(newEmail);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Verification link sent to $newEmail. '
            'Your old email remains active until verification.',
          ),
          duration: const Duration(seconds: 6),
        ),
      );
    } on FirebaseAuthException catch (e) {
      String message;

      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          message = 'Your current password is incorrect.';
          break;
        case 'email-already-in-use':
          message = 'This email is already registered.';
          break;
        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;
        case 'requires-recent-login':
          message = 'Please log in again before changing your email.';
          break;
        default:
          message = 'Unable to change email: ${e.message ?? e.code}';
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.redAccent,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Something went wrong: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  // Format Malaysian phone number
  String normalizePhoneNumber(String phone) {
    String formatted = phone.replaceAll(RegExp(r'[\s()-]'), '');

    if (formatted.startsWith('+60')) {
      return formatted;
    }

    if (formatted.startsWith('60')) {
      return '+$formatted';
    }

    if (formatted.startsWith('0')) {
      return '+60${formatted.substring(1)}';
    }

    return '+60$formatted';
  }

  // Update phone number
  Future<void> editPhoneNumber() async {
    String enteredPhone = phoneNumber ?? '';

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Text(
            'Change Phone Number',
            style: TextStyle(color: Colors.white),
          ),
          content: TextFormField(
            initialValue: enteredPhone,
            keyboardType: TextInputType.phone,
            style: const TextStyle(color: Colors.white),
            onChanged: (value) {
              enteredPhone = value;
            },
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              labelStyle: TextStyle(color: Colors.white70),
              hintText: 'e.g. 0123456789',
              hintStyle: TextStyle(color: Colors.white38),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text('Save', style: TextStyle(color: blue)),
            ),
          ],
        );
      },
    );

    if (result != true || !mounted) return;

    final cleanedPhone = enteredPhone.trim();

    if (cleanedPhone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a phone number.'),
        ),
      );
      return;
    }

    final formattedPhone = normalizePhoneNumber(cleanedPhone);

    // Validate Malaysian mobile number.
    if (!RegExp(r'^\+601[0-9]{7,9}$').hasMatch(formattedPhone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter a valid Malaysian mobile number.',
          ),
        ),
      );
      return;
    }

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('Please sign in again.');
      }

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'phoneNumber': formattedPhone,
      }, SetOptions(merge: true));

      if (!mounted) return;

      setState(() {
        phoneNumber = formattedPhone;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Phone number updated successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to update phone number: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  // Change password
  Future<void> changePassword() async {
    if (GoogleAuthService.isGoogleOnly(FirebaseAuth.instance.currentUser)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'You signed in with Google, so there is no password to change here. '
            'Manage it in your Google account.',
          ),
        ),
      );
      return;
    }

    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Text(
            'Change Password',
            style: TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: currentPasswordController,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Current Password',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: newPasswordController,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'New Password',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: confirmPasswordController,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Confirm New Password',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text('Save', style: TextStyle(color: blue)),
            ),
          ],
        );
      },
    );

    final currentPassword = currentPasswordController.text;
    final newPassword = newPasswordController.text;
    final confirmPassword = confirmPasswordController.text;

    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();

    if (result != true || !mounted) return;

    if (currentPassword.isEmpty ||
        newPassword.length < 6 ||
        newPassword != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Check your passwords. New passwords must match '
            'and contain at least 6 characters.',
          ),
        ),
      );
      return;
    }

    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null || currentUser.email == null) return;

      final credential = EmailAuthProvider.credential(
        email: currentUser.email!,
        password: currentPassword,
      );

      await currentUser.reauthenticateWithCredential(credential);
      await currentUser.updatePassword(newPassword);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password changed successfully!'),
        ),
      );
    } on FirebaseAuthException catch (e) {
      String message;

      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        message = 'Your current password is incorrect.';
      } else if (e.code == 'weak-password') {
        message = 'Your new password is too weak.';
      } else {
        message = e.message ?? 'Unable to change password.';
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  // Refresh Firebase Auth and Firestore details
  Future<void> refreshAccountDetails() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      if (currentUser == null) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please sign in again.'),
          ),
        );
        return;
      }

      await currentUser.reload();

      await loadPhoneNumber();

      if (!mounted) return;

      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account details refreshed!'),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.message ?? 'Unable to refresh account details.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to refresh account details: $e'),
        ),
      );
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D1117),
        title: const Text(
          'Account Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: refreshAccountDetails,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh account details',
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFF263A59),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Personal Information',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 25),
                  accountField(
                    label: 'Full Name',
                    value: user?.displayName?.isNotEmpty == true
                        ? user!.displayName!
                        : 'Not provided',
                    icon: Icons.person_outline,
                    editable: true,
                  ),
                  accountField(
                    label: 'Email Address',
                    value: user?.email ?? 'No email available',
                    icon: Icons.email_outlined,
                    editable: true,
                  ),
                  accountField(
                    label: 'Phone Number',
                    value: isLoadingPhone
                        ? 'Loading...'
                        : (phoneNumber?.isNotEmpty == true
                            ? phoneNumber!
                            : 'Not provided'),
                    icon: Icons.phone_outlined,
                    editable: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFF263A59),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Security',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Icon(
                        Icons.lock_outline,
                        color: blue,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Password',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: changePassword,
                        child: Text(
                          'Change',
                          style: TextStyle(color: blue),
                        ),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white12),
                  Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: blue,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Email Verification',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Text(
                        user?.emailVerified == true
                            ? 'Verified'
                            : 'Not Verified',
                        style: TextStyle(
                          color: user?.emailVerified == true
                              ? Colors.greenAccent
                              : Colors.orangeAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
