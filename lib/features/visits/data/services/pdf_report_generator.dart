import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../domain/entities/visit.dart';

// Generates a PDF report of visits for a given date.

class PdfReportGenerator {
  PdfReportGenerator({Directory? directoryOverride})
      : _directoryOverride = directoryOverride;

  final Directory? _directoryOverride;

  Future<String> generate(DateTime date, List<Visit> visits) async {
    final dateLabel = DateFormat('d MMMM yyyy').format(date);
    final fileDate = DateFormat('yyyy-MM-dd').format(date);
    final timeFormat = DateFormat('h:mm a');

    final doc = pw.Document(
      title: 'Field Visits – $dateLabel',
      author: 'Field Visit Tracker',
    );

    // Pre-load images outside the builder 
    final visitImages = <String, pw.ImageProvider?>{};
    for (final visit in visits) {
      if (visit.photoPath != null) {
        final file = File(visit.photoPath!);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          visitImages[visit.id] = pw.MemoryImage(bytes);
        }
      }
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Field Visit Report',
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              dateLabel,
              style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
            ),
            pw.Text(
              '${visits.length} visit${visits.length == 1 ? '' : 's'}',
              style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey600),
            ),
            pw.Divider(thickness: 1, color: PdfColors.grey400),
            pw.SizedBox(height: 4),
          ],
        ),
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500),
          ),
        ),
        build: (ctx) => visits
            .asMap()
            .entries
            .map((entry) =>
                _buildVisitSection(entry.value, entry.key + 1, timeFormat,
                    visitImages[entry.value.id]))
            .toList(),
      ),
    );

    final directory = _directoryOverride ?? await getTemporaryDirectory();
    final fileName = 'visits_$fileDate.pdf';
    final file = File(path.join(directory.path, fileName));
    await file.writeAsBytes(await doc.save());
    return file.path;
  }

  pw.Widget _buildVisitSection(
    Visit visit,
    int index,
    DateFormat timeFormat,
    pw.ImageProvider? image,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Header row: index + shop name
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: pw.BoxDecoration(
            color: PdfColors.teal800,
            borderRadius: pw.BorderRadius.circular(4),
          ),
          child: pw.Row(
            children: [
              pw.Container(
                width: 22,
                height: 22,
                decoration: pw.BoxDecoration(
                  color: PdfColors.white,
                  shape: pw.BoxShape.circle,
                ),
                child: pw.Center(
                  child: pw.Text(
                    '$index',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.teal800,
                    ),
                  ),
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Text(
                visit.shopName,
                style: pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 8),

        // Details grid
        _infoRow('Outcome', visit.outcome.label),
        _infoRow(
          'Time',
          '${timeFormat.format(visit.createdAt.toLocal())}  ·  '
              '${DateFormat('d MMM yyyy').format(visit.createdAt.toLocal())}',
        ),
        _infoRow('Sync status', visit.syncStatus.label),
        if (visit.note != null && visit.note!.isNotEmpty)
          _infoRow('Note', visit.note!),

        // Shop photo
        if (image != null) ...[
          pw.SizedBox(height: 8),
          pw.ClipRRect(
            horizontalRadius: 4,
            verticalRadius: 4,
            child: pw.Image(image, height: 180, fit: pw.BoxFit.cover),
          ),
        ],

        pw.SizedBox(height: 16),
        pw.Divider(thickness: 0.5, color: PdfColors.grey300),
        pw.SizedBox(height: 10),
      ],
    );
  }

  pw.Widget _infoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 90,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey700,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(value,
                style: const pw.TextStyle(fontSize: 10)),
          ),
        ],
      ),
    );
  }
}
