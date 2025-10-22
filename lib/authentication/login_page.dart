import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

// LoginPage is a stateful widget that manages user login
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  LoginPageState createState() => LoginPageState();
}

class LoginPageState extends State<LoginPage> {
  // Instance of FlutterSecureStorage to store credentials securely
  final _storage = const FlutterSecureStorage();

  // Variables to hold user input and UI state
  String email = '';
  String password = '';
  bool isLoading = false; // Controls loading spinner
  bool obscurePassword = true; // Toggles password visibility
  bool rememberMe = false; // Whether to remember credentials

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials(); // Load stored credentials on startup
  }

  // Loads saved email and password from secure storage
  Future<void> _loadSavedCredentials() async {
    final savedEmail = await _storage.read(key: 'saved_email');
    final savedPassword = await _storage.read(key: 'saved_password');
    if (mounted) {
      setState(() {
        email = savedEmail ?? '';
        password = savedPassword ?? '';
        rememberMe = savedEmail != null && savedPassword != null;
      });
    }
  }

  // Saves email and password to secure storage
  Future<void> _saveCredentials(
    String emailToSave,
    String passwordToSave,
  ) async {
    await _storage.write(key: 'saved_email', value: emailToSave);
    await _storage.write(key: 'saved_password', value: passwordToSave);
  }

  // Handles user login process
  Future<void> loginUser() async {
    if (email.isEmpty || password.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your login credentials')),
      );
      return;
    }

    setState(() => isLoading = true); // Show loading indicator

    try {
      // Attempt login with Supabase
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      if (!mounted) return;

      final user = response.user;
      final session = response.session;

      if (user != null && session != null) {
        final role = user.userMetadata?['role'];

        // Save or clear credentials based on rememberMe flag
        if (rememberMe) {
          await _saveCredentials(email.trim(), password);
        } else {
          await _storage.delete(key: 'saved_email');
          await _storage.delete(key: 'saved_password');
        }

        // Update user's last sign-in timestamp
        await Supabase.instance.client
            .from('users')
            .update({'last_signin': DateTime.now().toIso8601String()})
            .eq('id', user.id);

        setState(() => isLoading = false); // Stop loading

        if (!mounted) return; // ✅ Added before showDialog
        // Show success dialog
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Success'),
            content: const Text('Login successful'),
            actions: [
              TextButton(
                onPressed: () {
                  if (mounted) Navigator.of(context).pop();
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );

        if (!mounted) return;

        // Navigate to appropriate dashboard based on role
        if (role == 'Branch') {
          Navigator.pushReplacementNamed(context, '/branchDashboard');
        } else if (role == 'Logistics') {
          Navigator.pushReplacementNamed(context, '/logisticsDashboard');
        } else if (role == 'Store') {
          Navigator.pushReplacementNamed(context, '/storeDashboard');
        } else if (role == 'Admin') {
          Navigator.pushReplacementNamed(context, '/adminDashboard');
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Unknown role')));
        }
      }
    } on AuthException catch (e) {
      // Handle Supabase-specific login errors
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Login failed: ${e.message}')));
    } catch (e) {
      // Handle generic errors
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unexpected error: $e')));
    }

    if (mounted && isLoading) setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    const themeColor = Color(0xFF009688); // App theme color
    final bgColor = Colors.grey.shade100; // Light background

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 60),
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 80,
                      color: themeColor,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Welcome to SwiftStock',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: themeColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Log in to continue',
                      style: TextStyle(fontSize: 16, color: Colors.black54),
                    ),
                    const SizedBox(height: 30),

                    // Email field
                    TextField(
                      keyboardType: TextInputType.emailAddress,
                      controller: TextEditingController(text: email),
                      onChanged: (val) => email = val,
                      decoration: InputDecoration(
                        hintText: 'Email',
                        prefixIcon: const Icon(Icons.email_outlined),
                        border: OutlineInputBorder(
                          borderSide: BorderSide.none,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Password field with visibility toggle
                    TextField(
                      obscureText: obscurePassword,
                      controller: TextEditingController(text: password),
                      onChanged: (val) => password = val,
                      decoration: InputDecoration(
                        hintText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscurePassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                          onPressed: () {
                            setState(() {
                              obscurePassword = !obscurePassword;
                            });
                          },
                        ),
                        border: OutlineInputBorder(
                          borderSide: BorderSide.none,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),

                    // Remember Me checkbox
                    Row(
                      children: [
                        Checkbox(
                          value: rememberMe,
                          onChanged: (value) {
                            setState(() {
                              rememberMe = value ?? false;
                            });
                          },
                        ),
                        const Text('Remember Me'),
                      ],
                    ),

                    // Forgot password link
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, '/forgotPassword'),
                        child: const Text(
                          'Forgot Password?',
                          style: TextStyle(
                            color: Colors.teal,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                // Login button with dot spinner that retains background color
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (!isLoading) loginUser(); // prevent multiple taps
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: themeColor,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: isLoading
                          ? const SpinKitThreeBounce(
                              color: Colors.white,
                              size: 20.0,
                            )
                          : const Text(
                              'Log In',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),

                    // Sign up link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text("Don't have an account? "),
                        GestureDetector(
                          onTap: () => Navigator.pushNamed(context, '/signup'),
                          child: const Text(
                            "Sign up",
                            style: TextStyle(
                              color: themeColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Back button
            Positioned(
              top: 10,
              left: 10,
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                elevation: 3,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: themeColor),
                  onPressed: () {
                    Navigator.pushReplacementNamed(context, '/');
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
