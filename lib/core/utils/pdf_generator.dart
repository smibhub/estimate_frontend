import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../data/models/estimate_model.dart';
import '../../data/models/user_model.dart';
import 'formatters.dart';

class PdfGenerator {
  static Future<Uint8List> generateEstimatePdf({
    required EstimateModel estimate,
    required UserModel user,
    Uint8List? signatureImageBytes,
  }) async {
    final pdf = pw.Document();

    final font = await PdfGoogleFonts.interRegular();
    final fontBold = await PdfGoogleFonts.interBold();
    final fontSemiBold = await PdfGoogleFonts.interSemiBold();

    final currency = estimate.currency;
    final currencySymbol = Formatters.getCurrencySymbol(currency);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        theme: pw.ThemeData.withFont(
          base: font,
          bold: fontBold,
        ),
        header: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Company Info (From)
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          user.companyName.isNotEmpty
                              ? user.companyName
                              : 'YOUR COMPANY',
                          style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 20,
                            color: PdfColors.blue800,
                          ),
                        ),
                        pw.SizedBox(height: 6),
                        if (user.address.isNotEmpty)
                          pw.Text(
                            user.address,
                            style: const pw.TextStyle(
                              fontSize: 10,
                              color: PdfColors.grey700,
                              lineSpacing: 2,
                            ),
                          ),
                        if (user.phone.isNotEmpty)
                          pw.Text(
                            'Phone: ${user.phone}',
                            style: const pw.TextStyle(
                                fontSize: 10, color: PdfColors.grey700),
                          ),
                        if (user.email.isNotEmpty)
                          pw.Text(
                            'Email: ${user.email}',
                            style: const pw.TextStyle(
                                fontSize: 10, color: PdfColors.grey700),
                          ),
                      ],
                    ),
                  ),
                  // Estimate Details (Right)
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: const pw.BoxDecoration(
                          color: PdfColors.blue50,
                          borderRadius:
                              pw.BorderRadius.all(pw.Radius.circular(4)),
                        ),
                        child: pw.Text(
                          'ESTIMATE',
                          style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 18,
                            color: PdfColors.blue800,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ),
                      pw.SizedBox(height: 8),
                      pw.Text(
                        'Estimate #: ${estimate.estimateNumber}',
                        style: pw.TextStyle(font: fontSemiBold, fontSize: 11),
                      ),
                      pw.Text(
                        'Date: ${Formatters.formatDate(estimate.estimateDate)}',
                        style: const pw.TextStyle(
                            fontSize: 10, color: PdfColors.grey700),
                      ),
                      if (estimate.expiryDate != null &&
                          estimate.expiryDate!.isNotEmpty)
                        pw.Text(
                          'Valid Until: ${Formatters.formatDate(estimate.expiryDate)}',
                          style: const pw.TextStyle(
                              fontSize: 10, color: PdfColors.grey700),
                        ),
                      pw.SizedBox(height: 4),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: pw.BoxDecoration(
                          color: estimate.status == 'Accepted'
                              ? PdfColors.green50
                              : estimate.status == 'Rejected'
                                  ? PdfColors.red50
                                  : PdfColors.grey100,
                          borderRadius:
                              const pw.BorderRadius.all(pw.Radius.circular(3)),
                        ),
                        child: pw.Text(
                          'Status: ${estimate.status}',
                          style: pw.TextStyle(
                            fontSize: 9,
                            font: fontBold,
                            color: estimate.status == 'Accepted'
                                ? PdfColors.green800
                                : estimate.status == 'Rejected'
                                    ? PdfColors.red800
                                    : PdfColors.grey800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 16),
              pw.Divider(color: PdfColors.grey300, thickness: 1),
              pw.SizedBox(height: 12),
              // Bill To Section
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: const pw.BoxDecoration(
                  color: PdfColors.grey50,
                  borderRadius: pw.BorderRadius.all(pw.Radius.circular(4)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'ESTIMATE FOR (BILL TO):',
                      style: pw.TextStyle(
                        font: fontBold,
                        fontSize: 9,
                        color: PdfColors.grey600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      estimate.client?.name ?? 'Client Name',
                      style: pw.TextStyle(
                          font: fontBold, fontSize: 13, color: PdfColors.black),
                    ),
                    if (estimate.client?.address != null &&
                        estimate.client!.address.isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        estimate.client!.address,
                        style: const pw.TextStyle(
                            fontSize: 10, color: PdfColors.grey800),
                      ),
                    ],
                    if (estimate.client?.phone != null &&
                        estimate.client!.phone.isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Phone: ${estimate.client!.phone}',
                        style: const pw.TextStyle(
                            fontSize: 9, color: PdfColors.grey700),
                      ),
                    ],
                    if (estimate.client?.email != null &&
                        estimate.client!.email.isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Email: ${estimate.client!.email}',
                        style: const pw.TextStyle(
                            fontSize: 9, color: PdfColors.grey700),
                      ),
                    ],
                  ],
                ),
              ),
              pw.SizedBox(height: 16),
            ],
          );
        },
        build: (pw.Context context) {
          return [
            // Items Table
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
              columnWidths: {
                0: const pw.FixedColumnWidth(28),
                1: const pw.FlexColumnWidth(4),
                2: const pw.FlexColumnWidth(1.2),
                3: const pw.FlexColumnWidth(1.6),
                4: const pw.FlexColumnWidth(1.2),
                5: const pw.FlexColumnWidth(1.8),
              },
              children: [
                // Header row
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.blue800),
                  children: [
                    _cell('#', fontBold,
                        align: pw.TextAlign.center, textColor: PdfColors.white),
                    _cell('Description / Item', fontBold,
                        textColor: PdfColors.white),
                    _cell('Qty', fontBold,
                        align: pw.TextAlign.center, textColor: PdfColors.white),
                    _cell('Unit Cost', fontBold,
                        align: pw.TextAlign.right, textColor: PdfColors.white),
                    _cell('Tax %', fontBold,
                        align: pw.TextAlign.center, textColor: PdfColors.white),
                    _cell('Amount', fontBold,
                        align: pw.TextAlign.right, textColor: PdfColors.white),
                  ],
                ),
                // Data rows
                for (int i = 0; i < estimate.items.length; i++)
                  pw.TableRow(
                    decoration: pw.BoxDecoration(
                      color: i % 2 == 0 ? PdfColors.white : PdfColors.grey50,
                    ),
                    children: [
                      _cell('${i + 1}', font, align: pw.TextAlign.center),
                      _cell(estimate.items[i].description, font),
                      _cell('${estimate.items[i].quantity}', font,
                          align: pw.TextAlign.center),
                      _cell(
                          '$currencySymbol ${estimate.items[i].unitCost.toStringAsFixed(2)}',
                          font,
                          align: pw.TextAlign.right),
                      _cell('${estimate.items[i].taxRate}%', font,
                          align: pw.TextAlign.center),
                      _cell(
                          '$currencySymbol ${estimate.items[i].amount.toStringAsFixed(2)}',
                          fontSemiBold,
                          align: pw.TextAlign.right),
                    ],
                  ),
              ],
            ),
            pw.SizedBox(height: 16),

            // Totals Section
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Container(
                  width: 240,
                  child: pw.Column(
                    children: [
                      _summaryRow(
                          'Subtotal',
                          '$currencySymbol ${estimate.subtotal.toStringAsFixed(2)}',
                          font),
                      pw.SizedBox(height: 4),
                      _summaryRow(
                          'Estimated Tax',
                          '$currencySymbol ${estimate.taxTotal.toStringAsFixed(2)}',
                          font),
                      pw.SizedBox(height: 6),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: const pw.BoxDecoration(
                          color: PdfColors.blue800,
                          borderRadius:
                              pw.BorderRadius.all(pw.Radius.circular(4)),
                        ),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              'TOTAL DUE',
                              style: pw.TextStyle(
                                  font: fontBold,
                                  fontSize: 12,
                                  color: PdfColors.white),
                            ),
                            pw.Text(
                              '$currencySymbol ${estimate.totalAmount.toStringAsFixed(2)}',
                              style: pw.TextStyle(
                                  font: fontBold,
                                  fontSize: 13,
                                  color: PdfColors.white),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 24),

            // Terms and Conditions & Notes
            if (estimate.terms.isNotEmpty || estimate.notes.isNotEmpty)
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border:
                      pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(4)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (estimate.terms.isNotEmpty) ...[
                      pw.Text(
                        'Terms & Conditions:',
                        style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 10,
                            color: PdfColors.black),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        estimate.terms,
                        style: const pw.TextStyle(
                            fontSize: 9, color: PdfColors.grey700),
                      ),
                      pw.SizedBox(height: 8),
                    ],
                    if (estimate.notes.isNotEmpty) ...[
                      pw.Text(
                        'Notes:',
                        style: pw.TextStyle(
                            font: fontBold,
                            fontSize: 10,
                            color: PdfColors.black),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        estimate.notes,
                        style: const pw.TextStyle(
                            fontSize: 9, color: PdfColors.grey700),
                      ),
                    ],
                  ],
                ),
              ),

            // Signature Pad Section
            if (signatureImageBytes != null) ...[
              pw.SizedBox(height: 20),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Container(
                        height: 60,
                        width: 140,
                        child: pw.Image(pw.MemoryImage(signatureImageBytes)),
                      ),
                      pw.Container(
                        width: 150,
                        height: 1,
                        color: PdfColors.grey400,
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Authorized Signature',
                        style: pw.TextStyle(
                            font: fontSemiBold,
                            fontSize: 9,
                            color: PdfColors.grey700),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ];
        },
        footer: (pw.Context context) {
          return pw.Container(
            alignment: pw.Alignment.centerRight,
            margin: const pw.EdgeInsets.only(top: 16),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Generated with SMIB Estimates',
                  style:
                      const pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
                ),
                pw.Text(
                  'Page ${context.pageNumber} of ${context.pagesCount}',
                  style:
                      const pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
                ),
              ],
            ),
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _cell(
    String text,
    pw.Font font, {
    pw.TextAlign align = pw.TextAlign.left,
    PdfColor textColor = PdfColors.black,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          font: font,
          fontSize: 9,
          color: textColor,
        ),
      ),
    );
  }

  static pw.Widget _summaryRow(String label, String value, pw.Font font) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
                font: font, fontSize: 10, color: PdfColors.grey700),
          ),
          pw.Text(
            value,
            style:
                pw.TextStyle(font: font, fontSize: 10, color: PdfColors.black),
          ),
        ],
      ),
    );
  }

  static Future<void> printEstimate(
      Uint8List pdfBytes, String estimateNumber) async {
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdfBytes,
      name: 'Estimate_$estimateNumber.pdf',
    );
  }

  static Future<void> shareEstimate(
      Uint8List pdfBytes, String estimateNumber) async {
    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: 'Estimate_$estimateNumber.pdf',
    );
  }
}
