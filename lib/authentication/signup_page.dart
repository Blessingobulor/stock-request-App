import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';


// SignupPage is a StatefulWidget for user registration
class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  SignupPageState createState() => SignupPageState();
}

// State class for SignupPage
class SignupPageState extends State<SignupPage> {
  // Key to manage form validation state
  final _formKey = GlobalKey<FormState>();

  // User input fields
  String email = '';
  String password = '';
  String fullName = '';
  String role = 'Branch'; // Default role
  bool isLoading = false; // Loader toggle
  bool _obscurePassword = true; // Toggle password visibility

  // List of selectable roles
  final roles = ['Branch', 'Logistics', 'Store', 'Admin'];

  // Function to handle user signup
  Future<void> signUpUser() async {
    // Validate form before proceeding
    if (_formKey.currentState!.validate()) {
      setState(() => isLoading = true); // Show loader

      try {
        // Attempt signup via Supabase auth
        final res = await Supabase.instance.client.auth.signUp(
          email: email.trim(),
          password: password,
          data: {'full_name': fullName, 'role': role}, // Additional user metadata
        );

        // If widget is no longer mounted, exit early
        if (!mounted) return;

        final user = res.user; // Get signed-up user

        if (user != null) {
          // Insert new user into 'users' table with additional info
          await Supabase.instance.client.from('users').insert({
            'id': user.id,
            'first_name': fullName,
            'email_address': email.trim(),
            'role': role,
            'created_at': DateTime.now().toIso8601String(),
            'last_signin': null, // Initial login time is null
          });

          if (!mounted) return;

          // Show success message and redirect to login page
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Signup successful. Check email for verification.'),
              backgroundColor: Color(0xFF009688),
            ),
          );
          Navigator.pushReplacementNamed(context, '/login');
        } else {
          // Handle unexpected error
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Signup failed. Please try again.')),
          );
        }
      } catch (e) {
        // Catch and display signup errors
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));
      }

      if (!mounted) return;
      setState(() => isLoading = false); // Hide loader
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0F2F1), // Light teal background
      body: SafeArea(
        child: Stack(
          children: [
            // Back button at top-left corner
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Color(0xFF009688)),
                  onPressed: () {
                    // Navigate to login page
                    Navigator.pushReplacementNamed(context, '/login');
                  },
                ),
              ),
            ),
            // Main signup form
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 40,
                ),
                child: Form(
                  key: _formKey, // Form key for validation
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Icon at top
                      const Icon(
                        Icons.person_add,
                        size: 80,
                        color: Color(0xFF009688),
                      ),
                      const SizedBox(height: 20),
                      // Page title
                      const Text(
                        'Create Your Account',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF00796B),
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Full Name field
                      _buildInputField(
                        label: 'Full Name',
                        icon: Icons.person,
                        onChanged: (val) => fullName = val,
                        validator: (val) => val == null || val.trim().isEmpty
                            ? 'Full name is required'
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // Email field
                      _buildInputField(
                        label: 'Email',
                        icon: Icons.email,
                        onChanged: (val) => email = val,
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Email is required';
                          }
                          final emailRegex = RegExp(r'\S+@\S+\.\S+');
                          if (!emailRegex.hasMatch(val)) {
                            return 'Enter a valid email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Password field with visibility toggle
                      TextFormField(
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                            onPressed: () {
                              // Toggle password visibility
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        validator: (val) => val == null || val.length < 6
                            ? 'Password must be at least 6 characters'
                            : null,
                        onChanged: (val) => password = val,
                      ),
                      const SizedBox(height: 16),

                      // Role dropdown
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade400),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: DropdownButtonFormField<String>(
                          initialValue: role,
                          decoration: const InputDecoration(
                            labelText: 'Select Role',
                            border: InputBorder.none,
                            prefixIcon: Icon(Icons.work),
                          ),
                          icon: const Icon(Icons.arrow_drop_down),
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 16,
                          ),
                          dropdownColor: Colors.white,
                          onChanged: (val) => setState(() => role = val!),
                          items: roles
                              .map(
                                (r) => DropdownMenuItem<String>(
                                  value: r,
                                  child: Text(r),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 30),

                      // Signup button with loading indicator
                      ElevatedButton(
                        onPressed: isLoading ? null : signUpUser,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF009688),
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: isLoading
                            ? const SpinKitThreeBounce(
                                color: Colors.white,
                                size: 20.0,
                              )
                            : const Text(
                                'Sign Up',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                      const SizedBox(height: 12),


                      // Login link if already have an account
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text("Already have an account? "),
                          GestureDetector(
                            onTap: () => Navigator.pushNamed(context, '/login'),
                            child: const Text(
                              "Login",
                              style: TextStyle(
                                color: Color(0xFF009688),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Custom reusable method for building input fields
  Widget _buildInputField({
    required String label,
    required IconData icon,
    required void Function(String)? onChanged,
    required String? Function(String?) validator,
    bool obscureText = false,
  }) {
    return TextFormField(
      obscureText: obscureText,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
      validator: validator,
      onChanged: onChanged,
    );
  }
}
