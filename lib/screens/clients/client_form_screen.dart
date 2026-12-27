import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/client_model.dart';
import '../../providers/client_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class ClientFormScreen extends StatefulWidget {
  final ClientModel? existingClient;

  const ClientFormScreen({super.key, this.existingClient});

  @override
  State<ClientFormScreen> createState() => _ClientFormScreenState();
}

class _ClientFormScreenState extends State<ClientFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.existingClient != null) {
      final c = widget.existingClient!;
      _nameController.text = c.name;
      _emailController.text = c.email;
      _phoneController.text = c.phone;
      _addressController.text = c.address;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final clientProvider = context.read<ClientProvider>();

    if (widget.existingClient != null) {
      final success = await clientProvider.updateClient(
        id: widget.existingClient!.id,
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
      );

      if (success && mounted) {
        Navigator.pop(context);
      }
    } else {
      final newClient = await clientProvider.createClient(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
      );

      if (newClient != null && mounted) {
        Navigator.pop(context, newClient);
      }
    }
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Client'),
        content: const Text('Are you sure you want to delete this client?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final clientProvider = context.read<ClientProvider>();
      final success =
          await clientProvider.deleteClient(widget.existingClient!.id);
      if (success && mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final clientProvider = context.watch<ClientProvider>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
            widget.existingClient != null ? 'Edit Client' : 'Add New Client'),
        actions: [
          if (widget.existingClient != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppColors.error),
              tooltip: 'Delete Client',
              onPressed: _delete,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CustomTextField(
                controller: _nameController,
                label: 'Client / Company Name *',
                hint: 'e.g. John Doe / Global Corp',
                prefixIcon: const Icon(Icons.person_outline,
                    size: 20, color: AppColors.textMuted),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Client name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _emailController,
                label: 'Email Address',
                hint: 'e.g. billing@client.com',
                keyboardType: TextInputType.emailAddress,
                prefixIcon: const Icon(Icons.email_outlined,
                    size: 20, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _phoneController,
                label: 'Phone Number',
                hint: 'e.g. +91 98765 00000',
                keyboardType: TextInputType.phone,
                prefixIcon: const Icon(Icons.phone_outlined,
                    size: 20, color: AppColors.textMuted),
              ),
              const SizedBox(height: 16),
              CustomTextField(
                controller: _addressController,
                label: 'Billing Address (Multi-line)',
                hint: 'e.g. Suite 400, Commerce Tower,\nM.G. Road, Bangalore',
                maxLines: 3,
                prefixIcon: const Icon(Icons.location_on_outlined,
                    size: 20, color: AppColors.textMuted),
              ),
              const SizedBox(height: 32),
              CustomButton(
                text: widget.existingClient != null
                    ? 'Save Changes'
                    : 'Create Client',
                isLoading: clientProvider.isLoading,
                icon: Icons.check,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
