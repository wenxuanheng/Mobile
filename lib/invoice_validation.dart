import 'package:flutter/material.dart';

/// Invoice validation service that provides comprehensive validation
/// for all invoice-related operations
class InvoiceValidation {

  /// Validates customer information
  static String? validateCustomerName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Customer name is required';
    }
    if (value.trim().length < 2) {
      return 'Customer name must be at least 2 characters';
    }
    if (value.trim().length > 100) {
      return 'Customer name must be less than 100 characters';
    }
    return null;
  }

  /// Validates customer email
  static String? validateCustomerEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Customer email is required';
    }

    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!emailRegex.hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }

    if (value.trim().length > 100) {
      return 'Email must be less than 100 characters';
    }

    return null;
  }

  /// Validates customer phone number
  static String? validateCustomerPhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Customer phone is required';
    }

    // Remove all non-digit characters for validation
    final digitsOnly = value.replaceAll(RegExp(r'[^\d]'), '');

    if (digitsOnly.length < 7) {
      return 'Phone number must be at least 7 digits';
    }

    if (digitsOnly.length > 15) {
      return 'Phone number must be less than 15 digits';
    }

    return null;
  }

  /// Validates customer address
  static String? validateCustomerAddress(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Customer address is required';
    }

    if (value.trim().length < 10) {
      return 'Address must be at least 10 characters';
    }

    if (value.trim().length > 200) {
      return 'Address must be less than 200 characters';
    }

    return null;
  }

  /// Validates invoice ID (auto-generated, no validation needed)
  static String? validateInvoiceId(String? value) {
    // Invoice ID is auto-generated, so no validation is required
    return null;
  }

  /// Validates quantity
  static String? validateQuantity(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Quantity is required';
    }

    final quantity = int.tryParse(value.trim());
    if (quantity == null) {
      return 'Please enter a valid number';
    }

    if (quantity <= 0) {
      return 'Quantity must be greater than 0';
    }

    if (quantity > 9999) {
      return 'Quantity must be less than 10,000';
    }

    return null;
  }

  /// Validates unit price
  static String? validateUnitPrice(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Unit price is required';
    }

    final price = double.tryParse(value.trim());
    if (price == null) {
      return 'Please enter a valid price';
    }

    if (price < 0) {
      return 'Price cannot be negative';
    }

    if (price > 999999.99) {
      return 'Price must be less than \$1,000,000';
    }

    return null;
  }

  /// Validates payment amount
  static String? validatePaymentAmount(String? value, double maxAmount) {
    if (value == null || value.trim().isEmpty) {
      return 'Payment amount is required';
    }

    final amount = double.tryParse(value.trim());
    if (amount == null) {
      return 'Please enter a valid amount';
    }

    if (amount <= 0) {
      return 'Payment amount must be greater than 0';
    }

    if (amount > maxAmount + 0.001) { // Small tolerance for floating point
      return 'Payment amount cannot exceed remaining balance';
    }

    return null;
  }

  /// Validates due date
  static String? validateDueDate(DateTime? dueDate, DateTime? issueDate) {
    if (dueDate == null) {
      return 'Due date is required';
    }

    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final dueDateOnly = DateTime(dueDate.year, dueDate.month, dueDate.day);

    if (dueDateOnly.isBefore(todayOnly)) {
      return 'Due date cannot be in the past';
    }

    if (issueDate != null) {
      final issueDateOnly = DateTime(issueDate.year, issueDate.month, issueDate.day);
      if (dueDateOnly.isBefore(issueDateOnly)) {
        return 'Due date cannot be before issue date';
      }
    }

    return null;
  }

  /// Validates issue date
  static String? validateIssueDate(DateTime? issueDate) {
    if (issueDate == null) {
      return 'Issue date is required';
    }

    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final issueDateOnly = DateTime(issueDate.year, issueDate.month, issueDate.day);

    if (issueDateOnly.isAfter(todayOnly)) {
      return 'Issue date cannot be in the future';
    }

    // Check if issue date is not too far in the past (e.g., more than 1 year)
    final oneYearAgo = DateTime(today.year - 1, today.month, today.day);
    if (issueDateOnly.isBefore(oneYearAgo)) {
      return 'Issue date cannot be more than 1 year in the past';
    }

    return null;
  }

  /// Validates line items
  static String? validateLineItems(List<Map<String, dynamic>> lineItems) {
    if (lineItems.isEmpty) {
      return 'At least one line item is required';
    }

    for (int i = 0; i < lineItems.length; i++) {
      final item = lineItems[i];

      // Check if item is selected
      if (item['selectedItem'] == null) {
        return 'Please select an item for line ${i + 1}';
      }

      // Check quantity
      final quantity = item['quantity'] as int?;
      if (quantity == null || quantity <= 0) {
        return 'Please enter a valid quantity for line ${i + 1}';
      }

      // Check unit price
      final unitPrice = item['unitPrice'] as double?;
      if (unitPrice == null || unitPrice < 0) {
        return 'Please enter a valid unit price for line ${i + 1}';
      }

      // Check if total price is calculated correctly
      final totalPrice = item['totalPrice'] as double?;
      if (totalPrice == null || totalPrice != (quantity * unitPrice)) {
        return 'Invalid total price calculation for line ${i + 1}';
      }
    }

    return null;
  }

  /// Validates notes
  static String? validateNotes(String? value) {
    if (value != null && value.trim().length > 500) {
      return 'Notes must be less than 500 characters';
    }
    return null;
  }

  /// Comprehensive invoice validation
  static Map<String, String?> validateInvoice({
    required String? customerName,
    required String? customerEmail,
    required String? customerPhone,
    required String? customerAddress,
    required String? invoiceId,
    required DateTime? issueDate,
    required DateTime? dueDate,
    required List<Map<String, dynamic>> lineItems,
    String? notes,
  }) {
    return {
      'customerName': validateCustomerName(customerName),
      'customerEmail': validateCustomerEmail(customerEmail),
      'customerPhone': validateCustomerPhone(customerPhone),
      'customerAddress': validateCustomerAddress(customerAddress),
      'invoiceId': validateInvoiceId(invoiceId),
      'issueDate': validateIssueDate(issueDate),
      'dueDate': validateDueDate(dueDate, issueDate),
      'lineItems': validateLineItems(lineItems),
      'notes': validateNotes(notes),
    };
  }

  /// Shows validation error dialog
  static void showValidationErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          'Validation Error',
          style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
        ),
        content: Text(
          message,
          style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'OK',
              style: TextStyle(color: Theme.of(context).primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  /// Shows validation success message
  static void showValidationSuccess(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  /// Checks if all validations pass
  static bool isValid(Map<String, String?> validations) {
    return validations.values.every((error) => error == null);
  }

  /// Gets the first validation error message
  static String? getFirstError(Map<String, String?> validations) {
    for (final error in validations.values) {
      if (error != null) {
        return error;
      }
    }
    return null;
  }
}
