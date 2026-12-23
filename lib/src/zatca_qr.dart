import 'dart:convert';
import 'dart:typed_data';

import 'amount.dart';

/// The ZATCA e-invoice QR code: Base64 of TLV (tag, length, value) fields.
///
/// [encode] builds the five fields that every Saudi simplified tax invoice
/// QR code carries (seller name, VAT number, timestamp, total with VAT, VAT
/// total). This is what Phase 1 ("generation") requires.
///
/// Phase 2 ("integration") adds a hash, a digital signature and a public key
/// (tags 6 to 9) produced by your e-invoicing backend after it signs the
/// invoice XML. This package does not sign. When your backend returns the
/// signed QR string, pass it as-is to `buildInvoicePdf(qrData: ...)`, and use
/// [decode] to read it.
abstract final class ZatcaQr {
  /// Builds the Base64 TLV string for the five Phase 1 fields.
  ///
  /// [timestamp] is written in UTC as `yyyy-MM-ddTHH:mm:ssZ`. Each value must
  /// fit in 255 UTF-8 bytes.
  static String encode({
    required String sellerName,
    required String vatNumber,
    required DateTime timestamp,
    required Amount total,
    required Amount vat,
  }) {
    final fields = <int, String>{
      1: sellerName,
      2: vatNumber,
      3: formatTimestamp(timestamp),
      4: total.toPlainString(),
      5: vat.toPlainString(),
    };
    final bytes = BytesBuilder();
    fields.forEach((tag, value) {
      final encoded = utf8.encode(value);
      if (encoded.length > 255) {
        throw ArgumentError.value(
          value,
          'tag $tag',
          'must be at most 255 UTF-8 bytes',
        );
      }
      bytes
        ..addByte(tag)
        ..addByte(encoded.length)
        ..add(encoded);
    });
    return base64.encode(bytes.toBytes());
  }

  /// Reads any ZATCA TLV QR string, Phase 1 or Phase 2.
  ///
  /// Throws [FormatException] when the data isn't valid Base64 TLV.
  static ZatcaQrData decode(String base64Data) {
    final Uint8List bytes;
    try {
      bytes = base64.decode(base64Data.trim());
    } on FormatException {
      throw const FormatException('ZATCA QR data is not valid Base64');
    }
    final fields = <int, Uint8List>{};
    var i = 0;
    while (i < bytes.length) {
      if (i + 2 > bytes.length) {
        throw const FormatException('Truncated TLV header');
      }
      final tag = bytes[i];
      final length = bytes[i + 1];
      final start = i + 2;
      final end = start + length;
      if (end > bytes.length) {
        throw FormatException('TLV field $tag is longer than the data');
      }
      fields[tag] = Uint8List.sublistView(bytes, start, end);
      i = end;
    }
    return ZatcaQrData(fields);
  }

  /// Formats [time] the way the QR code expects: UTC, no milliseconds.
  static String formatTimestamp(DateTime time) {
    final u = time.toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${u.year.toString().padLeft(4, '0')}-${two(u.month)}-${two(u.day)}'
        'T${two(u.hour)}:${two(u.minute)}:${two(u.second)}Z';
  }
}

/// Fields read from a ZATCA QR code. See [ZatcaQr.decode].
class ZatcaQrData {
  /// Wraps raw fields by tag.
  const ZatcaQrData(this.fields);

  /// Raw bytes by tag number.
  final Map<int, Uint8List> fields;

  String? _text(int tag) {
    final f = fields[tag];
    return f == null ? null : utf8.decode(f, allowMalformed: true);
  }

  /// Tag 1.
  String? get sellerName => _text(1);

  /// Tag 2.
  String? get vatNumber => _text(2);

  /// Tag 3, parsed. `null` when missing or unreadable.
  DateTime? get timestamp {
    final t = _text(3);
    return t == null ? null : DateTime.tryParse(t);
  }

  /// Tag 4, as written.
  String? get total => _text(4);

  /// Tag 5, as written.
  String? get vat => _text(5);

  /// Whether Phase 2 fields (tags 6 and up) are present.
  bool get hasSignature => fields.keys.any((t) => t >= 6);
}

/// Whether [vat] has the shape of a Saudi VAT number: 15 digits that start
/// and end with 3. This checks the format only, not registration.
bool isValidSaudiVatNumber(String vat) => RegExp(r'^3\d{13}3$').hasMatch(vat);
