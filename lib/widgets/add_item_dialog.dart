import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/pantry_item.dart';
import '../services/database_service.dart';
import '../services/ocr_service.dart';

class AddItemDialog extends StatefulWidget {
  final PantryItem? itemToEdit;

  const AddItemDialog({super.key, this.itemToEdit});

  @override
  State<AddItemDialog> createState() => _AddItemDialogState();
}

class _AddItemDialogState extends State<AddItemDialog> {
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  late DateTime _selectedDate;
  String _selectedCurrency = '₹'; // Default
  
  final OcrService _ocrService = OcrService();
  bool _isLoading = false;
  
  // Available currencies for Dropdown
  final List<String> _currencies = ['₹', '\$', '€', '£'];

  @override
  void initState() {
    super.initState();
    if (widget.itemToEdit != null) {
      _nameController.text = widget.itemToEdit!.name;
      _priceController.text = widget.itemToEdit!.price.toString();
      _selectedDate = widget.itemToEdit!.expiryDate;
      _selectedCurrency = widget.itemToEdit!.currency;
    } else {
      _selectedDate = DateTime.now().add(const Duration(days: 7));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _ocrService.dispose();
    super.dispose();
  }

  Future<void> _scanFromCamera() async {
    setState(() => _isLoading = true);
    
    final Map<String, dynamic> data = await _ocrService.scanReceipt();
    
    if (mounted) {
      setState(() {
        _isLoading = false;
        
        if (data['price'] != null) {
          _priceController.text = data['price'].toString();
        }
        
        // If OCR detected a currency, use it. Otherwise keep default/current.
        if (data['currency'] != null && _currencies.contains(data['currency'])) {
          _selectedCurrency = data['currency'];
        }
        
        if (data['date'] != null) {
          _selectedDate = data['date'];
        }
      });
      
      String msg = "";
      if (data['price'] != null) msg += "Price found. ";
      if (data['date'] != null) msg += "Date found.";
      if (msg.isEmpty) msg = "Could not detect details.";
      
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _saveItem() {
    if (_nameController.text.isEmpty) return;

    final id = widget.itemToEdit?.id ?? const Uuid().v4();
    
    final item = PantryItem(
      id: id,
      name: _nameController.text,
      expiryDate: _selectedDate,
      price: double.tryParse(_priceController.text) ?? 0.0,
      currency: _selectedCurrency,
      note: widget.itemToEdit?.note, // Preserve note if editing
    );

    final db = DatabaseService();
    if (widget.itemToEdit != null) {
      db.updateItem(item);
    } else {
      db.addItem(item);
    }
    
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.itemToEdit != null ? "Edit Item" : "Add New Item"),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isLoading) 
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 8),
                    Text("Scanning image..."),
                  ],
                ),
              ),
              
            if (widget.itemToEdit == null && !_isLoading)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _scanFromCamera,
                  icon: const Icon(Icons.camera_alt),
                  label: const Text("Scan Receipt / Label"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[50],
                    foregroundColor: Colors.green[800],
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            const SizedBox(height: 15),

            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: "Product Name", border: OutlineInputBorder()),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 12),
            
            // Price Row with Currency Dropdown
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedCurrency,
                      items: _currencies.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value, style: const TextStyle(fontSize: 18)),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setState(() {
                          _selectedCurrency = newValue!;
                        });
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _priceController,
                    decoration: const InputDecoration(
                      labelText: "Price",
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("Expires: ${DateFormat('MM/dd/yyyy').format(_selectedDate)}"),
                TextButton(onPressed: _pickDate, child: const Text("Change")),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
        ElevatedButton(onPressed: _saveItem, child: const Text("Save")),
      ],
    );
  }
}