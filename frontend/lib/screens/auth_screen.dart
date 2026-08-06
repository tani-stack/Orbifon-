import 'package:flutter/material.dart';
import '../core/matte_theme.dart';
import 'username_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with SingleTickerProviderStateMixin {
  bool isSignIn = true;
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();
  }

  void toggleAuth() {
    setState(() {
      isSignIn = !isSignIn;
      _controller.reset();
      _controller.forward();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OrbifonMatteTheme.backgroundDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 40),
                Center(
                  child: Image.network(
                    'https://via.placeholder.com/50', // Replace with Orbifon Logo
                    color: OrbifonMatteTheme.accentPurple,
                    height: 40,
                  ),
                ),
                const SizedBox(height: 60),
                Text(
                  isSignIn ? "Sign in to Orbifon" : "Create your account",
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: OrbifonMatteTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 40),
                _buildTextField("Email address"),
                const SizedBox(height: 20),
                _buildTextField("Password", isPassword: true),
                if (!isSignIn) ...[
                  const SizedBox(height: 20),
                  _buildTextField("Confirm Password", isPassword: true),
                ],
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      if (isSignIn) {
                        // Navigate to Main Navigation
                      } else {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const UsernameScreen()),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: OrbifonMatteTheme.textPrimary,
                      foregroundColor: OrbifonMatteTheme.backgroundDark,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                    ),
                    child: Text(isSignIn ? "Log in" : "Next", style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isSignIn ? "Don't have an account?" : "Already have an account?",
                      style: const TextStyle(color: OrbifonMatteTheme.textSecondary),
                    ),
                    TextButton(
                      onPressed: toggleAuth,
                      child: Text(
                        isSignIn ? "Sign up" : "Log in",
                        style: const TextStyle(color: OrbifonMatteTheme.accentPurple, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(String label, {bool isPassword = false}) {
    return TextField(
      obscureText: isPassword,
      style: const TextStyle(color: OrbifonMatteTheme.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: OrbifonMatteTheme.textSecondary),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: OrbifonMatteTheme.borderDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: OrbifonMatteTheme.accentPurple),
        ),
        filled: true,
        fillColor: OrbifonMatteTheme.surfaceDark,
      ),
    );
  }
}
