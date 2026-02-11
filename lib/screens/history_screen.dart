import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Item History"),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: "Used/Consumed"),
            Tab(text: "Deleted"),
          ],
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: DatabaseService().getHistoryStream(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final allDocs = snapshot.data!.docs;
          
          final usedItems = allDocs.where((d) => d['action'] == 'Used').toList();
          final deletedItems = allDocs.where((d) => d['action'] == 'Deleted').toList();

          return TabBarView(
            controller: _tabController,
            children: [
              _buildList(usedItems),
              _buildList(deletedItems),
            ],
          );
        },
      ),
    );
  }

  Widget _buildList(List<QueryDocumentSnapshot> docs) {
    if (docs.isEmpty) return const Center(child: Text("No items found"));

    return ListView.builder(
      itemCount: docs.length,
      itemBuilder: (context, index) {
        final data = docs[index].data() as Map<String, dynamic>;
        final date = (data['archivedAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: ListTile(
            leading: Icon(
               data['action'] == 'Deleted' ? Icons.delete : Icons.check_circle,
               color: data['action'] == 'Deleted' ? Colors.red : Colors.green,
            ),
            title: Text(data['name']),
            subtitle: Text("${data['action']} by ${data['actionBy']} on ${DateFormat('MM/dd').format(date)}"),
            trailing: Text("\$${data['price']}"),
          ),
        );
      },
    );
  }
}