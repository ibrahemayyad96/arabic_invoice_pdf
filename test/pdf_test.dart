import 'dart:io';
import 'dart:typed_data';

import 'package:arabic_invoice_pdf/arabic_invoice_pdf.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:test/test.dart';

// Run tool/fetch_test_font.sh once to download the font these tests use.
final _regular = File('test/fonts/NotoNaskhArabic-Regular.ttf');
final _bold = File('test/fonts/NotoNaskhArabic-Bold.ttf');

pw.Font _font(File f) => pw.Font.ttf(ByteData.sublistView(f.readAsBytesSync()));

final _invoice = Invoice(
  number: 'INV-2026-0001',
  issuedAt: DateTime.utc(2026, 12, 14, 10, 30),
  type: InvoiceType.standard,
  seller: const Party(
    name: 'Demo Coffee Co.',
    nameAr: 'شركة القهوة التجريبية',
    vatNumber: '300000000000003',
    crNumber: '1010000000',
    addressAr: 'الرياض، المملكة العربية السعودية',
  ),
  buyer: const Party(
    name: 'Example Trading',
    nameAr: 'مؤسسة المثال',
    vatNumber: '311111111111113',
  ),
  lines: const [
    InvoiceLine(
      description: 'Arabic coffee 1 kg',
      descriptionAr: 'قهوة عربية ١ كغ',
      quantity: 2,
      unitPrice: 85.5,
    ),
    InvoiceLine(
      description: 'Dates box',
      descriptionAr: 'علبة تمر',
      quantity: 1,
      unitPrice: 40,
      discount: 4,
    ),
  ],
  notes: 'شكراً لتسوقكم معنا',
);

void main() {
  final skip = _regular.existsSync()
      ? false
      : 'Run tool/fetch_test_font.sh to download the test font';

  test('renders an A4 invoice', () async {
    final bytes = await buildInvoicePdf(
      _invoice,
      arabicFont: _font(_regular),
      arabicBoldFont: _font(_bold),
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(5000));
  }, skip: skip);

  test('renders an 80 mm receipt without QR or buyer', () async {
    final receipt = Invoice(
      number: 'R-9',
      issuedAt: DateTime.utc(2026, 12, 14),
      seller: _invoice.seller,
      lines: _invoice.lines,
    );
    final bytes = await buildInvoicePdf(
      receipt,
      arabicFont: _font(_regular),
      pageFormat: PdfPageFormat.roll80,
      showQr: false,
    );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  }, skip: skip);

  test('accepts a backend-signed QR string as-is', () async {
    final doc = buildInvoiceDocument(
      _invoice,
      arabicFont: _font(_regular),
      qrData: 'AQFBAg8zMDA=',
    );
    expect(await doc.save(), isNotEmpty);
  }, skip: skip);
}
