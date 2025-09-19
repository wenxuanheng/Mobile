import 'package:flutter/material.dart';

class CurrencyController extends ChangeNotifier {
  CurrencyController({String initialCode = 'USD'}) : _code = initialCode;

  // Supported currencies (removed AUD, CAD, SGD per request)
  static const List<String> supportedCodes = [
    'USD', 'MYR', 'EUR', 'GBP', 'JPY', 'CNY', 'INR'
  ];

  static String symbolFor(String code) {
    switch (code) {
      case 'USD':
        return '\$';
      case 'MYR':
        return 'RM';
      case 'EUR':
        return '€';
      case 'GBP':
        return '£';
      case 'JPY':
        return '¥';
      case 'CNY':
        return '¥';
      case 'INR':
        return '₹';
      default:
        return code;
    }
  }

  String _code;
  String get code => _code;
  String get symbol => symbolFor(_code);

  void setCode(String newCode) {
    if (_code == newCode) return;
    _code = newCode;
    notifyListeners();
  }
}

class CurrencyScope extends InheritedNotifier<CurrencyController> {
  const CurrencyScope({super.key, required CurrencyController controller, required Widget child})
      : super(notifier: controller, child: child);

  static CurrencyController of(BuildContext context) {
    final CurrencyScope? scope = context.dependOnInheritedWidgetOfExactType<CurrencyScope>();
    assert(scope != null, 'CurrencyScope not found in widget tree');
    return scope!.notifier!;
  }
}

// Formatting helpers
String formatWithCurrency(BuildContext context, double amount, {int fractionDigits = 2}) {
  final controller = CurrencyScope.of(context);
  final symbol = controller.symbol;
  return '$symbol${amount.toStringAsFixed(fractionDigits)}';
}

String currencySymbol(BuildContext context) => CurrencyScope.of(context).symbol;
