import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart' show GlobalKey;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../util/money.dart';
import 'accounting.dart';
import 'statement.dart';

/// The statement as a thing you can hand somebody.
///
/// A customer asking what he owes does not want to be shown a phone. He wants
/// a page with the farm's name on it, the days laid out, and a figure at the
/// bottom — the same thing his bank sends him, which is why it is built to
/// look like that and not like the app.
///
/// Two ways out. The PDF is real text, so it can be read on anything and
/// printed without going soft; the picture is for WhatsApp, where a PDF is
/// one tap further away than most people will go.
class StatementPaper {
  StatementPaper._();

  /// The farm's lockup, as it is in the app. Loaded from the same asset the
  /// app draws, so changing the logo changes every statement printed after.
  static Future<Uint8List> _logo() async =>
      (await rootBundle.load('assets/logo.png')).buffer.asUint8List();

  /// The fonts the paper is set in: the app's own Latin face, and Urdu
  /// behind it.
  ///
  /// A PDF carries no fonts of its own — whatever it is to draw, it has to
  /// embed. Barlow was embedded and nothing else, so a statement sent by a
  /// farm reading the app in Urdu came out with a row of empty boxes where
  /// the words should have been, the customer's own name included.
  ///
  /// The picture never had this fault: that is the app's own screen
  /// photographed and the app has the font. It was only ever the PDF, and
  /// only ever in Urdu — which is how it went unnoticed, because the
  /// picture is what gets sent on WhatsApp and the PDF is what gets sent
  /// when somebody wants it properly.
  ///
  /// Barlow stays the base, so figures and English set as they always have.
  /// Noto Naskh goes in the fallback, which the PDF reaches for a letter at
  /// a time — so one line carrying an Urdu name under an English heading
  /// sets both correctly.
  static Future<pw.ThemeData> _paperFonts() async {
    Future<pw.Font> face(String file) async =>
        pw.Font.ttf(await rootBundle.load('assets/fonts/$file'));

    return pw.ThemeData.withFont(
      base: await face('Barlow-Regular.ttf'),
      bold: await face('Barlow-SemiBold.ttf'),
      fontFallback: [
        await face('NotoNaskhArabic-Regular.ttf'),
        await face('NotoNaskhArabic-SemiBold.ttf'),
      ],
    );
  }

