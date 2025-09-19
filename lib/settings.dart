import 'package:flutter/material.dart';

class SettingsController extends ChangeNotifier {
  SettingsController({String datePattern = 'yyyy-MM-dd', String timePattern = 'HH:mm', bool darkMode = false})
      : _datePattern = datePattern,
        _timePattern = timePattern,
        _darkMode = darkMode;

  String _datePattern;
  String _timePattern;
  bool _darkMode;

  String get datePattern => _datePattern; // e.g., 'MM/dd/yyyy'
  String get timePattern => _timePattern; // e.g., 'hh:mm a' or 'HH:mm'
  bool get darkMode => _darkMode;

  void setDatePattern(String pattern) {
    if (_datePattern == pattern) return;
    _datePattern = pattern;
    notifyListeners();
  }

  void setTimePattern(String pattern) {
    if (_timePattern == pattern) return;
    _timePattern = pattern;
    notifyListeners();
  }

  void setDarkMode(bool enabled) {
    if (_darkMode == enabled) return;
    _darkMode = enabled;
    notifyListeners();
  }
}

class SettingsScope extends InheritedNotifier<SettingsController> {
  const SettingsScope({super.key, required SettingsController controller, required Widget child})
      : super(notifier: controller, child: child);

  static SettingsController of(BuildContext context) {
    final SettingsScope? scope = context.dependOnInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'SettingsScope not found in widget tree');
    return scope!.notifier!;
  }
}
