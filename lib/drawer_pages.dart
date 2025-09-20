import 'package:flutter/material.dart';
import 'base_scaffold.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';
import 'currency.dart';
import 'settings.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

// My Account Page
class MyAccountPage extends StatefulWidget {
  const MyAccountPage({super.key});

  @override
  State<MyAccountPage> createState() => _MyAccountPageState();
}

class _MyAccountPageState extends State<MyAccountPage> {
  bool _loading = true;
  String _userId = 'USR001';
  String _name = 'John Doe';
  String _email = 'john.doe@stitchdesign.com';
  String _role = 'Administrator';
  String _department = 'Management';
  DateTime? _joinDate = DateTime(2024, 1, 15);
  DateTime? _lastLogin = DateTime.now();
  bool _emailNoti = true;
  bool _pushNoti = false;
  bool _darkMode = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      setState(() {
        _loading = true;
      });
      final doc = await FirebaseFirestore.instance.collection('users').doc(_userId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        _name = (data['name'] ?? _name).toString();
        _email = (data['email'] ?? _email).toString();
        _role = (data['role'] ?? _role).toString();
        _department = (data['department'] ?? _department).toString();
        final tsJoin = data['joinDate'];
        if (tsJoin is Timestamp) _joinDate = tsJoin.toDate();
        final tsLast = data['lastLogin'];
        if (tsLast is Timestamp) _lastLogin = tsLast.toDate();
        _emailNoti = (data['emailNotifications'] ?? _emailNoti) == true;
        _pushNoti = (data['pushNotifications'] ?? _pushNoti) == true;
        _darkMode = (data['darkMode'] ?? _darkMode) == true;
        _profilePhotoUrl = data['photoUrl'] as String?;
        // Sync with SettingsScope
        SettingsScope.of(context).setDarkMode(_darkMode);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load profile: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _savePreferences() async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(_userId).set({
        'name': _name,
        'email': _email,
        'role': _role,
        'department': _department,
        'emailNotifications': _emailNoti,
        'pushNotifications': _pushNoti,
        'darkMode': _darkMode,
        'joinDate': _joinDate != null ? Timestamp.fromDate(_joinDate!) : null,
        'lastLogin': _lastLogin != null ? Timestamp.fromDate(_lastLogin!) : null,
      }, SetOptions(merge: true));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Preferences saved')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'My Account',
      currentIndex: 0,
      onRefresh: _loadProfile,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProfileSection(),
            const SizedBox(height: 24),
            _buildAccountInfoSection(),
            const SizedBox(height: 24),
            _buildPreferencesSection(),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _savePreferences,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3D98F4)),
                child: const Text('Save Preferences', style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: _pickAndUploadPhoto,
            child: CircleAvatar(
              radius: 50,
              backgroundColor: const Color(0xFF3D98F4),
              backgroundImage: _profilePhotoUrl != null && _profilePhotoUrl!.isNotEmpty
                  ? NetworkImage(_profilePhotoUrl!)
                  : null,
              child: _profilePhotoUrl == null || _profilePhotoUrl!.isEmpty
                  ? const Icon(Icons.camera_alt, size: 32, color: Colors.white)
                  : null,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _name,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.headlineMedium?.color,
            ),
          ),
          Text(
            _email,
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _showEditProfileDialog,
            icon: const Icon(Icons.edit),
            label: const Text('Edit Profile'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF3D98F4),
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountInfoSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Account Information',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.headlineMedium?.color,
            ),
          ),
          const SizedBox(height: 16),
          _buildInfoRow('User ID', _userId),
          _buildInfoRow('Role', _role),
          _buildInfoRow('Department', _department),
          _buildInfoRow('Join Date', _formatDate(_joinDate)),
          _buildInfoRow('Last Login', _formatDateTime(_lastLogin)),
        ],
      ),
    );
  }

  Widget _buildPreferencesSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Preferences',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.headlineMedium?.color,
            ),
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            title: Text('Email Notifications', style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color)),
            subtitle: Text('Receive email updates', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
            value: _emailNoti,
            onChanged: (value) { setState(() { _emailNoti = value; }); },
            activeColor: const Color(0xFF3D98F4),
          ),
          SwitchListTile(
            title: Text('Push Notifications', style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color)),
            subtitle: Text('Receive push notifications', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
            value: _pushNoti,
            onChanged: (value) { setState(() { _pushNoti = value; }); },
            activeColor: const Color(0xFF3D98F4),
          ),
          SwitchListTile(
            title: Text('Dark Mode', style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color)),
            subtitle: Text('Use dark theme', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color)),
            value: _darkMode,
            onChanged: (value) {
              setState(() { _darkMode = value; });
              SettingsScope.of(context).setDarkMode(value);
            },
            activeColor: const Color(0xFF3D98F4),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).textTheme.bodySmall?.color,
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: Theme.of(context).textTheme.headlineMedium?.color,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog() {
    final nameController = TextEditingController(text: _name);
    final emailController = TextEditingController(text: _email);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          'Edit Profile',
          style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'Name',
                labelStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
              ),
              style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: emailController,
              decoration: InputDecoration(
                labelText: 'Email',
                labelStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color),
              ),
              keyboardType: TextInputType.emailAddress,
              style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
            ),
          ),
          TextButton(
            onPressed: () async {
              setState(() {
                _name = nameController.text.trim();
                _email = emailController.text.trim();
              });
              Navigator.pop(context);
              await _savePreferences();
            },
            child: Text(
              'Save',
              style: TextStyle(color: Theme.of(context).primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  String? _profilePhotoUrl;

  Future<void> _pickAndUploadPhoto() async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (file == null) return;
      final storageRef = FirebaseStorage.instance.ref().child('profile_photos').child('$_userId.jpg');
      await storageRef.putData(await file.readAsBytes(), SettableMetadata(contentType: 'image/jpeg'));
      final url = await storageRef.getDownloadURL();
      setState(() { _profilePhotoUrl = url; });
      await FirebaseFirestore.instance.collection('users').doc(_userId).set({ 'photoUrl': url }, SetOptions(merge: true));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile photo updated')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to update photo: $e')));
      }
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    final pattern = SettingsScope.of(context).datePattern;
    return DateFormat(pattern).format(date);
  }

  String _formatDateTime(DateTime? date) {
    if (date == null) return 'N/A';
    final s = SettingsScope.of(context);
    return '${DateFormat(s.datePattern).format(date)}, ${DateFormat(s.timePattern).format(date)}';
  }
}

