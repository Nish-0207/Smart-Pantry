import 'package:flutter/material.dart';
import '../models/pantry_item.dart';
import '../services/database_service.dart';
import '../widgets/pantry_tile.dart';
import '../widgets/add_item_dialog.dart';
import '../widgets/nickname_dialog.dart';
import 'profile_screen.dart';
import 'history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseService _db = DatabaseService();

  @override
  void initState() {
    super.initState();
    // Check for nickname on startup
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      bool hasNick = await _db.hasNickname();
      if (!hasNick && mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const NicknameDialog(),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("My Pantry"),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.history),
          tooltip: "History",
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen())),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
            },
          )
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showDialog(
          context: context,
          builder: (context) => const AddItemDialog(),
        ),
        label: const Text("Scan / Add"),
        icon: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<PantryItem>>(
        stream: _db.getItems(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          final items = snapshot.data ?? [];

          if (items.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.kitchen_outlined, size: 64, color: Colors.grey),
                  SizedBox(height: 10),
                  Text("Your pantry is empty!"),
                ],
              ),
            );
          }

          items.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));

          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: items.length,
            itemBuilder: (context, index) {
              return PantryTile(item: items[index]);
            },
          );
        },
      ),
    );
  }
}