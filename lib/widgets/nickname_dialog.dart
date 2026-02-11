import 'package:flutter/material.dart';
import '../services/database_service.dart';

class NicknameDialog extends StatefulWidget {
  const NicknameDialog({super.key});

  @override
  State<NicknameDialog> createState() => _NicknameDialogState();
}

class _NicknameDialogState extends State<NicknameDialog> {
  final _controller = TextEditingController();
  bool _isLoading = false;

  void _save() async {
    if (_controller.text.trim().isEmpty) return;
    setState(() => _isLoading = true);
    await DatabaseService().updateUserProfile(_controller.text.trim());
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false, // Prevent closing without entering
      child: AlertDialog(
        title: const Text("Welcome!"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Please enter a nickname/username to continue."),
            const SizedBox(height: 10),
            TextField(
              controller: _controller,
              decoration: const InputDecoration(
                labelText: "Nickname",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          if (_isLoading)
            const CircularProgressIndicator()
          else
            ElevatedButton(
              onPressed: _save,
              child: const Text("Get Started"),
            ),
        ],
      ),
    );
  }
}