  static String _fileStamp(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Builds the PDF and hands it to whatever the phone shares with.
  static Future<void> sharePdf({
    required Statement statement,
    required String farmName,
    required String forWhom,
    required String period,
    num securityHeld = 0,
    num securityOut = 0,

    /// The farm's own figures, for the cash book's foot. The paper has to
    /// say what the screen says or the farm has two answers to one question
    /// and one of them is in somebody else's hands.
    Books? books,
  }) async {
    final doc = pw.Document(theme: await _paperFonts());
    final logo = pw.MemoryImage(await _logo());
    final now = DateTime.now();

    // Two colours, because a statement is not a poster: the farm's blue for
    // the head and the line under the totals, and black for everything else.
    const ink = PdfColor.fromInt(0xFF16202B);
    const blue = PdfColor.fromInt(0xFF175C8C);
    const faint = PdfColor.fromInt(0xFF8B96A2);
    const rule = PdfColor.fromInt(0xFFE6EAEE);

    // Ten days at a time, the way milk is settled — the same stretches the
    // app shows, so the paper and the phone read alike. Only once the page
    // holds more than one of them.
    final runs = tenDayRuns(statement.lines);
    final cut = runs.length > 1;

    pw.Widget cell(String text, {bool head = false, bool right = false}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 4.5),
          child: pw.Text(
            text,
            textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
            style: pw.TextStyle(
              fontSize: head ? 7.5 : 8.5,
              color: head ? faint : ink,
              fontWeight: head ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        );

    pw.Widget facts(String label, String value) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label.toUpperCase(),
          style: pw.TextStyle(
            fontSize: 6.5,
            color: faint,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(28, 30, 28, 34),
        header: (context) => context.pageNumber == 1
            ? pw.SizedBox()
            : pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 10),
                child: pw.Text(
                  '$farmName · $forWhom · $period',
                  style: const pw.TextStyle(fontSize: 7.5, color: faint),
                ),
              ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 7.5, color: faint),
          ),
        ),
        build: (context) => [
          // The crest on the paper, the way a letterhead carries one.
          //
          // It sat on a band of the farm's navy for a day, which was
          // right for the silver lockup it was drawn for — that one
          // washed out on white. This crest is near-black and gold and
          // reads best on the page it is printed on, which also means a
          // printed statement no longer starts with a block of ink.
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(width: 56, child: pw.Image(logo)),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      farmName,
                      style: pw.TextStyle(
                        fontSize: 15,
                        fontWeight: pw.FontWeight.bold,
                        color: blue,
                      ),
                    ),
                    pw.Text(
                      statement.kind.title,
                      style: const pw.TextStyle(fontSize: 9, color: faint),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 10),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'ISSUED',
                    style: pw.TextStyle(
                      fontSize: 6.5,
                      color: faint,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    fmtDateFull(now),
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          pw.Container(height: 1.5, color: blue),
          pw.SizedBox(height: 12),

          pw.Row(
            children: [
              pw.Expanded(child: facts('Account', forWhom)),
              pw.Expanded(child: facts('Period', period)),
              pw.Expanded(
                child: statement.showing.isEmpty
                    ? facts('Opening balance', rs(statement.opening))
                    // Narrowed, so there is no balance brought forward —
                    // what there is instead is what was left out.
                    : facts('Showing', statement.showing),
              ),
            ],
          ),
          pw.SizedBox(height: 14),

          pw.Table(
            border: const pw.TableBorder(
              horizontalInside: pw.BorderSide(color: rule, width: .6),
              bottom: pw.BorderSide(color: rule, width: .6),
            ),
            columnWidths: const {
              0: pw.FixedColumnWidth(48),
              1: pw.FlexColumnWidth(1.6),
              2: pw.FlexColumnWidth(2.6),
              3: pw.FlexColumnWidth(1.3),
              4: pw.FixedColumnWidth(62),
              5: pw.FixedColumnWidth(62),
              6: pw.FixedColumnWidth(70),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFFF5F7F9),
                ),
                children: [
                  cell('DATE', head: true),
                  cell('NAME', head: true),
                  cell('DETAIL', head: true),
                  cell('ENTERED BY', head: true),
                  cell('DEBIT', head: true, right: true),
                  cell('CREDIT', head: true, right: true),
                  cell('BALANCE', head: true, right: true),
                ],
              ),
              // Where the balance stood before any of this. The first line
              // of every bank statement there has ever been, and the one
              // thing this page used to keep in a box underneath instead.
              if (statement.opening != 0)
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFFEDF4FA),
                  ),
                  children: [
                    cell(''),
                    cell(
                      statement.kind == StatementKind.cashBook
                          ? 'Put in by the co-founders'
                          : 'Brought forward',
                    ),
                    cell(''),
                    cell(''),
                    cell(''),
                    cell(''),
                    cell(groupPk(statement.opening), right: true),
                  ],
                ),

              for (final run in runs) ...[
                for (final line in run.lines)
                  pw.TableRow(
                    children: [
                      cell(fmtDate(line.date)),
                      cell(line.party),
                      cell(line.detail),
                      cell(line.enteredBy),
                      cell(
                        line.debit > 0 ? groupPk(line.debit) : '',
                        right: true,
                      ),
                      cell(
                        line.credit > 0 ? groupPk(line.credit) : '',
                        right: true,
                      ),
                      cell(groupPk(line.balance), right: true),
                    ],
                  ),
                // What the ten days came to, and the balance the two sides
                // settle on before the next ten begin.
                if (cut)
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFEDF4FA),
                    ),
                    children: [
                      cell(''),
                      cell('${daySpan(run.from, run.to)} total'),
                      cell(''),
                      cell(''),
                      cell(
                        run.debits > 0 ? groupPk(run.debits) : '',
                        right: true,
                      ),
                      cell(
                        run.credits > 0 ? groupPk(run.credits) : '',
                        right: true,
                      ),
                      cell(groupPk(run.closing), right: true),
                    ],
                  ),
              ],

              // And where it stands now, closing the table the way a bank
              // closes a page — both totals beside the balance.
              if (statement.lines.isNotEmpty)
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFFE3EEF8),
                  ),
                  children: [
                    cell(''),
                    cell(statement.kind.footLabel.toUpperCase(), head: true),
                    cell(''),
                    cell(''),
                    cell(groupPk(statement.debits), right: true),
                    cell(groupPk(statement.credits), right: true),
                    cell(groupPk(statement.closing), right: true),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 12),

          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.end,
            children: [
              pw.Container(
                width: 250,
                padding: const pw.EdgeInsets.all(11),
                decoration: const pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFFE9F3FA),
                ),
                child: pw.Column(
                  children: [
                    if (statement.opening != 0)
                      _sum(
                        statement.kind == StatementKind.cashBook
                            ? 'Put in by the co-founders'
                            : 'Brought forward',
                        rs(statement.opening),
                      ),
                    _sum('Total credit', rs(statement.credits)),
                    _sum('Total debit', rs(statement.debits)),
                    pw.SizedBox(height: 4),
                    pw.Container(height: 1, color: blue),
                    pw.SizedBox(height: 6),
                    // Which way round the debt runs, said in words rather
                    // than with a minus sign. A sheet handed to a supplier
                    // reading "Balance owed: Rs -3,600" is a bill pointing
                    // the wrong way.
                    if (statement.forOneParty && statement.closing < 0)
                      _sum(
                        'The farm owes',
                        rs(statement.closing.abs()),
                        big: true,
                      )
                    else
                      _sum(
                        statement.kind.footLabel,
                        rs(statement.closing),
                        big: true,
                      ),
                    // What the cash figure above cannot say: most of what
                    // left this farm's box was buffaloes, which it still
                    // has. Cost is what running the place eats, and the
                    // profit follows from that alone.
                    if (statement.kind == StatementKind.cashBook &&
                        books != null) ...[
                      pw.SizedBox(height: 6),
                      pw.Container(height: 1, color: blue),
                      pw.SizedBox(height: 6),
                      _sum('Running cost', rs(books.costs)),
                      if (books.assetsBought > 0)
                        _sum(
                          'Spent on what the farm keeps',
                          rs(books.assetsBought),
                        ),
                      _sum('Sold', rs(books.sales + books.otherIncome)),
                      if (books.payable > 0)
                        _sum('Still to go out', rs(books.payable)),
                      if (books.receivable > 0)
                        _sum('Still to come in', rs(books.receivable)),
                      pw.SizedBox(height: 4),
                      _sum(
                        books.profit < 0 ? 'Loss this period' : 'Profit',
                        rs(books.profit.abs()),
                        big: true,
                      ),
                    ],
                    // The securities, each on its own line and neither
                    // part of what is owed for goods.
                    if (securityHeld > 0) ...[
                      pw.SizedBox(height: 6),
                      _sum('Security we are holding', rs(securityHeld)),
                    ],
                    if (securityOut > 0) ...[
                      pw.SizedBox(height: 6),
                      _sum('Security we have with them', rs(securityOut)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final safe = forWhom.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-');
    final file = File('${dir.path}/$safe-${_fileStamp(now)}.pdf');
    await file.writeAsBytes(await doc.save());
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: '$farmName — $forWhom · $period',
      ),
    );
  }

  static pw.Widget _sum(String label, String value, {bool big = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
        child: pw.Row(
          children: [
            pw.Expanded(
              child: pw.Text(
                label,
                style: pw.TextStyle(
                  fontSize: big ? 10 : 8.5,
                  fontWeight: big ? pw.FontWeight.bold : pw.FontWeight.normal,
                ),
              ),
            ),
            pw.Text(
              value,
              style: pw.TextStyle(
                fontSize: big ? 13 : 9,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      );

  /// The same page as a picture, for sending on WhatsApp.
  ///
  /// Painted from whatever the key is attached to, so what is sent is exactly
  /// what was on the screen — no second version of the layout to drift apart
  /// from the first.
  static Future<void> shareImage({
    required GlobalKey boundary,
    required String farmName,
    required String forWhom,
    required String period,
  }) async {
    final render =
        boundary.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (render == null) return;

    final image = await render.toImage(pixelRatio: 3);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) return;

    final dir = await getTemporaryDirectory();
    final safe = forWhom.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-');
    final file = File('${dir.path}/$safe-${_fileStamp(DateTime.now())}.png');
    await file.writeAsBytes(bytes.buffer.asUint8List());
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: '$farmName — $forWhom · $period',
      ),
    );
  }
}
