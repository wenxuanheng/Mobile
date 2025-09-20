import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // For date formatting
import 'firebase_invoice_service.dart'; // Import Firebase service
import 'inventory_service.dart'; // Import inventory service
import 'package:cloud_firestore/cloud_firestore.dart';
import 'currency.dart';
import 'settings.dart';
import 'invoice_validation.dart'; // Import validation service

// Define a callback type for when an invoice is generated
typedef OnInvoiceGenerated = void Function(Map<String, dynamic> newInvoice);

class GenerateInvoiceScreen extends StatefulWidget {
  // Callback to pass the new invoice back to the parent screen (InvoiceScreen)
  final OnInvoiceGenerated onInvoiceGenerated;

  const GenerateInvoiceScreen({super.key, required this.onInvoiceGenerated});

  @override
  _GenerateInvoiceScreenState createState() => _GenerateInvoiceScreenState();
}

class _GenerateInvoiceScreenState extends State<GenerateInvoiceScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers for text input fields
  final TextEditingController _invoiceIdController = TextEditingController();
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _customerEmailController = TextEditingController();
  final TextEditingController _customerAddressController = TextEditingController();
  final TextEditingController _customerPhoneController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  // Dates
  DateTime? _issueDate;
  DateTime? _dueDate;

  // Line items for the invoice
  List<Map<String, dynamic>> _lineItems = [];

  // Financial calculations
  double _subtotal = 0.0;
  final _taxesRate = 0.06;
  double _taxesAmount = 0.0;
  double _discountRate = 0.0; // Example discount rate (0%)
  double _discountAmount = 0.0;
  double _totalAmount = 0.0;

  // Loading state
  bool _isGenerating = false;
  bool _isLoadingInventory = false;
  List<Map<String, dynamic>> _inventoryItems = [];
  String? _selectedCustomerId;

  @override
  void initState() {
    super.initState();
    // Initialize with a default line item
    _addLineItem();
    // Auto-generate a simple invoice ID for demonstration
    _invoiceIdController.text = '#INV-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';
    // Load inventory items
    _loadInventoryItems();
  }

  @override
  void dispose() {
    // Dispose controllers to prevent memory leaks
    _invoiceIdController.dispose();
    _customerNameController.dispose();
    _customerEmailController.dispose();
    _customerAddressController.dispose();
    _customerPhoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // Load inventory items
  Future<void> _loadInventoryItems() async {
    try {
      setState(() {
        _isLoadingInventory = true;
      });

      final items = await InventoryService.getAllInventoryItems();
      setState(() {
        _inventoryItems = items;
        _isLoadingInventory = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingInventory = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading inventory: $e')),
        );
      }
    }
  }

  // Method to add a new line item row
  void _addLineItem() {
    setState(() {
      _lineItems.add({
        'selectedItem': null, // Selected inventory item
        'quantity': 1, // Default quantity
        'unitPrice': 0.0, // Default price
        'totalPrice': 0.0, // Calculated total
      });
      _calculateTotals(); // Recalculate totals after adding
    });
  }

  // Select a customer from existing Customers collection
  Future<void> _selectCustomer() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('customers')
        .orderBy('name')
        .get();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          'Select Customer',
          style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: snapshot.docs.isEmpty
              ? Center(
            child: Text(
              'No customers found',
              style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
            ),
          )
              : ListView.builder(
            itemCount: snapshot.docs.length,
            itemBuilder: (ctx, index) {
              final doc = snapshot.docs[index];
              final data = doc.data();
              final name = (data['name'] ?? '').toString();
              final phone = (data['phone'] ?? '').toString();
              final email = (data['email'] ?? '').toString();
              final address = (data['address'] ?? '').toString();
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: Theme.of(context).primaryColor,
                  child: Icon(
                    Icons.person,
                    color: Colors.white,
                  ),
                ),
                title: Text(
                  name,
                  style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
                ),
                subtitle: Text(
                  phone.isNotEmpty ? phone : 'No phone',
                  style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
                ),
                onTap: () {
                  setState(() {
                    _selectedCustomerId = doc.id;
                    _customerNameController.text = name;
                    if (email.isNotEmpty) _customerEmailController.text = email;
                    if (address.isNotEmpty) _customerAddressController.text = address;
                    if (phone.isNotEmpty) _customerPhoneController.text = phone;
                  });
                  Navigator.of(context).pop();
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Close',
              style: TextStyle(color: Theme.of(context).primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  // Method to remove a line item row
  void _removeLineItem(int index) {
    setState(() {
      _lineItems.removeAt(index);
      _calculateTotals(); // Recalculate totals after removing
    });
  }

  // Method to select inventory item for a line item
  void _selectInventoryItem(int lineItemIndex) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          'Select Inventory Item',
          style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: _isLoadingInventory
              ? Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
            ),
          )
              : _inventoryItems.isEmpty
              ? Center(
            child: Text(
              'No inventory items available',
              style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
            ),
          )
              : ListView.builder(
            itemCount: _inventoryItems.length,
            itemBuilder: (context, index) {
              final item = _inventoryItems[index];
              return ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Image.asset(
                    item['imageUrl'] ?? 'assets/images/Tire.jpg',
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 40,
                      height: 40,
                      color: Colors.grey,
                      child: Icon(
                        Icons.image,
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      ),
                    ),
                  ),
                ),
                title: Text(
                  item['name'] ?? 'Unknown',
                  style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
                ),
                subtitle: Text(
                  '${item['partNumber']} - Qty: ${item['quantity']}',
                  style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
                ),
                trailing: Text(
                  formatWithCurrency(context, item['marketPrice']?.toDouble() ?? 0.0),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).textTheme.headlineMedium?.color,
                  ),
                ),
                onTap: () {
                  setState(() {
                    _lineItems[lineItemIndex]['selectedItem'] = item;
                    _lineItems[lineItemIndex]['unitPrice'] = (item['marketPrice'] ?? 0.0).toDouble();
                    _lineItems[lineItemIndex]['totalPrice'] =
                        (_lineItems[lineItemIndex]['quantity'] as int) *
                            (_lineItems[lineItemIndex]['unitPrice'] as double);
                  });
                  _calculateTotals();
                  Navigator.pop(context);
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: Theme.of(context).primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  // Method to calculate discount based on cost thresholds
  double _calculateDiscountRate(double subtotal) {
    if (subtotal >= 1000) {
      return 0.20; // 20% discount for 1000 and above
    } else if (subtotal >= 750) {
      return 0.15; // 15% discount for 750 and above
    } else if (subtotal >= 500) {
      return 0.10; // 10% discount for 500 and above
    } else if (subtotal >= 250) {
      return 0.05; // 5% discount for 250 and above
    } else {
      return 0.0; // No discount below 250
    }
  }

  // Method to calculate subtotal, taxes, discount, and total
  void _calculateTotals() {
    double currentSubtotal = 0.0;
    for (var item in _lineItems) {
      final quantity = item['quantity'] as int? ?? 0;
      final unitPrice = item['unitPrice'] as double? ?? 0.0;
      final totalPrice = quantity * unitPrice;
      item['totalPrice'] = totalPrice;
      currentSubtotal += totalPrice;
    }

    setState(() {
      _subtotal = currentSubtotal;
      _taxesAmount = _subtotal * _taxesRate;
      _discountRate = _calculateDiscountRate(_subtotal); // Calculate discount rate based on subtotal
      _discountAmount = _subtotal * _discountRate; // Apply discount on subtotal
      _totalAmount = _subtotal + _taxesAmount - _discountAmount;
    });
  }

  // Function to pick a date
  Future<void> _selectDate(BuildContext context, bool isIssueDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF3D98F4), // Header background color
              onPrimary: Colors.white, // Header text color
              onSurface: Color(0xFF0D141C), // Body text color
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF3D98F4), // Button text color
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        if (isIssueDate) {
          _issueDate = picked;
        } else {
          _dueDate = picked;
        }
      });
    }
  }

  // Function to handle invoice generation
  Future<void> _generateInvoice() async {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save(); // Save all form fields

      // Comprehensive validation using the validation service
      final validations = InvoiceValidation.validateInvoice(
        customerName: _customerNameController.text,
        customerEmail: _customerEmailController.text,
        customerPhone: _customerPhoneController.text,
        customerAddress: _customerAddressController.text,
        invoiceId: _invoiceIdController.text,
        issueDate: _issueDate,
        dueDate: _dueDate,
        lineItems: _lineItems,
        notes: _notesController.text,
      );

      // Check if all validations pass
      if (!InvoiceValidation.isValid(validations)) {
        final firstError = InvoiceValidation.getFirstError(validations);
        if (firstError != null) {
          InvoiceValidation.showValidationErrorDialog(context, firstError);
        }
        return;
      }

      setState(() {
        _isGenerating = true;
      });

      try {
        // Ensure customer exists in Customers collection; create or update if needed
        String? customerId = _selectedCustomerId;
        final String customerName = _customerNameController.text.trim();
        final String customerPhone = _customerPhoneController.text.trim();
        final String customerEmail = _customerEmailController.text.trim();
        final String customerAddress = _customerAddressController.text.trim();

        // If no selected customer, try to find by name+phone; otherwise create new
        if (customerId == null && customerName.isNotEmpty) {
          Query query = FirebaseFirestore.instance
              .collection('customers')
              .where('name', isEqualTo: customerName);
          if (customerPhone.isNotEmpty) {
            query = query.where('phone', isEqualTo: customerPhone);
          }

          final existing = await query.limit(1).get();
          if (existing.docs.isNotEmpty) {
            // Use existing and merge additional contact info if provided
            final doc = existing.docs.first;
            customerId = doc.id;
            await doc.reference.set({
              if (customerEmail.isNotEmpty) 'email': customerEmail,
              if (customerAddress.isNotEmpty) 'address': customerAddress,
              if (customerPhone.isNotEmpty) 'phone': customerPhone,
            }, SetOptions(merge: true));
          } else {
            // Create a new customer entry
            final newDoc = await FirebaseFirestore.instance.collection('customers').add({
              'name': customerName,
              if (customerPhone.isNotEmpty) 'phone': customerPhone,
              if (customerEmail.isNotEmpty) 'email': customerEmail,
              if (customerAddress.isNotEmpty) 'address': customerAddress,
              'createdAt': FieldValue.serverTimestamp(),
            });
            customerId = newDoc.id;
          }
        }

        final symbol = currencySymbol(context);
        // Construct the new invoice data map
        final newInvoice = {
          'invoiceId': _invoiceIdController.text, // Keep original invoice ID for display
          'customerId': customerId,
          'customerName': _customerNameController.text,
          'customerAddress': _customerAddressController.text,
          'customerEmail': _customerEmailController.text,
          'customerPhone': _customerPhoneController.text,
          'amount': '$symbol${_totalAmount.toStringAsFixed(2)}', // Formatted for display
          'issueDate': _issueDate != null ? DateFormat('yyyy-MM-dd').format(_issueDate!) : 'N/A',
          'dueDate': _dueDate != null ? DateFormat('yyyy-MM-dd').format(_dueDate!) : 'N/A',
          'status': 'Draft', // Default status for newly generated invoices
          'subtotal': '$symbol${_subtotal.toStringAsFixed(2)}',
          'taxes': '$symbol${_taxesAmount.toStringAsFixed(2)}',
          'discount': '$symbol${_discountAmount.toStringAsFixed(2)}',
          'discountRate': _discountRate, // Store the discount rate as a decimal
          'discountPercentage': '${(_discountRate * 100).toStringAsFixed(0)}%', // Store as percentage string
          'totalAmount': '$symbol${_totalAmount.toStringAsFixed(2)}',
          'notes': _notesController.text,
          'lineItems': _lineItems.map((item) {
            final selectedItem = item['selectedItem'] as Map<String, dynamic>?;
            final quantity = item['quantity'] as int? ?? 0;
            final unitPrice = item['unitPrice'] as double? ?? 0.0;
            final totalPrice = item['totalPrice'] as double? ?? 0.0;

            return {
              'itemName': selectedItem?['name'] ?? 'Custom Item',
              'partNumber': selectedItem?['partNumber'] ?? '',
              'quantity': quantity.toString(),
              'unitPrice': '$symbol${unitPrice.toStringAsFixed(2)}',
              'totalPrice': '$symbol${totalPrice.toStringAsFixed(2)}',
              'inventoryItemId': selectedItem?['id'],
            };
          }).toList(),
          'payments': [], // Initialize empty payments list
        };

        // Save to Firebase and get the document ID
        final firebaseInvoiceId = await FirebaseInvoiceService.createInvoice(newInvoice);

        // Add the Firebase document ID to the invoice data
        newInvoice['id'] = firebaseInvoiceId;

        // Call the callback to pass the new invoice data back
        widget.onInvoiceGenerated(newInvoice);

        // Show a success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Invoice generated successfully!')),
          );
        }

        // Pop the screen after generation
        if (mounted) {
          Navigator.of(context).pop();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error generating invoice: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isGenerating = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        title: Text(
          'Generate Invoice',
          style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Theme.of(context).textTheme.headlineMedium?.color),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Invoice Details'),
              _buildTextField(
                controller: _invoiceIdController,
                labelText: 'Invoice ID',
                readOnly: true, // Auto-generated
              ),
              _buildTextField(
                controller: _customerNameController,
                labelText: 'Customer Name',
                validator: InvoiceValidation.validateCustomerName,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _selectCustomer,
                  icon: const Icon(Icons.person_search, color: Color(0xFF3D98F4)),
                  label: const Text(
                    'Pick from Customers',
                    style: TextStyle(color: Color(0xFF3D98F4), fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              _buildTextField(
                controller: _customerPhoneController,
                labelText: 'Customer Phone',
                keyboardType: TextInputType.phone,
                validator: InvoiceValidation.validateCustomerPhone,
              ),
              _buildTextField(
                controller: _customerEmailController,
                labelText: 'Customer Email',
                keyboardType: TextInputType.emailAddress,
                validator: InvoiceValidation.validateCustomerEmail,
              ),
              _buildTextField(
                controller: _customerAddressController,
                labelText: 'Customer Address',
                maxLines: 3,
                validator: InvoiceValidation.validateCustomerAddress,
              ),
              const SizedBox(height: 16),

              _buildSectionTitle('Dates'),
              _buildDateSelectionField(
                context,
                'Issue Date',
                _issueDate,
                    () => _selectDate(context, true),
              ),
              _buildDateSelectionField(
                context,
                'Due Date',
                _dueDate,
                    () => _selectDate(context, false),
              ),
              const SizedBox(height: 16),

              _buildSectionTitle('Line Items'),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _lineItems.length,
                itemBuilder: (context, index) {
                  return _buildLineItemRow(index);
                },
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _addLineItem,
                  icon: const Icon(Icons.add, color: Color(0xFF3D98F4)),
                  label: const Text(
                    'Add Item',
                    style: TextStyle(color: Color(0xFF3D98F4), fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              _buildSectionTitle('Summary'),
              _buildSummaryRow('Subtotal:', _subtotal),
              _buildSummaryRow('Taxes (${(_taxesRate * 100).toStringAsFixed(0)}%):', _taxesAmount),
              _buildSummaryRow('Discount (${(_discountRate * 100).toStringAsFixed(0)}%):', _discountAmount),
              if (_discountAmount > 0) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF4CAF50).withValues(alpha: 0.15)
                        : const Color(0xFF4CAF50).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF4CAF50).withValues(alpha: 0.4)
                          : const Color(0xFF4CAF50).withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.local_offer, color: Color(0xFF4CAF50), size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'You saved ${formatWithCurrency(context, _discountAmount)}!',
                          style: const TextStyle(
                            color: Color(0xFF4CAF50),
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              _buildSummaryRow('Total Amount:', _totalAmount, isBold: true, fontSize: 18),
              const SizedBox(height: 16),

              _buildSectionTitle('Notes'),
              _buildTextField(
                controller: _notesController,
                labelText: 'Notes/Comments',
                maxLines: 5,
                keyboardType: TextInputType.multiline,
                validator: InvoiceValidation.validateNotes,
              ),
              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isGenerating ? null : _generateInvoice,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3D98F4),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isGenerating
                      ? const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      SizedBox(width: 12),
                      Text(
                        'Generating...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  )
                      : const Text(
                    'Generate Invoice',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // Helper for section titles
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0, top: 8.0),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).textTheme.headlineMedium?.color,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // Helper for text input fields
  Widget _buildTextField({
    required TextEditingController controller,
    required String labelText,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    bool readOnly = false,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        readOnly: readOnly,
        validator: validator,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: labelText,
          labelStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
          filled: true,
          fillColor: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF2A2A2A)
              : const Color(0xFFE7EDF4),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF3D98F4), width: 2),
          ),
        ),
        style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
      ),
    );
  }

  // Helper for date selection fields
  Widget _buildDateSelectionField(
      BuildContext context, String label, DateTime? date, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: GestureDetector(
        onTap: onTap,
        child: AbsorbPointer(
          child: TextFormField(
            decoration: InputDecoration(
              labelText: label,
              labelStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
              filled: true,
              fillColor: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF2A2A2A)
                  : const Color(0xFFE7EDF4),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFF3D98F4), width: 2),
              ),
              suffixIcon: Icon(Icons.calendar_today, color: Theme.of(context).textTheme.bodySmall?.color),
            ),
            controller: TextEditingController(
              text: date != null ? DateFormat(SettingsScope.of(context).datePattern).format(date) : '',
            ),
            readOnly: true,
            style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
          ),
        ),
      ),
    );
  }

  // Helper for a single line item row
  Widget _buildLineItemRow(int index) {
    final lineItem = _lineItems[index];
    final selectedItem = lineItem['selectedItem'] as Map<String, dynamic>?;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        children: [
          // Item selection row
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _selectInventoryItem(index),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF2A2A2A)
                          : const Color(0xFFE7EDF4),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: selectedItem != null ? const Color(0xFF3D98F4) : Colors.grey.shade300,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        if (selectedItem != null) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Image.asset(
                              selectedItem['imageUrl'] ?? 'assets/images/Tire.jpg',
                              width: 32,
                              height: 32,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(
                                width: 32,
                                height: 32,
                                color: Colors.grey,
                                child: const Icon(Icons.image, size: 16),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  selectedItem['name'] ?? 'Unknown',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w500,
                                    color: Theme.of(context).textTheme.headlineMedium?.color,
                                  ),
                                ),
                                Text(
                                  selectedItem['partNumber'] ?? '',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(context).textTheme.bodySmall?.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          Icon(Icons.add_shopping_cart, color: Theme.of(context).textTheme.bodySmall?.color),
                          const SizedBox(width: 8),
                          Text(
                            'Select Inventory Item',
                            style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
                          ),
                        ],
                        const Spacer(),
                        Icon(Icons.arrow_drop_down, color: Theme.of(context).textTheme.bodySmall?.color),
                      ],
                    ),
                  ),
                ),
              ),
              if (_lineItems.length > 1)
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline, color: Color(0xFFD92D20)),
                  onPressed: () => _removeLineItem(index),
                ),
            ],
          ),

          if (selectedItem != null) ...[
            const SizedBox(height: 8),
            // Quantity and price row
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quantity',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.remove, size: 16),
                            onPressed: () {
                              if (lineItem['quantity'] > 1) {
                                setState(() {
                                  lineItem['quantity'] = (lineItem['quantity'] as int) - 1;
                                });
                                _calculateTotals();
                              }
                            },
                          ),
                          Container(
                            width: 50,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? const Color(0xFF1A1A1A)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Text(
                              '${lineItem['quantity']}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context).textTheme.headlineMedium?.color,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.add, size: 16),
                            onPressed: () {
                              final availableQuantity = selectedItem['quantity'] ?? 0;
                              if (lineItem['quantity'] < availableQuantity) {
                                setState(() {
                                  lineItem['quantity'] = (lineItem['quantity'] as int) + 1;
                                });
                                _calculateTotals();
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Only $availableQuantity items available in inventory')),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Unit Price',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFF1A1A1A)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Text(
                          formatWithCurrency(context, lineItem['unitPrice'].toDouble()),
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: Theme.of(context).textTheme.headlineMedium?.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total',
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF3D98F4).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF3D98F4).withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          formatWithCurrency(context, lineItem['totalPrice'].toDouble()),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF3D98F4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // Helper for summary rows
  Widget _buildSummaryRow(String label, double amount, {bool isBold = false, double fontSize = 16}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).textTheme.bodySmall?.color,
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
          Text(
            formatWithCurrency(context, amount),
            style: TextStyle(
              color: Theme.of(context).textTheme.headlineMedium?.color,
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}