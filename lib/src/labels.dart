/// Every fixed text on the invoice, in Arabic and English.
///
/// Pass your own values to rename anything, and leave the English side of a
/// [BiText] empty for an Arabic-only invoice.
class InvoiceLabels {
  /// Creates labels. The defaults follow common Saudi invoice wording.
  const InvoiceLabels({
    this.simplifiedTitle = const BiText(
      'فاتورة ضريبية مبسطة',
      'Simplified Tax Invoice',
    ),
    this.standardTitle = const BiText('فاتورة ضريبية', 'Tax Invoice'),
    this.invoiceNumber = const BiText('رقم الفاتورة', 'Invoice No.'),
    this.issueDate = const BiText('تاريخ الإصدار', 'Issue date'),
    this.seller = const BiText('البائع', 'Seller'),
    this.buyer = const BiText('المشتري', 'Buyer'),
    this.vatNumber = const BiText('الرقم الضريبي', 'VAT No.'),
    this.crNumber = const BiText('السجل التجاري', 'CR No.'),
    this.description = const BiText('الوصف', 'Description'),
    this.quantity = const BiText('الكمية', 'Qty'),
    this.unitPrice = const BiText('سعر الوحدة', 'Unit price'),
    this.discount = const BiText('الخصم', 'Discount'),
    this.vat = const BiText('الضريبة', 'VAT'),
    this.lineTotal = const BiText('المجموع', 'Total'),
    this.totalExclVat = const BiText(
      'الإجمالي غير شامل الضريبة',
      'Total excluding VAT',
    ),
    this.totalVat = const BiText('ضريبة القيمة المضافة', 'VAT total'),
    this.totalInclVat = const BiText(
      'الإجمالي شامل الضريبة',
      'Total including VAT',
    ),
    this.notes = const BiText('ملاحظات', 'Notes'),
  });

  /// Title for simplified invoices.
  final BiText simplifiedTitle;

  /// Title for standard invoices.
  final BiText standardTitle;

  /// "Invoice No."
  final BiText invoiceNumber;

  /// "Issue date"
  final BiText issueDate;

  /// "Seller"
  final BiText seller;

  /// "Buyer"
  final BiText buyer;

  /// "VAT No."
  final BiText vatNumber;

  /// "CR No."
  final BiText crNumber;

  /// Column: description.
  final BiText description;

  /// Column: quantity.
  final BiText quantity;

  /// Column: unit price.
  final BiText unitPrice;

  /// Total row: discount.
  final BiText discount;

  /// Column: VAT.
  final BiText vat;

  /// Column: line total.
  final BiText lineTotal;

  /// Total row: before VAT.
  final BiText totalExclVat;

  /// Total row: VAT.
  final BiText totalVat;

  /// Total row: grand total.
  final BiText totalInclVat;

  /// Heading of the notes.
  final BiText notes;
}

/// A label in Arabic and, optionally, English.
class BiText {
  /// Creates a label. Leave [en] null for Arabic only.
  const BiText(this.ar, [this.en]);

  /// Arabic text.
  final String ar;

  /// English text.
  final String? en;
}
