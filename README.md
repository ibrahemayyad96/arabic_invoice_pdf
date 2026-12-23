# arabic_invoice_pdf

Bilingual Arabic and English tax invoices as PDF, with VAT math that adds up
and the Saudi ZATCA e-invoice QR code.

![Invoice](https://raw.githubusercontent.com/ibrahemayyad96/arabic_invoice_pdf/main/doc/invoice.png)

- **Right-to-left done properly**: Arabic labels with English underneath,
  numbers and codes kept left-to-right, columns that read from the right.
- **Money without float errors**: amounts are whole halalas (`Amount`), VAT is
  rounded per line, and the printed lines always add up to the printed
  totals. Two- and three-decimal currencies (SAR, KWD).
- **ZATCA QR code**: encodes the five Phase 1 fields as Base64 TLV, verified
  against ZATCA's published sample, and decodes Phase 1 and Phase 2 codes.
- **A4 or 80 mm receipt rolls**, standard (B2B) or simplified (B2C).
- Pure Dart on top of [`pdf`](https://pub.dev/packages/pdf): works in Flutter
  apps (pair it with [`printing`](https://pub.dev/packages/printing) to
  preview, share or print) and on a Dart server.

## Install

```sh
dart pub add arabic_invoice_pdf
```

## Use

```dart
import 'package:arabic_invoice_pdf/arabic_invoice_pdf.dart';
import 'package:pdf/widgets.dart' as pw;

final font = pw.Font.ttf(await rootBundle.load('assets/fonts/NotoNaskhArabic-Regular.ttf'));
final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/NotoNaskhArabic-Bold.ttf'));

final invoice = Invoice(
  number: 'INV-2026-0042',
  issuedAt: DateTime.now(),
  seller: const Party(
    name: 'Al Noor Coffee Roasters',
    nameAr: 'محمصة النور للقهوة',
    vatNumber: '300000000000003',
  ),
  lines: const [
    InvoiceLine(
      description: 'Arabic coffee, 1 kg',
      descriptionAr: 'قهوة عربية، ١ كغ',
      quantity: 4,
      unitPrice: 85.5, // before VAT
    ),
  ],
);

final bytes = await buildInvoicePdf(invoice, arabicFont: font, arabicBoldFont: bold);

// Flutter: preview and print with package:printing
await Printing.layoutPdf(onLayout: (_) async => bytes);
```

PDF's built-in fonts can't draw Arabic, so pass any Arabic TTF: Noto Naskh
Arabic, Cairo, Tajawal or your brand font.

### Receipt printers

```dart
import 'package:pdf/pdf.dart'; // for PdfPageFormat

await buildInvoicePdf(invoice,
    arabicFont: font, pageFormat: PdfPageFormat.roll80);
```

### Totals only

```dart
final t = invoice.totals();
print('${t.net} + ${t.vat} = ${t.gross}'); // 342.00 + 51.30 = 393.30
```

`Amount.of(12.5)` converts once, rounding half up; after that everything is
integer math. `amount.format()` gives `1,234.50`, `toPlainString()` gives
`1234.50`.

## ZATCA QR code

When the seller has a VAT number, the invoice gets a QR code with the five
fields required for simplified tax invoices: seller name, VAT number,
timestamp, total with VAT and VAT total.

```dart
final qr = ZatcaQr.encode(
  sellerName: 'محمصة النور للقهوة',
  vatNumber: '300000000000003',
  timestamp: DateTime.now(),
  total: t.gross,
  vat: t.vat,
);

final data = ZatcaQr.decode(qr);
print(data.sellerName); // محمصة النور للقهوة
```

**Phase 2 (integration).** Since 2023 ZATCA is rolling out Phase 2, where the
QR code also carries the invoice hash, a digital signature and a public key.
Those come from signing the invoice XML with the certificate ZATCA issued to
your solution, which happens on your e-invoicing backend, not in this
package. Pass the QR string your backend returns and it is printed as-is:

```dart
await buildInvoicePdf(invoice, arabicFont: font, qrData: signedQrFromBackend);
```

Check which phase and wave apply to your business with ZATCA or your tax
adviser; this package helps you render invoices and is not tax advice.

## Customise

- `labels: InvoiceLabels(...)` renames any text. Leave a `BiText`'s English
  empty for an Arabic-only invoice.
- `accent`, `logo`, `formatDate`, `notes`, `showQr`.
- `buildInvoiceDocument` returns the `pw.Document` if you want to add pages.

## Development

The PDF tests and the example need a font that isn't shipped here:

```sh
sh tool/fetch_test_font.sh
dart test
dart run example/main.dart
```

## License

MIT. Noto Naskh Arabic, used in the tests, is under the SIL Open Font
License and is downloaded, not redistributed.
