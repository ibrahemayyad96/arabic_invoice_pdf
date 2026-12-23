import 'amount.dart';

/// Which kind of tax invoice this is.
enum InvoiceType {
  /// Business to consumer. Buyer details are optional.
  simplified,

  /// Business to business. Buyer details are expected.
  standard,
}

/// A seller or a buyer.
class Party {
  /// Creates a party. Give [nameAr] and [addressAr] for the Arabic side.
  const Party({
    required this.name,
    this.nameAr,
    this.vatNumber,
    this.crNumber,
    this.address,
    this.addressAr,
    this.phone,
  });

  /// Name in English (or the only name).
  final String name;

  /// Name in Arabic.
  final String? nameAr;

  /// VAT registration number.
  final String? vatNumber;

  /// Commercial registration number.
  final String? crNumber;

  /// Address in English.
  final String? address;

  /// Address in Arabic.
  final String? addressAr;

  /// Phone number.
  final String? phone;
}

/// One line of the invoice. Prices exclude VAT.
class InvoiceLine {
  /// Creates a line.
  const InvoiceLine({
    required this.description,
    this.descriptionAr,
    required this.quantity,
    required this.unitPrice,
    this.vatRate = 0.15,
    this.discount = 0,
  })  : assert(quantity > 0),
        assert(unitPrice >= 0),
        assert(vatRate >= 0 && vatRate < 1),
        assert(discount >= 0);

  /// What was sold, in English (or the only language).
  final String description;

  /// What was sold, in Arabic.
  final String? descriptionAr;

  /// How many.
  final num quantity;

  /// Price of one unit, before VAT, in major units.
  final num unitPrice;

  /// VAT rate, `0.15` for 15 %.
  final double vatRate;

  /// Discount on the whole line, before VAT, in major units.
  final num discount;
}

/// Computed amounts for one line.
class LineTotals {
  /// Creates line totals.
  const LineTotals({
    required this.line,
    required this.net,
    required this.vat,
  });

  /// The line these totals belong to.
  final InvoiceLine line;

  /// Quantity times unit price, minus discount, before VAT.
  final Amount net;

  /// VAT on [net].
  final Amount vat;

  /// [net] plus [vat].
  Amount get gross => net + vat;
}

/// Computed amounts for the whole invoice.
class InvoiceTotals {
  /// Creates totals.
  const InvoiceTotals({
    required this.lines,
    required this.net,
    required this.vat,
    required this.discount,
  });

  /// Per-line totals, in invoice order.
  final List<LineTotals> lines;

  /// Sum of line nets, before VAT.
  final Amount net;

  /// Sum of line VAT.
  final Amount vat;

  /// Sum of line discounts.
  final Amount discount;

  /// What the customer pays.
  Amount get gross => net + vat;
}

/// An invoice to render.
class Invoice {
  /// Creates an invoice.
  const Invoice({
    required this.number,
    required this.issuedAt,
    required this.seller,
    required this.lines,
    this.buyer,
    this.type = InvoiceType.simplified,
    this.currency = 'SAR',
    this.currencyAr = 'ر.س',
    this.decimals = 2,
    this.notes,
  });

  /// Invoice number.
  final String number;

  /// Issue date and time. Converted to UTC for the ZATCA QR code.
  final DateTime issuedAt;

  /// Who sells.
  final Party seller;

  /// Who buys. Expected for [InvoiceType.standard].
  final Party? buyer;

  /// What was sold.
  final List<InvoiceLine> lines;

  /// Simplified or standard.
  final InvoiceType type;

  /// Currency code shown in English.
  final String currency;

  /// Currency symbol shown in Arabic.
  final String currencyAr;

  /// Minor-unit digits of [currency]: 2 for SAR, 3 for KWD.
  final int decimals;

  /// Free text printed at the bottom.
  final String? notes;

  /// Computes the totals. Each line's net and VAT are rounded to the minor
  /// unit, and the invoice totals are sums of the rounded lines, so the
  /// printed lines always add up to the printed totals.
  InvoiceTotals totals() {
    var net = Amount(0, decimals: decimals);
    var vat = Amount(0, decimals: decimals);
    var discount = Amount(0, decimals: decimals);
    final perLine = <LineTotals>[];
    for (final line in lines) {
      final lineDiscount = Amount.of(line.discount, decimals: decimals);
      final lineNet =
          Amount.of(line.quantity * line.unitPrice, decimals: decimals) -
              lineDiscount;
      final lineVat = lineNet.percent(line.vatRate);
      perLine.add(LineTotals(line: line, net: lineNet, vat: lineVat));
      net += lineNet;
      vat += lineVat;
      discount += lineDiscount;
    }
    return InvoiceTotals(
      lines: List.unmodifiable(perLine),
      net: net,
      vat: vat,
      discount: discount,
    );
  }
}
