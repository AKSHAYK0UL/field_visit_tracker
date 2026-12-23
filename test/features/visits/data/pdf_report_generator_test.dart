import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:field_visit_tracker/features/visits/data/services/pdf_report_generator.dart';
import 'package:field_visit_tracker/features/visits/domain/entities/visit.dart';

void main() {
  test('generates a PDF file with the correct date-specific filename', () async {
    final temporaryDirectory =
        await Directory.systemTemp.createTemp('field-visits-pdf-');
    addTearDown(() => temporaryDirectory.delete(recursive: true));

    final generator = PdfReportGenerator(directoryOverride: temporaryDirectory);

    final visit = Visit(
      id: 'uuid-pdf',
      shopName: 'Test Shop',
      outcome: VisitOutcome.successful,
      note: 'PDF test note',
      createdAt: DateTime(2026, 12, 19, 14, 0),
      syncStatus: SyncStatus.synced,
    );

    final filePath =
        await generator.generate(DateTime(2026, 12, 19), [visit]);
    final file = File(filePath);

    expect(await file.exists(), isTrue);
    expect(file.uri.pathSegments.last, 'visits_2026-12-19.pdf');
    // PDF files start with the %PDF- header
    final bytes = await file.readAsBytes();
    expect(String.fromCharCodes(bytes.take(5)), equals('%PDF-'));
  });
}
