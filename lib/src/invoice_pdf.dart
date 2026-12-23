import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'amount.dart';
import 'invoice.dart';
import 'labels.dart';
import 'zatca_qr.dart';

/// Renders [invoice] to PDF bytes. See [buildInvoiceDocument] for the
/// parameters.
Future<Uint8List> buildInvoicePdf(
  Invoice invoice, {
  required pw.Font arabicFont,
  pw.Font? arabicBoldFont,
  List<pw.Font>? fallbackFonts,
  InvoiceLabels labels = const InvoiceLabels(),
  String? qrData,
  bool showQr = true,
  Uint8List? logo,
  PdfPageFormat pageFormat = PdfPageFormat.a4,
  PdfColor accent = const PdfColor.fromInt(0xFF0F766E),
  String Function(DateTime date)? formatDate,
}) => buildInvoiceDocument(
  invoice,
  arabicFont: arabicFont,
  arabicBoldFont: arabicBoldFont,
  fallbackFonts: fallbackFonts,
  labels: labels,
  qrData: qrData,
  showQr: showQr,
  logo: logo,
  pageFormat: pageFormat,
  accent: accent,
  formatDate: formatDate,
).save();

/// Builds the invoice as a `pw.Document`, so you can add pages or metadata
/// before saving.
///
/// * [arabicFont] must contain Arabic glyphs, for example Noto Naskh Arabic
///   or Cairo loaded with `pw.Font.ttf`. Built-in PDF fonts can't draw
///   Arabic. [arabicBoldFont] is used for headings when given.
/// * [fallbackFonts] draw characters missing from the Arabic font. Defaults
///   to Helvetica for Latin text.
/// * [qrData] is the QR content. When `null` and the seller has a VAT
///   number, the ZATCA Phase 1 QR is generated from the invoice. Pass the
///   signed string from your e-invoicing backend for Phase 2. Set [showQr]
///   to false to leave the QR out.
/// * [pageFormat] can be `PdfPageFormat.roll80` for receipt printers.
pw.Document buildInvoiceDocument(
  Invoice invoice, {
  required pw.Font arabicFont,
  pw.Font? arabicBoldFont,
  List<pw.Font>? fallbackFonts,
  InvoiceLabels labels = const InvoiceLabels(),
  String? qrData,
  bool showQr = true,
  Uint8List? logo,
  PdfPageFormat pageFormat = PdfPageFormat.a4,
  PdfColor accent = const PdfColor.fromInt(0xFF0F766E),
  String Function(DateTime date)? formatDate,
}) {
  final totals = invoice.totals();
  final seller = invoice.seller;
  final qr = !showQr
      ? null
      : qrData ??
            (seller.vatNumber == null
                ? null
                : ZatcaQr.encode(
                    sellerName: seller.nameAr ?? seller.name,
                    vatNumber: seller.vatNumber!,
                    timestamp: invoice.issuedAt,
                    total: totals.gross,
                    vat: totals.vat,
                  ));

  final narrow = pageFormat.width < 300;
  final r = _Renderer(
    labels: labels,
    accent: accent,
    narrow: narrow,
    currency: invoice.currency,
    formatDate: formatDate ?? _defaultDate,
  );

  final doc = pw.Document(
    title:
        '${invoice.type == InvoiceType.simplified ? labels.simplifiedTitle.en ?? '' : labels.standardTitle.en ?? ''} ${invoice.number}'
            .trim(),
    author: seller.name,
    theme: pw.ThemeData.withFont(
      base: arabicFont,
      bold: arabicBoldFont ?? arabicFont,
      fontFallback: fallbackFonts ?? [pw.Font.helvetica()],
    ),
  );

  final content = <pw.Widget>[
    r.header(invoice, logo),
    pw.SizedBox(height: narrow ? 6 : 14),
    r.parties(invoice),
    pw.SizedBox(height: narrow ? 6 : 14),
    r.items(totals, invoice.decimals),
    pw.SizedBox(height: narrow ? 6 : 10),
    r.totalsWithQr(totals, invoice, qr),
    if (invoice.notes != null) ...[
      pw.SizedBox(height: 12),
      r.notes(invoice.notes!),
    ],
  ];

  final margin = pw.EdgeInsets.all(narrow ? 8 : 32);
  if (pageFormat.height == double.infinity) {
    // Receipt rolls have no fixed height: one page that grows with content.
    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        textDirection: pw.TextDirection.rtl,
        margin: margin,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: content,
        ),
      ),
    );
  } else {
    doc.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        textDirection: pw.TextDirection.rtl,
        margin: margin,
        build: (context) => content,
      ),
    );
  }
  return doc;
}

