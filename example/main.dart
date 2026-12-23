// Writes example/invoice.pdf and example/receipt.pdf.
//
// The package doesn't bundle a font. Get Noto Naskh Arabic first:
//   sh tool/fetch_test_font.sh
//   dart run example/main.dart
//
// In a Flutter app, load a font from your assets instead:
//   final font = pw.Font.ttf(await rootBundle.load('assets/fonts/Cairo.ttf'));
import 'dart:io';
import 'dart:typed_data';

import 'package:arabic_invoice_pdf/arabic_invoice_pdf.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

Future<void> main() async {
  pw.Font load(String name) => pw.Font.ttf(
    ByteData.sublistView(File('test/fonts/$name').readAsBytesSync()),
  );
  final regular = load('NotoNaskhArabic-Regular.ttf');
  final bold = load('NotoNaskhArabic-Bold.ttf');

  final invoice = Invoice(
    number: 'INV-2026-0042',
    issuedAt: DateTime(2026, 12, 14, 10, 30),
    type: InvoiceType.standard,
    seller: const Party(
      name: 'Al Noor Coffee Roasters',
      nameAr: 'محمصة النور للقهوة',
      vatNumber: '300000000000003',
      crNumber: '1010000000',
      addressAr: 'طريق الملك فهد، الرياض',
      address: 'King Fahd Road, Riyadh',
    ),
    buyer: const Party(
      name: 'Example Hotels',
      nameAr: 'فنادق المثال',
      vatNumber: '311111111111113',
    ),
    lines: const [
      InvoiceLine(
        description: 'Arabic coffee, 1 kg',
        descriptionAr: 'قهوة عربية، ١ كغ',
        quantity: 4,
        unitPrice: 85.5,
      ),
      InvoiceLine(
        description: 'Saffron, 10 g',
        descriptionAr: 'زعفران، ١٠ غرام',
        quantity: 2,
        unitPrice: 49.99,
        discount: 5,
      ),
      InvoiceLine(
        description: 'Delivery',
        descriptionAr: 'توصيل',
        quantity: 1,
        unitPrice: 20,
      ),
    ],
    notes: 'شكراً لتعاملكم معنا. Thank you for your business.',
  );

  final totals = invoice.totals();
  print(
    'Net ${totals.net.format()}, VAT ${totals.vat.format()}, '
    'total ${totals.gross.format()} ${invoice.currency}',
  );

  await File('example/invoice.pdf').writeAsBytes(
    await buildInvoicePdf(invoice, arabicFont: regular, arabicBoldFont: bold),
  );

  final receipt = Invoice(
    number: 'R-1088',
    issuedAt: DateTime(2026, 12, 14, 18, 5),
    seller: invoice.seller,
    lines: invoice.lines.take(2).toList(),
  );
  await File('example/receipt.pdf').writeAsBytes(
    await buildInvoicePdf(
      receipt,
      arabicFont: regular,
      arabicBoldFont: bold,
      pageFormat: PdfPageFormat.roll80,
    ),
  );
  print('Wrote example/invoice.pdf and example/receipt.pdf');
}
