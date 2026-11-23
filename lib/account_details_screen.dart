import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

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

  Future<void> editFullName() async {
    nameController.text = FirebaseAuth.instance.currentUser?.displayName ?? '';

    final newName = await showDialog<String>(
      context: context,
      builder: (context) {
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
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context, nameController.text.trim());
              },
              child: Text('Save', style: TextStyle(color: blue)),
            ),
          ],
        );
      },
    );

    if (newName == null || newName.isEmpty) return;

    try {
      await FirebaseAuth.instance.currentUser?.updateDisplayName(newName);

      await FirebaseAuth.instance.currentUser?.reload();

      if (mounted) {
        setState(() {});

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Name updated successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to update name: $e')),
        );
      }
    }
  }

  Future<void> editEmail() async {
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

    if (result != true) return;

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
      await FirebaseAuth.instance.currentUser?.reload();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Verification link sent to $newEmail. '
              'Your old email remains active until verification.',
            ),
            duration: const Duration(seconds: 6),
          ),
        );
      }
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

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Something went wrong: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> editPhoneNumber() async {
    final phoneController = TextEditingController(
      text: FirebaseAuth.instance.currentUser?.phoneNumber ?? '',
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: cardColor,
          title: const Text(
            'Change Phone Number',
            style: TextStyle(color: Colors.white),
          ),
          content: TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              labelStyle: TextStyle(color: Colors.white70),
            ),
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

    String phone = phoneController.text.trim();

// Remove spaces, dashes and brackets.
    phone = phone.replaceAll(RegExp(r'[\s()-]'), '');

// Automatically convert Malaysian numbers.
    if (phone.startsWith('0')) {
      phone = '+60${phone.substring(1)}';
    } else if (phone.startsWith('60')) {
      phone = '+$phone';
    } else if (!phone.startsWith('+')) {
      phone = '+60$phone';
    }

    await Future.delayed(const Duration(milliseconds: 300));

    phoneController.dispose();

    if (result != true) return;

    String formattedPhone = phone.replaceAll(
      RegExp(r'[\s()-]'),
      '',
    );

    if (formattedPhone.startsWith('0')) {
      formattedPhone = '+60${formattedPhone.substring(1)}';
    } else if (formattedPhone.startsWith('60')) {
      formattedPhone = '+$formattedPhone';
    } else if (!formattedPhone.startsWith('+')) {
      formattedPhone = '+60$formattedPhone';
    }

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: formattedPhone,
        verificationCompleted: (PhoneAuthCredential credential) async {
          await FirebaseAuth.instance.currentUser
              ?.updatePhoneNumber(credential);

          await FirebaseAuth.instance.currentUser?.reload();

          if (mounted) setState(() {});
        },
        verificationFailed: (FirebaseAuthException e) {
          debugPrint('PHONE AUTH ERROR: ${e.code}');
          debugPrint('PHONE AUTH MESSAGE: ${e.message}');

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text(e.message ?? 'Phone verification failed.')),
            );
          }
        },
        codeSent: (String verificationId, int? resendToken) async {
          final codeController = TextEditingController();

          final codeResult = await showDialog<bool>(
            context: context,
            builder: (dialogContext) {
              return AlertDialog(
                backgroundColor: cardColor,
                title: const Text(
                  'Enter Verification Code',
                  style: TextStyle(color: Colors.white),
                ),
                content: TextField(
                  controller: codeController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: '6-digit code',
                    labelStyle: TextStyle(color: Colors.white70),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: Text('Verify', style: TextStyle(color: blue)),
                  ),
                ],
              );
            },
          );

          final code = codeController.text.trim();

          await Future.delayed(const Duration(milliseconds: 300));

          codeController.dispose();

          if (codeResult != true) return;

          try {
            final credential = PhoneAuthProvider.credential(
              verificationId: verificationId,
              smsCode: code,
            );

            await FirebaseAuth.instance.currentUser
                ?.updatePhoneNumber(credential);

            await FirebaseAuth.instance.currentUser?.reload();

            if (mounted) {
              setState(() {});
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Phone number updated successfully!'),
                ),
              );
            }
          } on FirebaseAuthException catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(e.message ?? 'Invalid verification code.'),
                ),
              );
            }
          }
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
      );
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(e.message ?? 'Unable to verify phone number.')),
        );
      }
    }
  }

  Future<void> changePassword() async {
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

    if (result != true) return;

    if (currentPassword.isEmpty ||
        newPassword.length < 6 ||
        newPassword != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Check your passwords. New passwords must match and contain at least 6 characters.',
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

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password changed successfully!'),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      String message;

      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        message = 'Your current password is incorrect.';
      } else if (e.code == 'weak-password') {
        message = 'Your new password is too weak.';
      } else {
        message = e.message ?? 'Unable to change password.';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  Future<void> refreshAccountDetails() async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;

      debugPrint('CURRENT USER: ${currentUser?.uid}');
      debugPrint('CURRENT EMAIL: ${currentUser?.email}');

      if (currentUser == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please sign in again.'),
            ),
          );
        }
        return;
      }

      final originalUid = currentUser.uid;

      await currentUser.reload();

      final refreshedUser = FirebaseAuth.instance.currentUser;

      if (mounted) {
        setState(() {});

        if (refreshedUser != null && refreshedUser.uid == originalUid) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Account refreshed! Current email: ${refreshedUser.email}',
              ),
            ),
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message ?? 'Unable to refresh account details.'),
          ),
        );
      }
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
                    value: user?.phoneNumber ?? 'Not provided',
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