String _defaultDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
}

class _Renderer {
  _Renderer({
    required this.labels,
    required this.accent,
    required this.narrow,
    required this.currency,
    required this.formatDate,
  });

  final InvoiceLabels labels;
  final PdfColor accent;
  final bool narrow;
  final String currency;
  final String Function(DateTime) formatDate;

  double get _base => narrow ? 7 : 9.5;
  static const _grey = PdfColor.fromInt(0xFF6B7280);
  static const _line = PdfColor.fromInt(0xFFE5E7EB);

  pw.Widget bi(
    BiText t, {
    double? size,
    bool bold = false,
    pw.CrossAxisAlignment? align,
  }) {
    final s = size ?? _base;
    return pw.Column(
      crossAxisAlignment: align ?? pw.CrossAxisAlignment.start,
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        pw.Text(
          t.ar,
          style: pw.TextStyle(
            fontSize: s,
            fontWeight: bold ? pw.FontWeight.bold : null,
          ),
        ),
        if (t.en != null && t.en!.isNotEmpty)
          pw.Text(
            t.en!,
            textDirection: pw.TextDirection.ltr,
            style: pw.TextStyle(fontSize: s * 0.8, color: _grey),
          ),
      ],
    );
  }

  pw.Widget ltr(
    String text, {
    double? size,
    bool bold = false,
    PdfColor? color,
  }) => pw.Text(
    text,
    textDirection: pw.TextDirection.ltr,
    style: pw.TextStyle(
      fontSize: size ?? _base,
      color: color,
      fontWeight: bold ? pw.FontWeight.bold : null,
    ),
  );

  pw.Widget field(BiText label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 3),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(width: narrow ? 55 : 85, child: bi(label)),
        pw.Expanded(child: ltrOrRtl(value)),
      ],
    ),
  );

  /// Shows Latin-only values left-to-right, anything with Arabic right-to-left.
  pw.Widget ltrOrRtl(String value, {double? size, bool bold = false}) =>
      _hasArabic.hasMatch(value)
      ? pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: size ?? _base,
            fontWeight: bold ? pw.FontWeight.bold : null,
          ),
        )
      : pw.Align(
          alignment: pw.Alignment.centerRight,
          child: ltr(value, size: size, bold: bold),
        );

  static final _hasArabic = RegExp('[؀-ۿݐ-ݿﭐ-﷿ﹰ-﻿]');

  pw.Widget header(Invoice invoice, Uint8List? logo) {
    final title = invoice.type == InvoiceType.simplified
        ? labels.simplifiedTitle
        : labels.standardTitle;
    final titleBlock = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        bi(title, size: narrow ? 11 : 18, bold: true),
        pw.SizedBox(height: 6),
        field(labels.invoiceNumber, invoice.number),
        field(labels.issueDate, formatDate(invoice.issuedAt)),
      ],
    );
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: accent, width: 2)),
      ),
      child: logo == null
          ? titleBlock
          : pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(child: titleBlock),
                pw.SizedBox(
                  width: narrow ? 40 : 70,
                  height: narrow ? 40 : 70,
                  child: pw.Image(pw.MemoryImage(logo)),
                ),
              ],
            ),
    );
  }

  pw.Widget party(BiText heading, Party p) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 3),
        child: bi(heading, bold: true, size: _base * 1.1),
      ),
      if (p.nameAr != null) ltrOrRtl(p.nameAr!, bold: true),
      ltrOrRtl(p.name, bold: p.nameAr == null),
      if (p.addressAr != null) ltrOrRtl(p.addressAr!),
      if (p.address != null) ltrOrRtl(p.address!),
      if (p.phone != null) ltrOrRtl(p.phone!),
      pw.SizedBox(height: 3),
      if (p.vatNumber != null) field(labels.vatNumber, p.vatNumber!),
      if (p.crNumber != null) field(labels.crNumber, p.crNumber!),
    ],
  );

  pw.Widget parties(Invoice invoice) {
    final seller = party(labels.seller, invoice.seller);
    final buyer = invoice.buyer;
    if (buyer == null) return seller;
    if (narrow) {
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [seller, pw.SizedBox(height: 6), party(labels.buyer, buyer)],
      );
    }
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(child: seller),
        pw.SizedBox(width: 20),
        pw.Expanded(child: party(labels.buyer, buyer)),
      ],
    );
  }

  String qty(num q) =>
      q == q.roundToDouble() ? q.toInt().toString() : q.toString();

  pw.Widget items(InvoiceTotals totals, int decimals) {
    // pw.Table lays columns out left to right, so they are listed in reverse
    // to read right to left.
    final headers = <BiText>[
      labels.description,
      labels.quantity,
      labels.unitPrice,
      labels.vat,
      labels.lineTotal,
    ].reversed.toList();

    pw.Widget cell(pw.Widget child, {bool right = false}) => pw.Container(
      padding: pw.EdgeInsets.symmetric(
        vertical: narrow ? 2 : 5,
        horizontal: narrow ? 2 : 4,
      ),
      alignment: right ? pw.Alignment.centerRight : pw.Alignment.center,
      child: child,
    );

    final rows = <pw.TableRow>[
      pw.TableRow(
        decoration: pw.BoxDecoration(color: accent),
        children: [
          for (final h in headers)
            cell(
              pw.DefaultTextStyle(
                style: const pw.TextStyle(color: PdfColors.white),
                child: bi(
                  BiText(h.ar, narrow ? null : h.en),
                  bold: true,
                  align: pw.CrossAxisAlignment.center,
                ),
              ),
              right: identical(h, labels.description),
            ),
        ],
      ),
    ];
    for (final t in totals.lines) {
      final line = t.line;
      final unit = Amount.of(line.unitPrice, decimals: decimals);
      final description = pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          if (line.descriptionAr != null) ltrOrRtl(line.descriptionAr!),
          ltrOrRtl(
            line.description,
            size: line.descriptionAr != null ? _base * 0.85 : null,
          ),
        ],
      );
      final vatPct = '${_pct(line.vatRate)}%';
      rows.add(
        pw.TableRow(
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.5)),
          ),
          children: [
            cell(ltr(t.gross.format())),
            cell(
              pw.Column(
                children: [
                  ltr(t.vat.format()),
                  ltr(vatPct, size: _base * 0.8, color: _grey),
                ],
              ),
            ),
            cell(ltr(unit.format())),
            cell(ltr(qty(line.quantity))),
            cell(description, right: true),
          ],
        ),
      );
    }
    return pw.Table(
      columnWidths: {
        0: const pw.FlexColumnWidth(1.3),
        1: const pw.FlexColumnWidth(1.1),
        2: const pw.FlexColumnWidth(1.2),
        3: const pw.FlexColumnWidth(0.7),
        4: pw.FlexColumnWidth(narrow ? 2 : 3),
      },
      children: rows,
    );
  }

  static String _pct(double rate) {
    final p = rate * 100;
    return p == p.roundToDouble()
        ? p.round().toString()
        : p.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
  }

  pw.Widget totalsBlock(InvoiceTotals totals, Invoice invoice) {
    pw.Widget row(BiText label, Amount value, {bool strong = false}) =>
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 6),
          color: strong ? const PdfColor.fromInt(0xFFF0FDFA) : null,
          child: pw.Row(
            children: [
              pw.Expanded(child: bi(label, bold: strong)),
              ltr(
                '${value.format()} ${invoice.currency}',
                bold: strong,
                size: strong ? _base * 1.15 : null,
              ),
            ],
          ),
        );

    final block = pw.Column(
      children: [
        if (totals.discount.minor > 0) row(labels.discount, totals.discount),
        row(labels.totalExclVat, totals.net),
        row(labels.totalVat, totals.vat),
        row(labels.totalInclVat, totals.gross, strong: true),
      ],
    );
    return block;
  }

  pw.Widget qrCode(String data) => pw.BarcodeWidget(
    barcode: pw.Barcode.qrCode(),
    data: data,
    width: narrow ? 110 : 115,
    height: narrow ? 110 : 115,
    drawText: false,
  );

  /// Totals on the right; on wide pages the QR code sits in the free space
  /// to their left, on receipts it goes underneath.
  pw.Widget totalsWithQr(InvoiceTotals totals, Invoice invoice, String? qr) {
    final block = totalsBlock(totals, invoice);
    if (narrow) {
      return pw.Column(
        children: [
          block,
          if (qr != null) ...[
            pw.SizedBox(height: 8),
            pw.Center(child: qrCode(qr)),
          ],
        ],
      );
    }
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(flex: 3, child: block),
        pw.Expanded(
          flex: 2,
          child: qr == null
              ? pw.SizedBox()
              : pw.Align(alignment: pw.Alignment.centerLeft, child: qrCode(qr)),
        ),
      ],
    );
  }

  pw.Widget notes(String text) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      bi(labels.notes, bold: true),
      pw.SizedBox(height: 2),
      ltrOrRtl(text),
    ],
  );
}
