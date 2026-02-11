import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = DatabaseService();
    final auth = AuthService();

    return Scaffold(
      appBar: AppBar(title: const Text("My Profile")),
      body: StreamBuilder<DocumentSnapshot>(
        stream: db.getUserProfile(),
        builder: (context, userSnapshot) {
          if (!userSnapshot.hasData) return const Center(child: CircularProgressIndicator());

          final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
          final familyId = userData?['familyId'];
          final nickname = userData?['nickname'] ?? 'User';
          final photoUrl = userData?['photoUrl'];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // User Info Card
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                    child: photoUrl == null ? const Icon(Icons.person) : null,
                  ),
                  title: Text(nickname, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(auth.currentUserEmail ?? ""),
                ),
              ),
              const SizedBox(height: 20),

              if (familyId == null)
                _buildJoinCreateSection(context, db)
              else
                _buildFamilyDashboard(context, db, familyId, auth.currentUserId!),
              
              const SizedBox(height: 30),
              ElevatedButton.icon(
                onPressed: () {
                  auth.signOut();
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.logout),
                label: const Text("Sign Out"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red[50], foregroundColor: Colors.red),
              )
            ],
          );
        },
      ),
    );
  }

  Widget _buildJoinCreateSection(BuildContext context, DatabaseService db) {
    final codeController = TextEditingController();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text("Family Sync", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const Text("Link your account to share pantry items."),
        const SizedBox(height: 15),
        
        ElevatedButton(
          onPressed: () => db.createFamily(),
          child: const Text("Create New Family Group"),
        ),
        const SizedBox(height: 20),
        const Row(children: [Expanded(child: Divider()), Text(" OR "), Expanded(child: Divider())]),
        const SizedBox(height: 20),

        TextField(
          controller: codeController,
          decoration: InputDecoration(
            labelText: "Enter Family Code",
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              icon: const Icon(Icons.send),
              onPressed: () async {
                String res = await db.requestToJoinFamily(codeController.text.trim().toUpperCase());
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res)));
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFamilyDashboard(BuildContext context, DatabaseService db, String familyId, String currentUid) {
    return StreamBuilder<DocumentSnapshot>(
      stream: db.getFamilyStream(familyId),
      builder: (context, snap) {
        if (!snap.hasData) return const LinearProgressIndicator();
        if (!snap.data!.exists) return const Text("Family not found");

        final familyData = snap.data!.data() as Map<String, dynamic>;
        
        final String code = familyData['code'];
        final String adminId = familyData['adminId'];
        final List members = familyData['members'] ?? [];
        final List requests = familyData['pendingRequests'] ?? [];
        final bool isAdmin = (adminId == currentUid);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Code Display
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green)
              ),
              child: Column(
                children: [
                  const Text("Your Family Code", style: TextStyle(color: Colors.green)),
                  Text(code, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 2)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.copy, size: 16),
                        label: const Text("Copy"),
                        onPressed: () => Clipboard.setData(ClipboardData(text: code)),
                      ),
                      if (isAdmin)
                        TextButton.icon(
                          icon: const Icon(Icons.delete_forever, size: 16, color: Colors.red),
                          label: const Text("Delete Family", style: TextStyle(color: Colors.red)),
                          onPressed: () => _confirmAction(context, "Delete Family?", "This will delete all data for everyone.", () => db.deleteFamily(familyId)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Members List
            const Text("Members", style: TextStyle(fontWeight: FontWeight.bold)),
            FutureBuilder<Map<String, Map<String, dynamic>>>(
              future: db.getUserDetails(members),
              builder: (context, usersSnap) {
                if (!usersSnap.hasData) return const SizedBox.shrink();
                return Column(
                  children: members.map((uid) {
                    final user = usersSnap.data![uid];
                    final String name = user?['nickname'] ?? 'Unknown';
                    final String? pic = user?['photoUrl'];
                    
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: pic != null ? NetworkImage(pic) : null,
                        child: pic == null ? const Icon(Icons.person) : null,
                      ),
                      title: Text(name),
                      trailing: uid == adminId 
                        ? const Chip(label: Text("Admin", style: TextStyle(fontSize: 10))) 
                        : (isAdmin 
                            ? IconButton(icon: const Icon(Icons.remove_circle_outline, color: Colors.red), onPressed: () => db.removeMember(familyId, uid)) 
                            : null),
                    );
                  }).toList(),
                );
              }
            ),

            if (!isAdmin)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: OutlinedButton(
                  onPressed: () => _confirmAction(context, "Leave Family?", "You will lose access to these items.", () => db.leaveFamily(familyId)),
                  child: const Text("Leave Family", style: TextStyle(color: Colors.red)),
                ),
              ),

            // Requests List (Only if Admin)
            if (isAdmin && requests.isNotEmpty) ...[
              const Divider(),
              const Text("Pending Requests", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
              FutureBuilder<Map<String, Map<String, dynamic>>>(
                future: db.getUserDetails(requests),
                builder: (context, usersSnap) {
                  if (!usersSnap.hasData) return const SizedBox.shrink();
                  return Column(
                    children: requests.map((uid) {
                       final user = usersSnap.data![uid];
                       final String name = user?['nickname'] ?? (user?['email'] ?? 'Unknown');
                       return ListTile(
                        title: Text(name),
                        subtitle: Text(user?['email'] ?? ''),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(icon: const Icon(Icons.check, color: Colors.green), onPressed: () => db.acceptRequest(familyId, uid)),
                            IconButton(icon: const Icon(Icons.close, color: Colors.red), onPressed: () => db.rejectRequest(familyId, uid)),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                }
              ),
            ]
          ],
        );
      },
    );
  }

  void _confirmAction(BuildContext context, String title, String content, Function action) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(onPressed: () { action(); Navigator.pop(ctx); }, child: const Text("Confirm", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }
}