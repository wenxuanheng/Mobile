import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class InventoryDetailScreen extends StatefulWidget {
  final Map<String, dynamic> item;
  final String docId;

  const InventoryDetailScreen({super.key, required this.item, required this.docId});

  @override
  State<InventoryDetailScreen> createState() => _InventoryDetailScreenState();
}

class _InventoryDetailScreenState extends State<InventoryDetailScreen> {
  late TextEditingController _stockPriceController;
  late TextEditingController _marketPriceController;
  late TextEditingController _quantityController;

  @override
  void initState() {
    super.initState();
    _stockPriceController = TextEditingController();
    _marketPriceController = TextEditingController();
    _quantityController = TextEditingController();
  }

  @override
  void dispose() {
    _stockPriceController.dispose();
    _marketPriceController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  Future<void> _showUpdateSuccessAlert(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Success'),
        content: Text('Update Successful'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close the alert
              Navigator.pop(context); // Navigate back to InventoryScreen
            },
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _updatePrices(BuildContext context) async {
    _stockPriceController.text = widget.item['stockPrice']?.toString() ?? '0.00';
    _marketPriceController.text = widget.item['marketPrice']?.toString() ?? '0.00';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Update Prices'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _stockPriceController,
                decoration: InputDecoration(labelText: 'Stock Price (per unit)'),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
              ),
              TextField(
                controller: _marketPriceController,
                decoration: InputDecoration(labelText: 'Market Price (per unit)'),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (_stockPriceController.text.isEmpty || _marketPriceController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Both fields are required!')),
                );
                return;
              }
              try {
                await FirebaseFirestore.instance.collection('Inventory').doc(widget.docId).update({
                  'stockPrice': double.parse(_stockPriceController.text),
                  'marketPrice': double.parse(_marketPriceController.text),
                });
                Navigator.pop(context); // Close the dialog
                await _showUpdateSuccessAlert(context); // Show alert and navigate back
              } catch (e) {
                debugPrint('❌ Failed to update prices: $e');
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
            child: Text('Update'),
          ),
        ],
      ),
    );
  }

  Future<void> _increaseQuantity(BuildContext context) async {
    _quantityController.clear(); // Clear previous value

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Increase Quantity'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _quantityController,
                decoration: InputDecoration(labelText: 'Quantity to Increase'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (_quantityController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Quantity is required!')),
                );
                return;
              }
              try {
                final currentQuantity = widget.item['quantity'] ?? 0;
                final increaseAmount = int.parse(_quantityController.text);
                await FirebaseFirestore.instance.collection('Inventory').doc(widget.docId).update({
                  'quantity': currentQuantity + increaseAmount,
                });
                Navigator.pop(context); // Close the dialog
                await _showUpdateSuccessAlert(context); // Show alert and navigate back
              } catch (e) {
                debugPrint('❌ Failed to increase quantity: $e');
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
            child: Text('Increase'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteItem(BuildContext context) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Confirm Delete'),
        content: Text('Are you sure you want to delete this item?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await FirebaseFirestore.instance.collection('Inventory').doc(widget.docId).delete();
                Navigator.pop(context); // Close confirm dialog
                Navigator.pop(context); // Return to previous screen
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Item deleted successfully!')),
                );
              } catch (e) {
                debugPrint('❌ Failed to delete item: $e');
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
            child: Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.item['partNumber'] ?? 'N/A',
          style: TextStyle(
            color: Color(0xFF0D141C),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Color(0xFF0D141C)),
          onPressed: () => Navigator.pop(context),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  widget.item['imageUrl'] ?? 'assets/images/placeholder.jpg',
                  width: 200,
                  height: 200,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 200,
                    height: 200,
                    color: Colors.grey,
                    child: Text('Error: $error'), // Debug error
                  ),
                ),
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Name: ${widget.item['name'] ?? 'Unknown'}',
              style: TextStyle(fontSize: 18, color: Colors.black),
            ),
            SizedBox(height: 8),
            Text(
              'Quantity: ${widget.item['quantity']?.toString() ?? '0'}',
              style: TextStyle(fontSize: 16, color: Colors.black),
            ),
            SizedBox(height: 8),
            Text(
              'Stock Price (per unit): ${widget.item['stockPrice']?.toString() ?? '0.00'}',
              style: TextStyle(fontSize: 16, color: Colors.black),
            ),
            SizedBox(height: 8),
            Text(
              'Market Price (per unit): ${widget.item['marketPrice']?.toString() ?? '0.00'}',
              style: TextStyle(fontSize: 16, color: Colors.black),
            ),
            SizedBox(height: 16),
            Expanded(
              child: Align(
                alignment: Alignment.bottomRight,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ElevatedButton(
                      onPressed: () => _increaseQuantity(context),
                      child: Text('Increase Quantity'),
                    ),
                    SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () => _deleteItem(context),
                      child: Text('Delete'),
                    ),
                    SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () => _updatePrices(context),
                      child: Text('Update Prices'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}