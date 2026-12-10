// The names under the entry box.
//
// The farm opened "Money in", tapped the name box, and nothing came up.
// Under Salaries the men appeared at once — that list comes off the wage
// register — so the same box behaved two different ways depending on the
// heading above it, and the farm read the quiet one as its names having
// been taken away. They had not: the ordinary list simply waited for a
// letter before it would say anything.
//
// It waits no longer. Nothing typed, and it offers the names being typed
// all day; a letter in, and it is a search again.

import 'package:char_yar_dairy_farm/state/farm_store.dart';
import 'package:char_yar_dairy_farm/widgets/party_field.dart';
import 'package:flutter_test/flutter_test.dart';

PartySummary p(String name, int entries) =>
    PartySummary(name: name, entries: entries, owed: 0);

/// Ordered the way [FarmStore.partyBook] hands them over: most used first.
final book = [
  p('Amir Dairy', 54),
  p('Babar Dero', 48),
  p('Riaz Memon', 31),
  p('Gawalo Rafiq Jatt', 22),
  p('Munawar Utero', 14),
  p('Hafiz Dairy', 11),
  p('Shah Jahan Tukra', 7),
  p('Khalid Kutar', 5),
  p('Urooj Dairies', 3),
  p('Gul Din', 2),
  p('Khameeso gawalo', 1),
];

List<String> names(List<PartySummary> v) => v.map((x) => x.name).toList();

void main() {
  group('nothing typed', () {
    test('the names the farm uses most come up at once', () {
      final out = namesUnderTheBox(book, '');
      expect(out, isNotEmpty);
      expect(names(out).first, 'Amir Dairy');
    });

    test('eight of them — enough to save typing, short enough to read', () {
      expect(namesUnderTheBox(book, '').length, 8);
    });

    test('the order is the farm\'s own: most used first', () {
      expect(names(namesUnderTheBox(book, '')), [
        'Amir Dairy',
        'Babar Dero',
        'Riaz Memon',
        'Gawalo Rafiq Jatt',
        'Munawar Utero',
        'Hafiz Dairy',
        'Shah Jahan Tukra',
        'Khalid Kutar',
      ]);
    });

    test('a farm with fewer names than that offers all of them', () {
      expect(namesUnderTheBox(book.take(3).toList(), '').length, 3);
    });

    test('a farm with no names at all offers none, and does not throw', () {
      expect(namesUnderTheBox(const [], ''), isEmpty);
    });

    test('spaces alone count as nothing typed', () {
      expect(namesUnderTheBox(book, '   ').length, 8);
    });
  });

  group('a letter typed', () {
    test('it is a search again', () {
      expect(names(namesUnderTheBox(book, 'ba')), ['Babar Dero']);
    });

    test('every match is offered, not just the most used eight', () {
      // A farm with forty customers typing two letters wants all of them.
      final many = [for (var i = 0; i < 40; i++) p('Rafiq $i', 40 - i)];
      expect(namesUnderTheBox(many, 'rafiq').length, 40);
    });

    test('a name matches from the start of any word in it', () {
      expect(names(namesUnderTheBox(book, 'memon')), ['Riaz Memon']);
      expect(names(namesUnderTheBox(book, 'rafiq')), ['Gawalo Rafiq Jatt']);
    });

    test('case is never a difference', () {
      expect(names(namesUnderTheBox(book, 'AMIR')), ['Amir Dairy']);
      expect(names(namesUnderTheBox(book, 'amir')), ['Amir Dairy']);
    });

    test('a name nobody has written offers nothing', () {
      // The box then shows "New name" instead, which is the other half of
      // this and lives in the widget.
      expect(namesUnderTheBox(book, 'zzz'), isEmpty);
    });

    test('the middle of a word does not match', () {
      // "ero" is inside "Dero" but starts no word, and matching there would
      // put half the book under every third letter.
      expect(namesUnderTheBox(book, 'ero'), isEmpty);
    });

    test('two names sharing a first letter both come up', () {
      expect(names(namesUnderTheBox(book, 'k')), [
        'Khalid Kutar',
        'Khameeso gawalo',
      ]);
    });
  });

  group('how many to offer is not fixed', () {
    test('a caller can ask for fewer', () {
      expect(namesUnderTheBox(book, '', mostUsed: 3).length, 3);
    });

    test('and it only bites when nothing is typed', () {
      expect(namesUnderTheBox(book, 'k', mostUsed: 1).length, 2);
    });
  });
}
