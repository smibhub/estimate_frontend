import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _companyController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  String _selectedCurrency = 'INR';

  final List<Map<String, String>> _currencies = [
    {'code': 'INR', 'label': 'INR (₹) - Indian Rupee'},
    {'code': 'USD', 'label': 'USD (\$) - US Dollar'},
    {'code': 'EUR', 'label': 'EUR (€) - Euro'},
    {'code': 'GBP', 'label': 'GBP (£) - British Pound'},
  ];

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().currentUser;

    if (user != null) {
      _companyController.text = user.companyName;
      _phoneController.text = user.phone;
      _addressController.text = user.address;
      _selectedCurrency = user.currency.isNotEmpty ? user.currency : 'INR';
    }
  }

  @override
  void dispose() {
    _companyController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();

    final success = await authProvider.updateProfile(
      companyName: _companyController.text.trim(),
      phone: _phoneController.text.trim(),
      address: _addressController.text.trim(),
      currency: _selectedCurrency,
    );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content:
            const Text('Are you sure you want to sign out from your account?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await context.read<AuthProvider>().logout();
      if (!mounted) return;
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Business Profile & Settings',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: AppColors.error),
            tooltip: 'Sign Out',
            onPressed: _logout,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // User header card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.primarySubtle,
                        child: Text(
                          user?.companyName.isNotEmpty == true
                              ? user!.companyName[0].toUpperCase()
                              : 'B',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.companyName ?? 'Company Name',
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user?.email ?? '',
                              style: const TextStyle(
                                  fontSize: 13, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Company Info Form Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Company Details',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 14),

                      CustomTextField(
                        controller: _companyController,
                        label: 'Company Name *',
                        prefixIcon: const Icon(Icons.business_outlined,
                            size: 20, color: AppColors.textMuted),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Company name is required'
                            : null,
                      ),
                      const SizedBox(height: 14),

                      CustomTextField(
                        controller: _phoneController,
                        label: 'Phone Number',
                        prefixIcon: const Icon(Icons.phone_outlined,
                            size: 20, color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 14),

                      CustomTextField(
                        controller: _addressController,
                        label: 'Company Address (Multi-line)',
                        maxLines: 3,
                        prefixIcon: const Icon(Icons.location_on_outlined,
                            size: 20, color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 14),

                      // Currency
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Default Currency',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedCurrency,
                            decoration: const InputDecoration(isDense: true),
                            items: _currencies.map((curr) {
                              return DropdownMenuItem<String>(
                                value: curr['code'],
                                child: Text(curr['label']!,
                                    style: const TextStyle(fontSize: 14)),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedCurrency = val);
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              CustomButton(
                text: 'Save Changes',
                isLoading: authProvider.isLoading,
                icon: Icons.check,
                onPressed: _submit,
              ),
              const SizedBox(height: 14),

              CustomButton(
                text: 'Sign Out',
                isOutlined: true,
                backgroundColor: AppColors.error,
                textColor: AppColors.error,
                icon: Icons.logout,
                onPressed: _logout,
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
