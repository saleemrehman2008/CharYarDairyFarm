// The import, and the buyer names it has to put right.
//
// The first run carried the spreadsheet's names for the buyers — AMIR
// DAIRY, BABAR DERO — and the farm's own ledger says Aamir Dairy and Babar
// Dairy. One buyer under two names is two buyers to anything that groups by
// name, and what groups by name here is whether a run has been paid for. So
// every rupee of his milk read as still sitting with a buyer.

import 'package:char_yar_dairy_farm/models/models.dart';
import 'package:char_yar_dairy_farm/services/partner_farm_backfill.dart';
import 'package:flutter_test/flutter_test.dart';

FarmEntry on(
  int m,
  int d,
  num amount, {
  String buyer = '',
  FarmSide side = FarmSide.weOweHim,
  String id = 'e',
}) => FarmEntry(
  id: '$id$m$d$amount',
  date: DateTime(2026, m, d),
  side: side,
  reason: FarmReason.milkMoney,
  amount: amount,
  note: '',
  buyerName: buyer,
  byName: 'Saleem',
  createdAt: DateTime(2026, 12, 11),
);

BackfillLine line(
  int m,
  int d,
  num amount, {
  String buyer = '',
  FarmSide side = FarmSide.weOweHim,
}) => BackfillLine(
  date: DateTime(2026, m, d),
  side: side,
  reason: FarmReason.milkMoney,
  amount: amount,
  note: '',
  buyerName: buyer,
);

void main() {
  group('what the import leaves alone', () {
    test('a line already there under the right name is not written again', () {
      final p = planBackfill(
        [line(11, 5, 7000, buyer: 'Babar Dairy')],
        [on(11, 5, 7000, buyer: 'Babar Dairy')],
      );
      expect(p.toWrite, isEmpty);
      expect(p.alreadyThere.length, 1);
      expect(p.toRename, isEmpty);
      expect(p.nothingToDo, isTrue);
    });

    test('a line not there at all is written', () {
      final p = planBackfill([line(12, 9, 10000, buyer: 'Aamir Dairy')], []);
      expect(p.toWrite.length, 1);
      expect(p.toRename, isEmpty);
      expect(p.nothingToDo, isFalse);
    });

    test('two identical days both match their own entry', () {
      final p = planBackfill(
        [line(12, 9, 10000), line(12, 9, 10000)],
        [on(12, 9, 10000, id: 'a'), on(12, 9, 10000, id: 'b')],
      );
      expect(p.toWrite, isEmpty);
      expect(p.alreadyThere.length, 2);
    });

    test('two identical days against one entry writes the second', () {
      final p = planBackfill(
        [line(12, 9, 10000), line(12, 9, 10000)],
        [on(12, 9, 10000)],
      );
      expect(p.toWrite.length, 1);
      expect(p.alreadyThere.length, 1);
    });
  });

  group('the names it puts right', () {
    test('the Sheet\'s name for a buyer is corrected, not written again', () {
      final p = planBackfill(
        [line(11, 5, 7000, buyer: 'Babar Dairy')],
        [on(11, 5, 7000, buyer: 'BABAR DERO')],
      );
      expect(p.toWrite, isEmpty, reason: 'the line is already there');
      expect(p.toRename.length, 1);
      expect(p.toRename.first.name, 'Babar Dairy');
      expect(p.toRename.first.was.buyerName, 'BABAR DERO');
      expect(p.nothingToDo, isFalse, reason: 'there is work to do');
    });

    test('a name that only differs in case or spacing is left alone', () {
      final p = planBackfill(
        [line(11, 5, 7000, buyer: 'Babar Dairy')],
        [on(11, 5, 7000, buyer: '  babar   dairy ')],
      );
      expect(p.toRename, isEmpty);
    });

    test('a line with no buyer gets the one the sheet names', () {
      final p = planBackfill(
        [line(11, 5, 7000, buyer: 'Aamir Dairy')],
        [on(11, 5, 7000)],
      );
      expect(p.toRename.length, 1);
      expect(p.toRename.first.name, 'Aamir Dairy');
    });

    test('a cost line, which has no buyer either side, is left alone', () {
      final p = planBackfill(
        [line(11, 30, 29700, side: FarmSide.heOwesUs)],
        [on(11, 30, 29700, side: FarmSide.heOwesUs)],
      );
      expect(p.toRename, isEmpty);
      expect(p.nothingToDo, isTrue);
    });

    test('both buyers are named once each, not once per line', () {
      final p = planBackfill(
        [
          for (var d = 1; d <= 5; d++) line(11, d, 7000, buyer: 'Babar Dairy'),
          for (var d = 11; d <= 15; d++)
            line(11, d, 9000, buyer: 'Aamir Dairy'),
        ],
        [
          for (var d = 1; d <= 5; d++) on(11, d, 7000, buyer: 'BABAR DERO'),
          for (var d = 11; d <= 15; d++) on(11, d, 9000, buyer: 'AMIR DAIRY'),
        ],
      );
      expect(p.toRename.length, 10);
      expect(p.toWrite, isEmpty);
      final pairs = {
        for (final r in p.toRename) '${r.was.buyerName}>${r.name}',
      };
      expect(pairs, {'BABAR DERO>Babar Dairy', 'AMIR DAIRY>Aamir Dairy'});
    });

    test('no figure moves when a name is put right', () {
      final have = [on(11, 5, 7000, buyer: 'BABAR DERO')];
      final p = planBackfill([line(11, 5, 7000, buyer: 'Babar Dairy')], have);
      expect(p.owedHim, 0, reason: 'nothing new is owed');
      expect(p.owedUs, 0);
      expect(p.toRename.first.was.amount, 7000);
    });
  });

  group('the sheet the farm actually keeps', () {
    test('every buyer in it is one the farm\'s own ledger would know', () {
      // The Sheet says AMIR DAIRY and BABAR DERO; the ledger says Aamir
      // Dairy and Babar Dairy. The table is written in the ledger's names,
      // so the two books group together.
      final buyers = {
        for (final l in sheetLines)
          if (l.buyerName.isNotEmpty) l.buyerName,
      };
      expect(buyers, {'Babar Dairy', 'Aamir Dairy'});
    });

    test('his milk comes to what the Sheet says it does', () {
      final milk = sheetLines.where((l) => l.reason == FarmReason.milkMoney);
      expect(milk.fold<num>(0, (a, l) => a + l.amount), 993200);
      expect(milk.length, 128);
    });

    test('and his costs come to what the farm has laid out for him', () {
      // 25,000 advance, two halves of rent at 17,500, the 29,700 of booh,
      // and his half of the 2,700 water tanker.
      final costs = sheetLines.where((l) => l.side == FarmSide.heOwesUs);
      expect(costs.fold<num>(0, (a, l) => a + l.amount), 91050);
    });

    test('run twice over its own output, it would write nothing', () {
      final have = [
        for (final l in sheetLines)
          FarmEntry(
            id: 'x${l.date}${l.amount}${l.side}',
            date: l.date,
            side: l.side,
            reason: l.reason,
            amount: l.amount,
            note: l.note,
            buyerName: l.buyerName,
            byName: 'Saleem',
            createdAt: DateTime(2026, 12, 12),
          ),
      ];
      final p = planBackfill(sheetLines, have);
      expect(p.toWrite, isEmpty);
      expect(p.toRename, isEmpty);
      expect(p.nothingToDo, isTrue);
    });
  });
}
