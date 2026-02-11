import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.green[50],
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.kitchen, size: 100, color: Colors.green),
              const SizedBox(height: 30),
              const Text(
                "Smart Pantry",
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.green),
              ),
              const SizedBox(height: 10),
              const Text(
                "Track your groceries & reduce waste",
                style: TextStyle(fontSize: 16, color: Colors.black54),
              ),
              const SizedBox(height: 50),
              
              // Google Sign In Button
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  elevation: 2,
                ),
                icon: const Icon(Icons.login, color: Colors.blue),
                label: const Text("Sign in with Google"),
                onPressed: () async {
                   await AuthService().signInWithGoogle();
                   // The stream in main.dart will handle the navigation upon success
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}