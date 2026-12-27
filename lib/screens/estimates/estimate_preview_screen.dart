import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/pdf_generator.dart';
import '../../data/models/estimate_model.dart';
import '../../providers/auth_provider.dart';

class EstimatePreviewScreen extends StatelessWidget {
  final EstimateModel estimate;
  final Uint8List? signatureBytes;

  const EstimatePreviewScreen({
    super.key,
    required this.estimate,
    this.signatureBytes,
  });

  @override
  Widget build(BuildContext context) {
    final user = context.read<AuthProvider>().currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Preview: ${estimate.estimateNumber}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: PdfPreview(
        build: (format) => PdfGenerator.generateEstimatePdf(
          estimate: estimate,
          user: user!,
          signatureImageBytes: signatureBytes,
        ),
        canChangeOrientation: false,
        canChangePageFormat: false,
        canDebug: false,
        maxPageWidth: 700,
        pdfFileName: 'Estimate_${estimate.estimateNumber}.pdf',
        actions: [
          PdfPreviewAction(
            icon: const Icon(Icons.share_outlined),
            onPressed: (context, build, pageFormat) async {
              final bytes = await build(pageFormat);
              await PdfGenerator.shareEstimate(bytes, estimate.estimateNumber);
            },
          ),
        ],
      ),
    );
  }
}
