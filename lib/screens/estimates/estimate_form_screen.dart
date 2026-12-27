import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:signature/signature.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/client_model.dart';
import '../../data/models/estimate_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/client_provider.dart';
import '../../providers/estimate_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../clients/client_form_screen.dart';
import 'estimate_preview_screen.dart';

class EstimateFormScreen extends StatefulWidget {
  final EstimateModel? existingEstimate;

  const EstimateFormScreen({super.key, this.existingEstimate});

  @override
  State<EstimateFormScreen> createState() => _EstimateFormScreenState();
}

class _EstimateFormScreenState extends State<EstimateFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _estimateNumberController = TextEditingController();
  final _termsController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _estimateDate = DateTime.now();
  DateTime? _expiryDate;

  ClientModel? _selectedClient;
  String _selectedCurrency = 'INR';
  String _selectedStatus = AppConstants.statusDraft;

  // Dynamic Line Items
  final List<EstimateItemModel> _items = [];

  // Signature Pad
  late SignatureController _signatureController;

  @override
  void initState() {
    super.initState();

    _signatureController = SignatureController(
      penStrokeWidth: 2.5,
      penColor: Colors.black,
      exportBackgroundColor: Colors.transparent,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initFormData();
    });
  }

  Future<void> _initFormData() async {
    final clientProvider = context.read<ClientProvider>();
    final estimateProvider = context.read<EstimateProvider>();
    final user = context.read<AuthProvider>().currentUser;

    await clientProvider.fetchClients();

    if (widget.existingEstimate != null) {
      final est = widget.existingEstimate!;
      _estimateNumberController.text = est.estimateNumber;
      _estimateDate = DateTime.tryParse(est.estimateDate) ?? DateTime.now();
      if (est.expiryDate != null) {
        _expiryDate = DateTime.tryParse(est.expiryDate!);
      }
      _selectedCurrency = est.currency;
      _selectedStatus = est.status;
      _termsController.text = est.terms;
      _notesController.text = est.notes;

      // Match client
      try {
        _selectedClient =
            clientProvider.clients.firstWhere((c) => c.id == est.clientId);
      } catch (_) {
        _selectedClient = est.client;
      }

      _items.clear();
      for (var item in est.items) {
        _items.add(EstimateItemModel(
          description: item.description,
          quantity: item.quantity,
          unitCost: item.unitCost,
          taxRate: item.taxRate,
        ));
      }
    } else {
      // New estimate defaults
      _selectedCurrency = user?.currency ?? 'INR';
      _expiryDate = DateTime.now().add(const Duration(days: 30));
      _termsController.text =
          '1. Payment terms: 50% advance, 50% upon delivery.\n2. Estimate valid for 30 days from date of issue.';
      _notesController.text = 'Thank you for your business consideration.';

      // Get auto-generated estimate number
      final nextNum = await estimateProvider.getNextEstimateNumber();
      _estimateNumberController.text = nextNum;

      // Add default initial line item
      _items.add(EstimateItemModel(
        description: '',
        quantity: 1.0,
        unitCost: 0.0,
        taxRate: 18.0,
      ));
    }

    setState(() {});
  }

  @override
  void dispose() {
    _estimateNumberController.dispose();
    _termsController.dispose();
    _notesController.dispose();
    _signatureController.dispose();
    super.dispose();
  }

  // Calculations
  double get _subtotal {
    double sum = 0.0;
    for (var it in _items) {
      sum += it.amount;
    }
    return sum;
  }

  double get _taxTotal {
    double sum = 0.0;
    for (var it in _items) {
      sum += it.taxAmount;
    }
    return sum;
  }

  double get _grandTotal => _subtotal + _taxTotal;

  void _addItem() {
    setState(() {
      _items.add(EstimateItemModel(
        description: '',
        quantity: 1.0,
        unitCost: 0.0,
        taxRate: 18.0,
      ));
    });
  }

  void _removeItem(int index) {
    if (_items.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('At least one item is required.')),
      );
      return;
    }
    setState(() {
      _items.removeAt(index);
    });
  }

  Future<void> _selectDate(BuildContext context, bool isExpiry) async {
    final initialDate = isExpiry
        ? (_expiryDate ?? DateTime.now().add(const Duration(days: 15)))
        : _estimateDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        if (isExpiry) {
          _expiryDate = picked;
        } else {
          _estimateDate = picked;
        }
      });
    }
  }

  Future<void> _saveEstimate({bool goToPreview = false}) async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedClient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select or create a client.')),
      );
      return;
    }

    // Validate items
    for (int i = 0; i < _items.length; i++) {
      if (_items[i].description.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Item #${i + 1} description cannot be empty.')),
        );
        return;
      }
      if (_items[i].quantity <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Item #${i + 1} quantity must be greater than 0.')),
        );
        return;
      }
    }

    final estimateProvider = context.read<EstimateProvider>();

    Uint8List? sigBytes;
    if (_signatureController.isNotEmpty) {
      sigBytes = await _signatureController.toPngBytes();
    }

    String signatureSvg = widget.existingEstimate?.signatureSvg ?? '';
    if (sigBytes != null) {
      signatureSvg = base64Encode(sigBytes);
    }

    final estimateData = {
      'client_id': _selectedClient!.id,
      'estimate_number': _estimateNumberController.text.trim(),
      'estimate_date': DateFormat('yyyy-MM-dd').format(_estimateDate),
      'expiry_date': _expiryDate != null
          ? DateFormat('yyyy-MM-dd').format(_expiryDate!)
          : null,
      'currency': _selectedCurrency,
      'status': _selectedStatus,
      'terms': _termsController.text.trim(),
      'signature_svg': signatureSvg,
      'notes': _notesController.text.trim(),
      'items': _items.map((it) => it.toJson()).toList(),
    };

    EstimateModel? saved;
    if (widget.existingEstimate != null) {
      saved = await estimateProvider.updateEstimate(
          widget.existingEstimate!.id, estimateData);
    } else {
      saved = await estimateProvider.createEstimate(estimateData);
    }

    if (saved != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.existingEstimate != null
              ? 'Estimate updated successfully'
              : 'Estimate created successfully'),
          backgroundColor: AppColors.success,
        ),
      );

      if (goToPreview) {
        if (!mounted) return;
        Uint8List? previewSignature = sigBytes;
        if (previewSignature == null &&
            saved.signatureSvg.isNotEmpty) {
          try {
            previewSignature = base64Decode(saved.signatureSvg);
          } catch (_) {}
        }
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => EstimatePreviewScreen(
              estimate: saved!,
              signatureBytes: previewSignature,
            ),
          ),
        );
      } else {
        Navigator.pop(context);
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(estimateProvider.errorMessage ?? 'Failed to save estimate'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final clientProvider = context.watch<ClientProvider>();
    final estimateProvider = context.watch<EstimateProvider>();
    final user = authProvider.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.existingEstimate != null ? 'Edit Estimate' : 'New Estimate',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => _saveEstimate(goToPreview: true),
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: const Text('Preview'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Details Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '1. From & General Info',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 12),

                      // From Info (Pre-filled user profile)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primarySubtle.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: AppColors.primaryLight
                                  .withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.business,
                                color: AppColors.primary, size: 28),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user?.companyName ?? 'Company Name',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14),
                                  ),
                                  if (user?.address != null &&
                                      user!.address.isNotEmpty)
                                    Text(
                                      user.address,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary),
                                    ),
                                  if (user?.phone != null &&
                                      user!.phone.isNotEmpty)
                                    Text(
                                      'Phone: ${user.phone}',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.textMuted),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Estimate Number
                      CustomTextField(
                        controller: _estimateNumberController,
                        label: 'Estimate Number *',
                        hint: 'e.g. EST-0001',
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Estimate number is required'
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // Date pickers row
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => _selectDate(context, false),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Estimate Date',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary)),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(Icons.calendar_today,
                                            size: 14, color: AppColors.primary),
                                        const SizedBox(width: 6),
                                        Text(
                                            DateFormat('dd MMM yyyy')
                                                .format(_estimateDate),
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w600)),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: InkWell(
                              onTap: () => _selectDate(context, true),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Expiry Date',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary)),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(Icons.event_busy,
                                            size: 14, color: AppColors.warning),
                                        const SizedBox(width: 6),
                                        Text(
                                          _expiryDate != null
                                              ? DateFormat('dd MMM yyyy')
                                                  .format(_expiryDate!)
                                              : 'No Expiry',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Currency & Status row
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedCurrency,
                              decoration: const InputDecoration(
                                  labelText: 'Currency', isDense: true),
                              items: const [
                                DropdownMenuItem(
                                    value: 'INR', child: Text('INR (₹)')),
                                DropdownMenuItem(
                                    value: 'USD', child: Text('USD (\$)')),
                                DropdownMenuItem(
                                    value: 'EUR', child: Text('EUR (€)')),
                                DropdownMenuItem(
                                    value: 'GBP', child: Text('GBP (£)')),
                              ],
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedCurrency = val);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedStatus,
                              decoration: const InputDecoration(
                                  labelText: 'Status', isDense: true),
                              items: AppConstants.estimateStatuses.map((s) {
                                return DropdownMenuItem(
                                    value: s, child: Text(s));
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedStatus = val);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Bill To (Client) Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '2. Bill To (Client)',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary),
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              final newClient =
                                  await Navigator.push<ClientModel>(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const ClientFormScreen()),
                              );
                              if (newClient != null) {
                                setState(() => _selectedClient = newClient);
                              }
                            },
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('New Client'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Select client dropdown
                      DropdownButtonFormField<String>(
                        initialValue: _selectedClient?.id,
                        decoration: const InputDecoration(
                          hintText: 'Select an existing client',
                          prefixIcon: Icon(Icons.person_outline,
                              size: 20, color: AppColors.textMuted),
                        ),
                        items: clientProvider.clients.map((c) {
                          return DropdownMenuItem(
                            value: c.id,
                            child: Text(c.name,
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (clientId) {
                          if (clientId != null) {
                            setState(() {
                              _selectedClient = clientProvider.clients
                                  .firstWhere((c) => c.id == clientId);
                            });
                          }
                        },
                      ),

                      if (_selectedClient != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.divider),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedClient!.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              if (_selectedClient!.address.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  _selectedClient!.address,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary),
                                ),
                              ],
                              if (_selectedClient!.phone.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Phone: ${_selectedClient!.phone}',
                                  style: const TextStyle(
                                      fontSize: 11, color: AppColors.textMuted),
                                ),
                              ],
                              if (_selectedClient!.email.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Email: ${_selectedClient!.email}',
                                  style: const TextStyle(
                                      fontSize: 11, color: AppColors.textMuted),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Dynamic Line Items Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '3. Line Items',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary),
                          ),
                          ElevatedButton.icon(
                            onPressed: _addItem,
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Add Row'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // List of item widgets
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _items.length,
                        separatorBuilder: (_, __) => const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Divider(),
                        ),
                        itemBuilder: (context, index) {
                          final item = _items[index];
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundColor: AppColors.primarySubtle,
                                    child: Text(
                                      '${index + 1}',
                                      style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Item #${index + 1}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        size: 18, color: AppColors.error),
                                    onPressed: () => _removeItem(index),
                                    tooltip: 'Remove Item',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              // Description (multi-line)
                              TextFormField(
                                initialValue: item.description,
                                maxLines: 2,
                                minLines: 1,
                                decoration: const InputDecoration(
                                  hintText:
                                      'Item description or service details...',
                                  labelText: 'Description *',
                                  isDense: true,
                                ),
                                onChanged: (v) => item.description = v,
                              ),
                              const SizedBox(height: 10),
                              // Qty, Rate, Tax% Row
                              Row(
                                children: [
                                  // Qty
                                  Expanded(
                                    flex: 2,
                                    child: TextFormField(
                                      initialValue: item.quantity.toString(),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                              decimal: true),
                                      decoration: const InputDecoration(
                                        labelText: 'Qty',
                                        isDense: true,
                                      ),
                                      onChanged: (v) {
                                        setState(() {
                                          item.quantity =
                                              double.tryParse(v) ?? 1.0;
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Unit Cost
                                  Expanded(
                                    flex: 3,
                                    child: TextFormField(
                                      initialValue: item.unitCost.toString(),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                              decimal: true),
                                      decoration: InputDecoration(
                                        labelText:
                                            'Unit Price (${Formatters.getCurrencySymbol(_selectedCurrency)})',
                                        isDense: true,
                                      ),
                                      onChanged: (v) {
                                        setState(() {
                                          item.unitCost =
                                              double.tryParse(v) ?? 0.0;
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Tax %
                                  Expanded(
                                    flex: 2,
                                    child: TextFormField(
                                      initialValue: item.taxRate.toString(),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                              decimal: true),
                                      decoration: const InputDecoration(
                                        labelText: 'Tax %',
                                        isDense: true,
                                      ),
                                      onChanged: (v) {
                                        setState(() {
                                          item.taxRate =
                                              double.tryParse(v) ?? 0.0;
                                        });
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              // Line Total Indicator
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  'Row Total: ${Formatters.formatCurrency(item.totalWithTax, currency: _selectedCurrency)}',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textSecondary),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Real-Time Calculations Card
              Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Subtotal:',
                              style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary)),
                          Text(
                            Formatters.formatCurrency(_subtotal,
                                currency: _selectedCurrency),
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Estimated Tax:',
                              style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary)),
                          Text(
                            Formatters.formatCurrency(_taxTotal,
                                currency: _selectedCurrency),
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Divider()),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Grand Total:',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary),
                          ),
                          Text(
                            Formatters.formatCurrency(_grandTotal,
                                currency: _selectedCurrency),
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Footer: Terms, Notes, Digital Signature
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '4. Footer & Signature',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 14),

                      // Terms & Conditions
                      CustomTextField(
                        controller: _termsController,
                        label: 'Terms & Conditions',
                        hint: 'e.g. Payment due within 30 days...',
                        maxLines: 3,
                      ),
                      const SizedBox(height: 14),

                      // Notes
                      CustomTextField(
                        controller: _notesController,
                        label: 'Customer Notes',
                        hint:
                            'Additional notes or bank transfer instructions...',
                        maxLines: 2,
                      ),
                      const SizedBox(height: 16),

                      // Signature Canvas
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Digital Signature Canvas',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary),
                          ),
                          TextButton(
                            onPressed: () => _signatureController.clear(),
                            child: const Text('Clear Signature',
                                style: TextStyle(color: AppColors.error)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 130,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Signature(
                            controller: _signatureController,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Action Buttons
              CustomButton(
                text: widget.existingEstimate != null
                    ? 'Update Estimate'
                    : 'Save Estimate',
                icon: Icons.save_outlined,
                isLoading: estimateProvider.isLoading,
                onPressed: () => _saveEstimate(goToPreview: false),
              ),
              const SizedBox(height: 12),
              CustomButton(
                text: 'Save & Open PDF Preview',
                isOutlined: true,
                icon: Icons.picture_as_pdf,
                isLoading: estimateProvider.isLoading,
                onPressed: () => _saveEstimate(goToPreview: true),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
