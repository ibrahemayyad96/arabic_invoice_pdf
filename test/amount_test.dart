import 'package:arabic_invoice_pdf/arabic_invoice_pdf.dart';
import 'package:test/test.dart';

void main() {
  test('converts major units without float drift', () {
    expect(Amount.of(0.1).minor + Amount.of(0.2).minor, Amount.of(0.3).minor);
    expect(Amount.of(1.005).minor, 101);
    expect(Amount.of(2.675).minor, 268);
    expect(Amount.of(-1.005).minor, -101);
  });

  test('formats plain and grouped', () {
    expect(Amount.of(1150).toPlainString(), '1150.00');
    expect(Amount.of(1234567.5).format(), '1,234,567.50');
    expect(const Amount(5).toPlainString(), '0.05');
    expect(const Amount(-123456).format(), '-1,234.56');
    expect(Amount.of(12.345, decimals: 3).toPlainString(), '12.345');
    expect(const Amount(42, decimals: 0).toPlainString(), '42');
  });

  test('percent rounds half up per line', () {
    expect(Amount.of(10.03).percent(0.15).minor, 150); // 150.45 -> 150
    expect(Amount.of(10.10).percent(0.15).minor, 152); // 151.5 -> 152
  });

  test('equality and ordering', () {
    expect(Amount.of(1), const Amount(100));
    expect(Amount.of(1).compareTo(Amount.of(2)), lessThan(0));
  });
}
