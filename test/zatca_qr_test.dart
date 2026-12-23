import 'dart:convert';

import 'package:arabic_invoice_pdf/arabic_invoice_pdf.dart';
import 'package:test/test.dart';

void main() {
  test('encodes the five Phase 1 fields as TLV', () {
    final qr = ZatcaQr.encode(
      sellerName: 'Bobs Records',
      vatNumber: '310122393500003',
      timestamp: DateTime.utc(2022, 4, 25, 15, 30),
      total: Amount.of(1000),
      vat: Amount.of(150),
    );
    expect(
      qr,
      'AQxCb2JzIFJlY29yZHMCDzMxMDEyMjM5MzUwMDAwMwMUMjAyMi0wNC0yNVQxNTozMDowMFoEBzEwMDAuMDAFBjE1MC4wMA==',
    );
  });

  test('round-trips Arabic names (lengths are UTF-8 bytes)', () {
    final qr = ZatcaQr.encode(
      sellerName: 'متجر التجربة',
      vatNumber: '300000000000003',
      timestamp: DateTime.utc(2026, 12, 1, 9, 5, 7),
      total: Amount.of(115),
      vat: Amount.of(15),
    );
    final bytes = base64.decode(qr);
    expect(bytes[0], 1);
    expect(bytes[1], utf8.encode('متجر التجربة').length);
    final data = ZatcaQr.decode(qr);
    expect(data.sellerName, 'متجر التجربة');
    expect(data.vatNumber, '300000000000003');
    expect(data.timestamp, DateTime.utc(2026, 12, 1, 9, 5, 7));
    expect(data.total, '115.00');
    expect(data.vat, '15.00');
    expect(data.hasSignature, isFalse);
  });

  test('timestamp is written in UTC without milliseconds', () {
    expect(
      ZatcaQr.formatTimestamp(DateTime.utc(2026, 1, 2, 3, 4, 5, 678)),
      '2026-01-02T03:04:05Z',
    );
  });

  test('rejects values over 255 bytes', () {
    expect(
      () => ZatcaQr.encode(
        sellerName: 'x' * 256,
        vatNumber: '300000000000003',
        timestamp: DateTime.utc(2026),
        total: Amount.zero,
        vat: Amount.zero,
      ),
      throwsArgumentError,
    );
  });

  test('decode reads Phase 2 tags and rejects bad data', () {
    final phase2 = base64.encode([
      ...base64.decode(
        ZatcaQr.encode(
          sellerName: 'A',
          vatNumber: '300000000000003',
          timestamp: DateTime.utc(2026),
          total: Amount.zero,
          vat: Amount.zero,
        ),
      ),
      6, 3, 1, 2, 3, // a fake hash
    ]);
    expect(ZatcaQr.decode(phase2).hasSignature, isTrue);
    expect(() => ZatcaQr.decode('%%%'), throwsFormatException);
    expect(
      () => ZatcaQr.decode(base64.encode([1, 9, 65])),
      throwsFormatException,
    );
  });

  test('Saudi VAT number shape', () {
    expect(isValidSaudiVatNumber('310122393500003'), isTrue);
    expect(isValidSaudiVatNumber('210122393500003'), isFalse);
    expect(isValidSaudiVatNumber('31012239350000'), isFalse);
  });
}
