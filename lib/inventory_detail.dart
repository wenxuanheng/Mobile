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
        backgroundColor: Theme.of(context).cardColor,
        title: Text(
          'Success',
          style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
        ),
        content: Text(
          'Update Successful',
          style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close the alert
              Navigator.pop(context); // Navigate back to InventoryScreen
            },
            child: Text(
              'OK',
              style: TextStyle(color: Theme.of(context).primaryColor),
            ),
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
        backgroundColor: Theme.of(context).cardColor,
        title: Text(
          'Update Prices',
          style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _stockPriceController,
                decoration: InputDecoration(
                  labelText: 'Stock Price (per unit)',
                  labelStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
                  filled: true,
                  fillColor: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF2A2A2A)
                      : Colors.white,
                ),
                style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _marketPriceController,
                decoration: InputDecoration(
                  labelText: 'Market Price (per unit)',
                  labelStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
                  filled: true,
                  fillColor: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF2A2A2A)
                      : Colors.white,
                ),
                style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
            ),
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
            child: Text(
              'Update',
              style: TextStyle(color: Theme.of(context).primaryColor),
            ),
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
        backgroundColor: Theme.of(context).cardColor,
        title: Text(
          'Increase Quantity',
          style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _quantityController,
                decoration: InputDecoration(
                  labelText: 'Quantity to Increase',
                  labelStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
                  filled: true,
                  fillColor: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF2A2A2A)
                      : Colors.white,
                ),
                style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
            ),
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
            child: Text(
              'Increase',
              style: TextStyle(color: Theme.of(context).primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteItem(BuildContext context) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        title: Text(
          'Confirm Delete',
          style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
        ),
        content: Text(
          'Are you sure you want to delete this item?',
          style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
            ),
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
            child: Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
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
            color: Theme.of(context).textTheme.headlineMedium?.color,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Theme.of(context).textTheme.headlineMedium?.color),
          onPressed: () => Navigator.pop(context),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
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
              style: TextStyle(fontSize: 18, color: Theme.of(context).textTheme.headlineMedium?.color),
            ),
            SizedBox(height: 8),
            Text(
              'Quantity: ${widget.item['quantity']?.toString() ?? '0'}',
              style: TextStyle(fontSize: 16, color: Theme.of(context).textTheme.headlineMedium?.color),
            ),
            SizedBox(height: 8),
            Text(
              'Stock Price (per unit): ${widget.item['stockPrice']?.toString() ?? '0.00'}',
              style: TextStyle(fontSize: 16, color: Theme.of(context).textTheme.headlineMedium?.color),
            ),
            SizedBox(height: 8),
            Text(
              'Market Price (per unit): ${widget.item['marketPrice']?.toString() ?? '0.00'}',
              style: TextStyle(fontSize: 16, color: Theme.of(context).textTheme.headlineMedium?.color),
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
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Increase Quantity'),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () => _deleteItem(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Delete'),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () => _updatePrices(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Update Prices'),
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