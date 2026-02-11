import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/pantry_item.dart';
import '../services/database_service.dart';
import '../widgets/add_item_dialog.dart';

class PantryTile extends StatelessWidget {
  final PantryItem item;

  const PantryTile({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    Color statusColor = Colors.green;
    String statusText = "${item.daysRemaining} days left";

    if (item.daysRemaining < 0) {
      statusColor = Colors.grey;
      statusText = "Expired";
    } else if (item.daysRemaining == 0) {
      statusColor = Colors.redAccent;
      statusText = "Expires Today!";
    } else if (item.daysRemaining <= 3) {
      statusColor = Colors.red;
      statusText = "Expiring Soon!";
    } else if (item.daysRemaining <= 7) {
      statusColor = Colors.orange;
    }

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          radius: 25,
          backgroundColor: statusColor.withOpacity(0.15),
          child: Icon(Icons.fastfood, color: statusColor),
        ),
        title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Expires: ${DateFormat('MMM dd').format(item.expiryDate)}"),
            if (item.note != null && item.note!.isNotEmpty)
              Text("Note: ${item.note}", style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 12, color: Colors.grey)),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(statusText, style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 12)),
            // Use item.currency here
            Text("${item.currency}${item.price.toStringAsFixed(2)}"),
          ],
        ),
        onLongPress: () {
          _showOptions(context);
        },
      ),
    );
  }

  void _showOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Wrap(
        children: [
          ListTile(
            leading: const Icon(Icons.check, color: Colors.green),
            title: const Text("Mark as Used"),
            onTap: () {
              Navigator.pop(ctx);
              DatabaseService().archiveItem(item, "Used");
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit, color: Colors.blue),
            title: const Text("Edit Item"),
            onTap: () {
              Navigator.pop(ctx);
              showDialog(context: context, builder: (_) => AddItemDialog(itemToEdit: item));
            },
          ),
          ListTile(
            leading: const Icon(Icons.note_add, color: Colors.orange),
            title: const Text("Add/Edit Note"),
            onTap: () {
              Navigator.pop(ctx);
              _showNoteDialog(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete, color: Colors.red),
            title: const Text("Delete Item"),
            onTap: () {
              Navigator.pop(ctx);
              _confirmDelete(context);
            },
          ),
        ],
      ),
    );
  }

  void _showNoteDialog(BuildContext context) {
    final controller = TextEditingController(text: item.note);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Add Note"),
        content: TextField(controller: controller, decoration: const InputDecoration(hintText: "Enter note...")),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              DatabaseService().updateItemNote(item.id, controller.text);
              Navigator.pop(ctx);
            },
            child: const Text("Save"),
          )
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Item?"),
        content: const Text("This will move the item to 'Deleted' history."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              DatabaseService().archiveItem(item, "Deleted");
              Navigator.pop(ctx);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}