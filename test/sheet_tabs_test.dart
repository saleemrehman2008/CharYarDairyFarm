import 'package:flutter_test/flutter_test.dart';

import 'package:char_yar_dairy_farm/services/sheet_sync.dart';

/// What the Sheet writes, and what it leaves alone.
///
/// The Sheet used to be rewritten whole every time anything changed. One
/// khaata receipt sent the wages, the animals and two months of deliveries
/// back to Google along with it, and on an evening of settling twenty bills
/// the Sheet ran a minute behind the app with the farm watching it.
///
/// Now each tab carries a fingerprint of what was last written, so a write
/// takes only the tabs that moved. Everything below is the arithmetic that
/// has to hold for that to be safe, because the failure it risks is the
/// quiet kind: a tab whose fingerprint matches by accident is a tab that
/// never gets written again, and nobody would know until the figures were
/// used for something.
void main() {
  group('a tab is written when it changed, and not otherwise', () {
    test('the same rows fingerprint the same, every time', () {
      final rows = [
        ['Date', 'Party', 'Amount'],
        ['2026-12-01', 'Riaz Memon', '35750'],
      ];

      final once = SheetBooks.fingerprintsOf({'Entries': rows});
      final again = SheetBooks.fingerprintsOf({'Entries': rows});

      expect(once['Entries'], again['Entries']);
    });

    test('a figure that changed changes the fingerprint', () {
      final before = SheetBooks.fingerprintsOf({
        'Entries': [
          ['2026-12-01', 'Riaz Memon', '35750'],
        ],
      });
      final after = SheetBooks.fingerprintsOf({
        'Entries': [
          ['2026-12-01', 'Riaz Memon', '35751'],
        ],
      });

      expect(before['Entries'], isNot(after['Entries']));
    });

    test('a row added changes it', () {
      final before = SheetBooks.fingerprintsOf({
        'Khaata': [
          ['Aamir Dairy', '8400'],
        ],
      });
      final after = SheetBooks.fingerprintsOf({
        'Khaata': [
          ['Aamir Dairy', '8400'],
          ['Hafiz Milk Centre', '3600'],
        ],
      });

      expect(before['Khaata'], isNot(after['Khaata']));
    });

    test('a row taken away changes it', () {
      // The reason the tab is emptied before it is written: a deleted entry
      // has to actually leave the Sheet rather than sit under the new rows.
      final before = SheetBooks.fingerprintsOf({
        'Entries': [
          ['a', '1'],
          ['b', '2'],
        ],
      });
      final after = SheetBooks.fingerprintsOf({
        'Entries': [
          ['a', '1'],
        ],
      });

      expect(before['Entries'], isNot(after['Entries']));
    });

    test('two rows swapped changes it', () {
      final before = SheetBooks.fingerprintsOf({
        'Entries': [
          ['a', '1'],
          ['b', '2'],
        ],
      });
      final after = SheetBooks.fingerprintsOf({
        'Entries': [
          ['b', '2'],
          ['a', '1'],
        ],
      });

      expect(before['Entries'], isNot(after['Entries']));
    });

    test('a figure that moved one column along changes it', () {
      // Without a separator between cells these two would join up into the
      // same run of characters and fingerprint alike — and a quantity read
      // as an amount is exactly the mistake that cost a day of this audit.
      final before = SheetBooks.fingerprintsOf({
        'Entries': [
          ['1', '13200'],
        ],
      });
      final after = SheetBooks.fingerprintsOf({
        'Entries': [
          ['113200', ''],
        ],
      });

      expect(before['Entries'], isNot(after['Entries']));
    });

    test('an empty tab and a tab holding a blank row are not the same', () {
      final empty = SheetBooks.fingerprintsOf({'Animals': <List<String>>[]});
      final blank = SheetBooks.fingerprintsOf({
        'Animals': [<String>[]],
      });

      expect(empty['Animals'], isNot(blank['Animals']));
    });

    test('one tab changing leaves the others'
        ' fingerprints alone', () {
      // The whole point. A khaata receipt moves Entries and Khaata; the
      // wages and the animals must come out identical or they are written
      // for nothing.
      Map<String, List<List<String>>> books(String receipt) => {
        'Entries': [
          ['2026-12-05', 'Aamir Dairy', receipt],
        ],
        'Khaata': [
          ['Aamir Dairy', receipt],
        ],
        'Wages': [
          ['Rafiq Jatt', '30000'],
        ],
        'Animals': [
          ['Buffalo 1', 'milking'],
        ],
      };

      final before = SheetBooks.fingerprintsOf(books('8400'));
      final after = SheetBooks.fingerprintsOf(books('9000'));

      expect(before['Entries'], isNot(after['Entries']));
      expect(before['Khaata'], isNot(after['Khaata']));
      expect(before['Wages'], after['Wages']);
      expect(before['Animals'], after['Animals']);
    });

    test('every tab gets its own fingerprint, even identical ones', () {
      final prints = SheetBooks.fingerprintsOf({
        'Entries': [
          ['same', 'rows'],
        ],
        'Khaata': [
          ['same', 'rows'],
        ],
      });

      expect(prints.keys, containsAll(['Entries', 'Khaata']));
      // Same rows, so the same fingerprint — which is correct. What matters
      // is that both tabs are present, so neither is silently skipped.
      expect(prints.length, 2);
    });

    test('a tab nobody has written yet has no fingerprint to match', () {
      // How the first write after an app update knows to write everything:
      // the settings hold nothing for the tab, so it cannot compare equal.
      final now = SheetBooks.fingerprintsOf({
        'Deliveries': [
          ['2026-12-08', 'Aamir Dairy', '50'],
        ],
      });
      const held = <String, String>{};

      final due = [
        for (final t in now.keys)
          if (now[t] != held[t]) t,
      ];

      expect(due, ['Deliveries']);
    });

    test('nothing is due when the books have not moved', () {
      final rows = {
        'Entries': [
          ['2026-12-05', 'Aamir Dairy', '8400'],
        ],
        'Wages': [
          ['Rafiq Jatt', '30000'],
        ],
      };

      final held = SheetBooks.fingerprintsOf(rows);
      final now = SheetBooks.fingerprintsOf(rows);
      final due = [
        for (final t in now.keys)
          if (now[t] != held[t]) t,
      ];

      expect(due, isEmpty);
    });

    test('a fingerprint is short enough to keep in the settings', () {
      // Fifty tabs of these live in one Firestore document alongside
      // everything else it holds.
      final prints = SheetBooks.fingerprintsOf({
        'Entries': [
          for (var i = 0; i < 2000; i++) ['2026-12-05', 'Aamir Dairy', '$i'],
        ],
      });

      expect(prints['Entries']!.length, lessThan(24));
    });
  });
}
