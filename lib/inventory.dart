import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'inventory_detail.dart';
import 'firebase_options.dart';
import 'base_scaffold.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  // Declare all controllers as instance variables
  final _searchController = TextEditingController();
  final _partNumberController = TextEditingController();
  final _nameController = TextEditingController();
  final _quantityController = TextEditingController();
  final _stockPriceController = TextEditingController();
  final _marketPriceController = TextEditingController();
  String _sortOption = 'none';

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _searchController.clear();
    _partNumberController.clear();
    _nameController.clear();
    _quantityController.clear();
    _stockPriceController.clear();
    _marketPriceController.clear();
    _searchController.dispose();
    _partNumberController.dispose();
    _nameController.dispose();
    _quantityController.dispose();
    _stockPriceController.dispose();
    _marketPriceController.dispose();
    super.dispose();
  }

  // New helper function to check if part number already exists
  Future<bool> _checkPartNumberExists(String partNumber, String? currentName) async {
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('Inventory')
          .where('partNumber', isEqualTo: partNumber)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final existingDoc = querySnapshot.docs.first;
        final existingData = existingDoc.data() as Map<String, dynamic>;
        final existingName = existingData['name'] ?? 'Unknown';
        // If currentName is provided (e.g., for editing), allow if it's the same item
        if (currentName != null && currentName == existingName) {
          return false; // Same item, allow update
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('This code is already assigned to $existingName'),
            backgroundColor: Colors.red,
          ),
        );
        return true; // Duplicate exists
      }
      return false; // No duplicate
    } catch (e) {
      debugPrint('❌ Error checking part number: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Warning: Could not verify part number. Proceeding anyway.'),
          backgroundColor: Colors.orange,
        ),
      );
      return false;
    }
  }

  Future<void> _addItem(BuildContext context) async {
    final List<String> assetImages = [
      'assets/images/Tire.jpg',
      'assets/images/Brake_Pad.jpg',
      'assets/images/Oil_Filter.jpg',
      'assets/images/Spark_Plug.jpg',
      'assets/images/Battery.jpg',
    ];
    String? selectedImage = assetImages[0];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add New Inventory'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _partNumberController,
                decoration: InputDecoration(labelText: 'Part Number'),
              ),
              TextField(
                controller: _nameController,
                decoration: InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: _quantityController,
                decoration: InputDecoration(labelText: 'Quantity'),
                keyboardType: TextInputType.number,
              ),
              DropdownButtonFormField<String>(
                value: selectedImage,
                decoration: InputDecoration(labelText: 'Select Image'),
                items: assetImages.map((String assetPath) {
                  return DropdownMenuItem<String>(
                    value: assetPath,
                    child: Text(assetPath.split('/').last),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  selectedImage = newValue;
                  debugPrint('Selected image: $selectedImage');
                },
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
              if (_partNumberController.text.isEmpty ||
                  _nameController.text.isEmpty ||
                  _quantityController.text.isEmpty ||
                  selectedImage == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('All fields are required!')),
                );
                return;
              }

              final partNumber = _partNumberController.text.trim();
              final exists = await _checkPartNumberExists(partNumber, null); // null for add
              if (exists) {
                return; // Stop if duplicate
              }

              // Validate quantity as positive integer
              final quantity = int.tryParse(_quantityController.text);
              if (quantity == null || quantity <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Quantity must be a positive number!')),
                );
                return;
              }

              try {
                final docRef = await FirebaseFirestore.instance.collection('Inventory').add({
                  'partNumber': partNumber,
                  'name': _nameController.text.trim(),
                  'quantity': quantity,
                  'imageUrl': selectedImage!,
                  'timestamp': FieldValue.serverTimestamp(),
                });
                await showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => AlertDialog(
                    title: Text('Set Price'),
                    content: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextField(
                            controller: _stockPriceController,
                            decoration: InputDecoration(labelText: 'Stock price per unit(RM)'),
                            keyboardType: TextInputType.numberWithOptions(decimal: true),
                          ),
                          TextField(
                            controller: _marketPriceController,
                            decoration: InputDecoration(labelText: 'Market price per unit(RM)'),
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
                          if (_stockPriceController.text.isEmpty ||
                              _marketPriceController.text.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('All text fields must be filled.')),
                            );
                            return;
                          }

                          // Validate prices as positive doubles
                          final stockPrice = double.tryParse(_stockPriceController.text);
                          final marketPrice = double.tryParse(_marketPriceController.text);
                          if (stockPrice == null || stockPrice < 0 || marketPrice == null || marketPrice < 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Prices must be non-negative numbers!')),
                            );
                            return;
                          }

                          try {
                            await docRef.update({
                              'stockPrice': stockPrice,
                              'marketPrice': marketPrice,
                            });
                            Navigator.pop(context);
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Item added successfully!')),
                            );
                            // Clear controllers after successful addition
                            _partNumberController.clear();
                            _nameController.clear();
                            _quantityController.clear();
                            _stockPriceController.clear();
                            _marketPriceController.clear();
                          } catch (e) {
                            debugPrint('❌ Failed to update prices: $e');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: $e')),
                            );
                          }
                        },
                        child: Text('Add'),
                      ),
                    ],
                  ),
                );
              } catch (e) {
                debugPrint('❌ Failed to add item: $e');
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
            child: Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _showSortOptions(BuildContext context) async {
    String? sortOption = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Sort Items'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text('Low Quantity to High Quantity'),
              onTap: () {
                Navigator.pop(context, 'lowToHigh');
              },
            ),
            ListTile(
              title: Text('High Quantity to Low Quantity'),
              onTap: () {
                Navigator.pop(context, 'highToLow');
              },
            ),
            ListTile(
              title: Text('By Group (Txxx, BPxxx, OFxxx, SPxxx, BTxxx)'),
              onTap: () {
                Navigator.pop(context, 'byGroup');
              },
            ),
          ],
        ),
      ),
    );

    if (sortOption != null) {
      setState(() {
        _sortOption = sortOption;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'Inventory',
      currentIndex: 5,
      actions: [
        IconButton(
          icon: Icon(Icons.add, color: Theme.of(context).textTheme.headlineMedium?.color, size: 24),
          onPressed: () => _addItem(context),
        ),
        IconButton(
          icon: Icon(Icons.sort, color: Theme.of(context).primaryColor, size: 20),
          onPressed: () => _showSortOptions(context),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by parts number',
                hintStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
                prefixIcon: Icon(Icons.search, color: Theme.of(context).textTheme.bodySmall?.color),
                filled: true,
                fillColor: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF2A2A2A)
                    : Colors.white24,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onChanged: (value) {
                setState(() {});
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Parts',
                  style: TextStyle(
                    color: Theme.of(context).textTheme.headlineMedium?.color,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('Inventory').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  debugPrint('Firestore error: ${snapshot.error}');
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Text(
                      'No inventory items found.',
                      style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
                    ),
                  );
                }
                final inventoryItems = snapshot.data!.docs;

                // Filter by search term
                final searchTerm = _searchController.text.toLowerCase();
                var filteredItems = searchTerm.isEmpty
                    ? inventoryItems
                    : inventoryItems.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return data['partNumber']?.toLowerCase().contains(searchTerm) ?? false;
                }).toList();

                // Apply sorting based on _sortOption
                filteredItems.sort((a, b) {
                  final aData = a.data() as Map<String, dynamic>;
                  final bData = b.data() as Map<String, dynamic>;
                  final aQuantity = aData['quantity'] ?? 0;
                  final bQuantity = bData['quantity'] ?? 0;
                  final aPartNumber = aData['partNumber'] ?? '';
                  final bPartNumber = bData['partNumber'] ?? '';

                  switch (_sortOption) {
                    case 'lowToHigh':
                      return aQuantity.compareTo(bQuantity);
                    case 'highToLow':
                      return bQuantity.compareTo(aQuantity);
                    case 'byGroup':
                      final aPrefix = aPartNumber.isNotEmpty ? aPartNumber.substring(0, 2) : 'ZZ';
                      final bPrefix = bPartNumber.isNotEmpty ? bPartNumber.substring(0, 2) : 'ZZ';
                      return aPrefix.compareTo(bPrefix);
                    default:
                      return 0;
                  }
                });

                return ListView.builder(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: filteredItems.length,
                  itemBuilder: (context, index) {
                    final item = filteredItems[index].data() as Map<String, dynamic>;
                    final docId = filteredItems[index].id;
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => InventoryDetailScreen(item: item, docId: docId),
                          ),
                        );
                      },
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.asset(
                                item['imageUrl'] ?? 'assets/images/placeholder.jpg',
                                width: 56,
                                height: 56,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  width: 56,
                                  height: 56,
                                  color: Colors.grey,
                                  child: Icon(Icons.image_not_supported),
                                ),
                              ),
                            ),
                            SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['partNumber'] ?? 'N/A',
                                    style: TextStyle(
                                      color: Theme.of(context).textTheme.headlineMedium?.color,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    item['name'] ?? 'Unknown',
                                    style: TextStyle(
                                      color: Theme.of(context).primaryColor,
                                      fontSize: 14,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              item['quantity']?.toString() ?? '0',
                              style: TextStyle(
                                color: Theme.of(context).textTheme.headlineMedium?.color,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}