// Region & Language Page
class RegionLanguagePage extends StatefulWidget {
  const RegionLanguagePage({super.key});

  @override
  State<RegionLanguagePage> createState() => _RegionLanguagePageState();
}

class _RegionLanguagePageState extends State<RegionLanguagePage> {
  String _selectedLanguage = 'English';
  String? _selectedCurrency;
  String _selectedDateFormat = 'MM/DD/YYYY';
  String _selectedTimeFormat = '12 Hour';

  final List<String> _languages = ['English', 'Spanish', 'French', 'German', 'Chinese'];
  final List<String> _currencies = CurrencyController.supportedCodes;
  final List<String> _dateFormats = ['MM/DD/YYYY', 'DD/MM/YYYY', 'YYYY-MM-DD'];
  final List<String> _timeFormats = ['12 Hour', '24 Hour'];

  @override
  Widget build(BuildContext context) {
    final currency = CurrencyScope.of(context);
    final settings = SettingsScope.of(context);
    // Sync local selections from global settings
    _selectedDateFormat = _mapPatternToDateLabel(settings.datePattern);
    _selectedTimeFormat = settings.timePattern.contains('a') ? '12 Hour' : '24 Hour';
    return BaseScaffold(
      title: 'Region & Language',
      currentIndex: 0,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildLanguageSection(),
            const SizedBox(height: 24),
            _buildCurrencySection(currency),
            const SizedBox(height: 24),
            _buildFormatSection(settings),
            const SizedBox(height: 24),
            _buildSaveButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Language',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.headlineMedium?.color,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedLanguage,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              filled: true,
              fillColor: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF2A2A2A)
                  : Colors.white,
            ),
            items: _languages.map((String language) {
              return DropdownMenuItem<String>(
                value: language,
                child: Text(
                  language,
                  style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
                ),
              );
            }).toList(),
            onChanged: (String? newValue) {
              if (newValue != null) {
                setState(() {
                  _selectedLanguage = newValue;
                });
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCurrencySection(CurrencyController currency) {
    final currentCode = _selectedCurrency ?? currency.code;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Currency',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.headlineMedium?.color,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: currentCode,
            decoration: InputDecoration(
              labelText: 'Currency',
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              filled: true,
              fillColor: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF2A2A2A)
                  : Colors.white,
            ),
            items: _currencies.map((String code) {
              return DropdownMenuItem<String>(
                value: code,
                child: Text(
                  '$code (${CurrencyController.symbolFor(code)})',
                  style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
                ),
              );
            }).toList(),
            onChanged: (String? newValue) {
              if (newValue != null) {
                setState(() {
                  _selectedCurrency = newValue;
                });
                currency.setCode(newValue);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFormatSection(SettingsController settings) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Date & Time Format',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.headlineMedium?.color,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedDateFormat,
            decoration: InputDecoration(
              labelText: 'Date Format',
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              filled: true,
              fillColor: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF2A2A2A)
                  : Colors.white,
            ),
            items: _dateFormats.map((String format) {
              return DropdownMenuItem<String>(
                value: format,
                child: Text(
                  format,
                  style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
                ),
              );
            }).toList(),
            onChanged: (String? newValue) {
              if (newValue != null) {
                setState(() {
                  _selectedDateFormat = newValue;
                });
                settings.setDatePattern(_mapDateLabelToPattern(newValue));
              }
            },
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _selectedTimeFormat,
            decoration: InputDecoration(
              labelText: 'Time Format',
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              filled: true,
              fillColor: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF2A2A2A)
                  : Colors.white,
            ),
            items: _timeFormats.map((String format) {
              return DropdownMenuItem<String>(
                value: format,
                child: Text(
                  format,
                  style: TextStyle(color: Theme.of(context).textTheme.headlineMedium?.color),
                ),
              );
            }).toList(),
            onChanged: (String? newValue) {
              if (newValue != null) {
                setState(() {
                  _selectedTimeFormat = newValue;
                });
                settings.setTimePattern(newValue == '12 Hour' ? 'hh:mm a' : 'HH:mm');
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Settings saved successfully')),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF3D98F4),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
        child: const Text(
          'Save Settings',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  String _mapDateLabelToPattern(String label) {
    switch (label) {
      case 'MM/DD/YYYY':
        return 'MM/dd/yyyy';
      case 'DD/MM/YYYY':
        return 'dd/MM/yyyy';
      case 'YYYY-MM-DD':
      default:
        return 'yyyy-MM-dd';
    }
  }

  String _mapPatternToDateLabel(String pattern) {
    switch (pattern) {
      case 'MM/dd/yyyy':
        return 'MM/DD/YYYY';
      case 'dd/MM/yyyy':
        return 'DD/MM/YYYY';
      case 'yyyy-MM-dd':
      default:
        return 'YYYY-MM-DD';
    }
  }
}

// FAQ Page
class FAQPage extends StatefulWidget {
  const FAQPage({super.key});

  @override
  State<FAQPage> createState() => _FAQPageState();
}

class _FAQPageState extends State<FAQPage> {
  final List<FAQItem> _faqItems = [
    FAQItem(
      question: 'How do I create a new invoice?',
      answer: 'To create a new invoice, navigate to the Invoices section from the bottom navigation bar, then tap the "+" button to start creating a new invoice.',
    ),
    FAQItem(
      question: 'How can I manage my inventory?',
      answer: 'Go to the Inventory section to view, add, edit, or delete inventory items. You can also track stock levels and set low stock alerts.',
    ),
    FAQItem(
      question: 'How do I schedule appointments?',
      answer: 'Use the Schedule section to view your calendar, create new appointments, and manage your daily schedule.',
    ),
    FAQItem(
      question: 'How can I view customer information?',
      answer: 'Navigate to the CRM section to access customer data, view customer history, and manage customer relationships.',
    ),
    FAQItem(
      question: 'How do I change my account settings?',
      answer: 'Access your account settings through the drawer menu by tapping the hamburger menu icon and selecting "My Account".',
    ),
    FAQItem(
      question: 'How can I get support?',
      answer: 'For technical support, please contact our support team at support@stitchdesign.com or call +1-800-123-4567.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'FAQ',
      currentIndex: 0,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSearchSection(),
            const SizedBox(height: 24),
            _buildFAQList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Frequently Asked Questions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.headlineMedium?.color,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: InputDecoration(
              hintText: 'Search FAQ...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFAQList() {
    return Column(
      children: _faqItems.map((item) => _buildFAQItem(item)).toList(),
    );
  }

  Widget _buildFAQItem(FAQItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ExpansionTile(
        title: Text(
          item.question,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Theme.of(context).textTheme.headlineMedium?.color,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              item.answer,
              style: TextStyle(
                color: Theme.of(context).textTheme.bodySmall?.color,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FAQItem {
  final String question;
  final String answer;

  FAQItem({required this.question, required this.answer});
}

// Branches Page
class BranchesPage extends StatelessWidget {
  const BranchesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'Branches',
      currentIndex: 0,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeaderSection(),
            const SizedBox(height: 24),
            _buildBranchesList(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3D98F4), Color(0xFF1E5F99)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Our Locations',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Find the nearest Gearshift Management branch',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBranchesList(BuildContext context) {
    final List<Branch> branches = [
      Branch(
        name: 'Main Branch',
        address: '123 Business Street, Downtown',
        city: 'New York, NY 10001',
        phone: '+1 (555) 123-4567',
        hours: 'Mon-Fri: 9:00 AM - 6:00 PM\nSat: 10:00 AM - 4:00 PM',
        isMain: true,
      ),
      Branch(
        name: 'Westside Branch',
        address: '456 Commerce Avenue',
        city: 'Los Angeles, CA 90210',
        phone: '+1 (555) 987-6543',
        hours: 'Mon-Fri: 8:00 AM - 7:00 PM\nSat: 9:00 AM - 5:00 PM',
        isMain: false,
      ),
      Branch(
        name: 'North Branch',
        address: '789 Corporate Plaza',
        city: 'Chicago, IL 60601',
        phone: '+1 (555) 456-7890',
        hours: 'Mon-Fri: 9:00 AM - 5:30 PM\nSat: 10:00 AM - 3:00 PM',
        isMain: false,
      ),
    ];

    return Column(
      children: branches.map((branch) => _buildBranchCard(context, branch)).toList(),
    );
  }

  Widget _buildBranchCard(BuildContext context, Branch branch) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.location_on,
                color: branch.isMain ? const Color(0xFF3D98F4) : const Color(0xFF49739C),
                size: 24,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  branch.name,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: branch.isMain ? const Color(0xFF3D98F4) : Theme.of(context).textTheme.headlineMedium?.color,
                  ),
                ),
              ),
              if (branch.isMain)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3D98F4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'MAIN',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            branch.address,
            style: TextStyle(
              color: Theme.of(context).textTheme.headlineMedium?.color,
              fontSize: 14,
            ),
          ),
          Text(
            branch.city,
            style: TextStyle(
              color: Theme.of(context).textTheme.bodySmall?.color,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.phone,
                color: Color(0xFF49739C),
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                branch.phone,
                style: TextStyle(
                  color: Theme.of(context).textTheme.bodySmall?.color,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.access_time,
                color: Color(0xFF49739C),
                size: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  branch.hours,
                  style: TextStyle(
                    color: Theme.of(context).textTheme.bodySmall?.color,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    // Add directions functionality
                  },
                  icon: const Icon(Icons.directions, size: 16),
                  label: const Text('Directions'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF3D98F4),
                    side: const BorderSide(color: Color(0xFF3D98F4)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    // Add call functionality
                  },
                  icon: const Icon(Icons.phone, size: 16),
                  label: const Text('Call'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF3D98F4),
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class Branch {
  final String name;
  final String address;
  final String city;
  final String phone;
  final String hours;
  final bool isMain;

  Branch({
    required this.name,
    required this.address,
    required this.city,
    required this.phone,
    required this.hours,
    required this.isMain,
  });
}

// My Location Map Page (Option A)
class MyLocationMapPage extends StatefulWidget {
  const MyLocationMapPage({super.key});

  @override
  State<MyLocationMapPage> createState() => _MyLocationMapPageState();
}

class _MyLocationMapPageState extends State<MyLocationMapPage> {
  LatLng? _currentLatLng;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    try {
      setState(() {
        _loading = true;
        _error = null;
      });

      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _error = 'Location services are disabled';
          _loading = false;
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever || permission == LocationPermission.denied) {
        setState(() {
          _error = 'Location permission denied';
          _loading = false;
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.best);
      setState(() {
        _currentLatLng = LatLng(pos.latitude, pos.longitude);
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to get current location';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'My Location',
      currentIndex: 0,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(child: Text(_error!, style: const TextStyle(color: Color(0xFFF44336))))
          : _currentLatLng == null
          ? const Center(child: Text('Location unavailable'))
          : FlutterMap(
        options: MapOptions(
          initialCenter: _currentLatLng!,
          initialZoom: 16,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
            subdomains: const ['a', 'b', 'c'],
            userAgentPackageName: 'com.example.app',
            retinaMode: true,
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: _currentLatLng!,
                width: 44,
                height: 44,
                child: const Icon(Icons.my_location, color: Color(0xFF3D98F4), size: 36),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _initLocation,
        backgroundColor: const Color(0xFF3D98F4),
        child: const Icon(Icons.gps_fixed, color: Colors.white),
      ),
    );
  }
}
