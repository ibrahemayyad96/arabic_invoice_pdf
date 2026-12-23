import 'package:arabic_invoice_pdf/arabic_invoice_pdf.dart';
import 'package:test/test.dart';

void main() {
  const seller = Party(name: 'Demo Store', vatNumber: '300000000000003');

  test('totals are sums of rounded lines', () {
    final invoice = Invoice(
      number: 'INV-1',
      issuedAt: DateTime.utc(2026, 12, 1),
      seller: seller,
      lines: const [
        InvoiceLine(description: 'Coffee', quantity: 3, unitPrice: 10.03),
        InvoiceLine(
          description: 'Cake',
          quantity: 1,
          unitPrice: 25,
          discount: 5,
        ),
        InvoiceLine(
          description: 'Book',
          quantity: 1,
          unitPrice: 40,
          vatRate: 0,
        ),
      ],
    );
    final t = invoice.totals();
    expect(t.lines.map((l) => l.net.toPlainString()), [
      '30.09',
      '20.00',
      '40.00',
    ]);
    expect(t.lines.map((l) => l.vat.toPlainString()), ['4.51', '3.00', '0.00']);
    expect(t.net.toPlainString(), '90.09');
    expect(t.vat.toPlainString(), '7.51');
    expect(t.gross.toPlainString(), '97.60');
    expect(t.discount.toPlainString(), '5.00');
  });

  test('three-decimal currencies', () {
    final invoice = Invoice(
      number: 'K-1',
      issuedAt: DateTime.utc(2026),
      seller: seller,
      currency: 'KWD',
      decimals: 3,
      lines: const [
        InvoiceLine(
          description: 'Item',
          quantity: 2,
          unitPrice: 1.2345,
          vatRate: 0,
        ),
      ],
    );
    expect(invoice.totals().gross.toPlainString(), '2.469');
  });
}
