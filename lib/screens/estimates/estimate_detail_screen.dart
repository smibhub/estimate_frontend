import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/estimate_model.dart';
import '../../providers/estimate_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/status_badge.dart';
import 'estimate_form_screen.dart';
import 'estimate_preview_screen.dart';

class EstimateDetailScreen extends StatefulWidget {
  final String estimateId;

  const EstimateDetailScreen({super.key, required this.estimateId});

  @override
  State<EstimateDetailScreen> createState() => _EstimateDetailScreenState();
}

class _EstimateDetailScreenState extends State<EstimateDetailScreen> {
  EstimateModel? _estimate;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEstimate();
  }

  Future<void> _loadEstimate() async {
    setState(() => _isLoading = true);
    final estimateProvider = context.read<EstimateProvider>();
    try {
      final list = estimateProvider.estimates
          .where((e) => e.id == widget.estimateId)
          .toList();
      if (list.isNotEmpty) {
        _estimate = list.first;
      }
    } catch (_) {}
    setState(() => _isLoading = false);
  }

  Future<void> _updateStatus(String newStatus) async {
    final estimateProvider = context.read<EstimateProvider>();
    final success =
        await estimateProvider.updateStatus(widget.estimateId, newStatus);
    if (!mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status updated to $newStatus'),
          backgroundColor: AppColors.success,
        ),
      );
      _loadEstimate();
    }
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Estimate'),
        content: const Text(
            'Are you sure you want to delete this estimate? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final estimateProvider = context.read<EstimateProvider>();
      final success = await estimateProvider.deleteEstimate(widget.estimateId);
      if (success && mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body:
            Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    if (_estimate == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Estimate Details')),
        body: const Center(child: Text('Estimate not found')),
      );
    }

    final est = _estimate!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(est.estimateNumber,
            style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Estimate',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EstimateFormScreen(existingEstimate: est),
                ),
              );
              _loadEstimate();
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.error),
            tooltip: 'Delete Estimate',
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status & Quick Action Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Current Status',
                            style: TextStyle(
                                fontSize: 13, color: AppColors.textSecondary)),
                        StatusBadge(status: est.status),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text('Change Status:',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: AppConstants.estimateStatuses.map((status) {
                        final isCurrent = est.status == status;
                        return ChoiceChip(
                          label: Text(status),
                          selected: isCurrent,
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: isCurrent
                                ? Colors.white
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                          ),
                          onSelected: (selected) {
                            if (selected && !isCurrent) {
                              _updateStatus(status);
                            }
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Client & Dates Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Client Information',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(
                      est.client?.name ?? 'Client Name',
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary),
                    ),
                    if (est.client?.address != null &&
                        est.client!.address.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(est.client!.address,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.textSecondary)),
                    ],
                    if (est.client?.phone != null &&
                        est.client!.phone.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('Phone: ${est.client!.phone}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                    ],
                    if (est.client?.email != null &&
                        est.client!.email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text('Email: ${est.client!.email}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textMuted)),
                    ],
                    const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider()),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Estimate Date',
                                style: TextStyle(
                                    fontSize: 11, color: AppColors.textMuted)),
                            const SizedBox(height: 2),
                            Text(Formatters.formatDate(est.estimateDate),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                        if (est.expiryDate != null)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Valid Until',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted)),
                              const SizedBox(height: 2),
                              Text(Formatters.formatDate(est.expiryDate),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Items List Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Line Items',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    ...est.items.map((item) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 4,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.description,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.quantity} × ${Formatters.formatCurrency(item.unitCost, currency: est.currency)}  (${item.taxRate}% Tax)',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                Formatters.formatCurrency(item.totalWithTax,
                                    currency: est.currency),
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    const Divider(),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Subtotal:',
                            style: TextStyle(
                                fontSize: 13, color: AppColors.textSecondary)),
                        Text(Formatters.formatCurrency(est.subtotal,
                            currency: est.currency)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Tax Total:',
                            style: TextStyle(
                                fontSize: 13, color: AppColors.textSecondary)),
                        Text(Formatters.formatCurrency(est.taxTotal,
                            currency: est.currency)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Grand Total:',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold)),
                        Text(
                          Formatters.formatCurrency(est.totalAmount,
                              currency: est.currency),
                          style: const TextStyle(
                              fontSize: 18,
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

            // Terms & Notes
            if (est.terms.isNotEmpty || est.notes.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (est.terms.isNotEmpty) ...[
                        const Text('Terms & Conditions',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(est.terms,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textSecondary)),
                        const SizedBox(height: 12),
                      ],
                      if (est.notes.isNotEmpty) ...[
                        const Text('Notes',
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(est.notes,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 24),

            // Preview & Export PDF Button
            CustomButton(
              text: 'View & Share PDF',
              icon: Icons.picture_as_pdf,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EstimatePreviewScreen(estimate: est),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
