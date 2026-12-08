import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../models/models.dart';
import '../util/money.dart';
import 'auth_service.dart';
import 'db.dart';

/// What came of trying to write the Sheet.
enum SyncResult {
  /// The Sheet now matches the app.
  written,

  /// Another phone had just written, or one write was already running. The
  /// change is still only in the app, so this is tried again.
  skipped,

  /// It was attempted and did not work — no signal, or Google said no.
  failed,

  /// No sheet linked, or the permission has never been granted. Nothing to
  /// retry: somebody has to do something first.
  notReady,

  /// Google refused this phone the farm's sheet.
  ///
  /// Not a failure and not worth another go. The Sheet belongs to the
  /// master's Google account, and a co-founder's phone holds a Sheets token
  /// from his own sign-in — so it asks, and is told no, and will be told no
  /// every forty-five seconds for as long as the app is open unless this is
  /// kept apart from the rest. His phone has nothing to fix.
  denied,
}

/// This phone is not the one that keeps the Sheet.
///
/// Thrown where Google says no rather than where something went wrong: the
/// difference is whether the farm has a problem or this handset simply has
/// no business writing.
class _NotMine implements Exception {
  const _NotMine(this.code);

  final int code;

  @override
  String toString() => 'This phone cannot write to the farm\'s sheet ($code)';
}

/// The farm's books, mirrored into its Google Sheet as they change.
///
/// Written from the phone with the partner's own Google account rather than
/// from a server, because a server here means Cloud Functions, and those need
/// a card on the Firebase project. This needs nothing but the sheet's link and
/// one extra permission at sign-in.
///
/// Not a button. Every change the app makes lands in the Sheet a few seconds
/// later, so the Sheet is a live second copy of the books — which is also the
/// farm's backup, and the surface it builds its own tables and charts on.
///
/// Each tab is rewritten whole rather than appended to. The farm's books are a
/// few hundred rows; working out which rows changed would cost more than
/// writing all of them, and a full rewrite is the only way a corrected or
/// deleted entry ever leaves the Sheet. Tabs the app does not own are never
/// touched, so anything built alongside them survives.
class SheetSync {
  SheetSync._();

  /// Writing to a spreadsheet the person can already open. Sensitive enough
  /// that Google asks about it once, and no more than is needed: the app can
  /// reach no other file in the account.
  /// Declared where the sign-in is, because that is where it is now asked
  /// for — a second copy of the string is a second thing to get wrong.
  static const scope = AuthService.sheetsScope;

  static const _api = 'https://sheets.googleapis.com/v4/spreadsheets';

  /// How long to wait for the changes to stop before writing.
  ///
  /// A round of deliveries fires a dozen updates in a few seconds; without
  /// this the Sheet would be rewritten a dozen times for one round.
  static const _settle = Duration(seconds: 6);

  /// The soonest one phone will write after another one did.
  ///
  /// Every partner's app mirrors, so that the Sheet keeps up even when the
  /// master's phone is in his pocket. They would otherwise all write the same
  /// rows at the same moment.
  ///
  /// Forty-five seconds once, because a write meant the whole Sheet and two
  /// phones doing that together was worth avoiding at the cost of the Sheet
  /// lagging. Now that a write carries only the tabs that changed, a second
  /// phone arriving on the same books writes nothing at all — so the wait
  /// buys much less and costs the farm a minute of staring at old figures.
  static const _cooldown = Duration(seconds: 12);

  static Timer? _timer;
  static Timer? _retry;
  static bool _writing = false;
  static String? _lastError;

  /// The last token Google gave us, and when it stops working.
  ///
  /// Kept because asking Google again is not free: on a phone with more than
  /// one Google account the ask can put the account picker on the screen, and
  /// the Sheet is written every time anything changes. Four taps to sign in
  /// once was the farm's experience of that. A token lasts about an hour;
  /// this throws it away early so a write never fails on a stale one.
  static String? _cached;
  static DateTime? _cachedUntil;

  /// Whether the plugin has been woken up this run.
  ///
  /// After a restart Firebase still knows who is signed in and the Google
  /// plugin does not, so it has to be asked once. Asked more than once, on a
  /// phone carrying several Google accounts, it stops being able to pick
  /// silently and shows the picker — which is what was happening on every
  /// single write.
  static bool _woken = false;

  /// What went wrong last time, for the screen that shows the Sheet's state.
  static String? get lastError => _lastError;

  /// Whether the account has already granted the permission, without asking.
  static Future<bool> get authorised async =>
      (await _token(prompt: false)) != null;

  /// Whether Google has refused this phone the farm's sheet.
  ///
  /// Asked once and remembered for the run. The answer does not change
  /// while the app is open, and acting on it is the difference between a
  /// phone that tries twice a minute for ever and one that reads the room.
  static bool _denied = false;
  static bool get deniedHere => _denied;

  /// Asks for the permission. Only from a button the person pressed.
  static Future<bool> requestAccess() async {
    final token = await _token(prompt: true);
    return token != null;
  }

  /// Note that something changed. Writes once the changes stop.
  ///
  /// The books are gathered inside the timer rather than at the call, because
  /// a round of deliveries calls this a dozen times a second and gathering
  /// them means reading the ledger.
  ///
  /// A write that does not happen is tried again. Without that, a change made
  /// inside another phone's cooldown — or while the signal was gone — would
  /// never reach the Sheet at all, and the two would stay apart until somebody
  /// happened to change something else.
  static void nudge(Future<SheetBooks> Function() read) {
    _timer?.cancel();
    _timer = Timer(_settle, () => _attempt(read));
  }

  /// Writes now, whatever another phone has just done.
  ///
  /// Used when an app opens: whatever happened while every partner's phone was
  /// shut — a rider's round, a customer's order — is in the books and not in
  /// the Sheet, and the first partner to open the app puts that right.
  ///
  /// This one writes every tab rather than only the changed ones, and it is
  /// the whole reason the fingerprints are safe to trust the rest of the time.
  /// A fingerprint says what the app last wrote, not what the Sheet holds now:
  /// type into the Sheet by hand and the two part company. Once per launch the
  /// Sheet is written out whole, so any such drift lives until somebody opens
  /// the app and no longer.
  static void catchUp(Future<SheetBooks> Function() read) {
    _timer?.cancel();
    _timer = Timer(
      const Duration(seconds: 2),
      () => _attempt(read, force: true, everything: true),
    );
  }

  static Future<void> _attempt(
    Future<SheetBooks> Function() read, {
    bool force = false,
    bool everything = false,
  }) async {
    _retry?.cancel();
    _retry = null;
    try {
      final books = await read();
      final result = await push(books, force: force, everything: everything);
      // Anything but a write leaves the change in the app and not in the
      // Sheet, so come back to it rather than waiting for the farm to type
      // something else.
      //
      // `notReady` is in here for a reason that cost three days of a stale
      // Sheet. On a cold start the Google plugin has not restored the account
      // yet, so the permission check comes back empty and this gives up — and
      // because the catch-up only runs once per launch, nothing tried again.
      // The screen meanwhile asked the same question a few seconds later, got
      // a token, and quite correctly hid the button offering to fix it. The
      // farm was left looking at a permission error it did not have, on a
      // Sheet that would not move.
      // A refusal is the one answer not worth asking again. Everything
      // else — a skipped write, a plugin not yet awake, no signal — comes
      // back round, which is what stopped a change from being stranded.
      if (result == SyncResult.denied) return;
      if (result != SyncResult.written) {
        _retry = Timer(
          _waitAfter(result, books),
          () => _attempt(read, force: force, everything: everything),
        );
      }
    } catch (e) {
      _lastError = '$e';
      _retry = Timer(_cooldown, () => _attempt(read));
    }
  }

  /// How long to wait before trying again.
  ///
  /// A write skipped because another phone wrote four seconds ago used to
  /// wait another whole forty-five, so a change made just after somebody
  /// else's write sat for a minute and a half while the farm watched a
  /// Sheet that would not move. It only has to wait out what is left of
  /// the cooldown.
  ///
  /// Anything else — no signal, Google saying no — waits the full time.
  /// Hammering a connection that is not there mends nothing.
  static Duration _waitAfter(SyncResult result, SheetBooks books) {
    if (result != SyncResult.skipped || books.lastSyncAt == null) {
      return _cooldown;
    }
    final left = _cooldown - DateTime.now().difference(books.lastSyncAt!);
    const floor = Duration(seconds: 3);
    return left < floor ? floor : left + const Duration(seconds: 1);
  }

  static void stop() {
    _denied = false;
    _timer?.cancel();
    _retry?.cancel();
    _timer = null;
    _retry = null;
    // Somebody else may sign in next. Their Sheet is not this one's.
    _cached = null;
    _cachedUntil = null;
    _woken = false;
  }

  /// Writes the books into the Sheet.
  ///
  /// Says which of the four things happened, because the caller has to know
  /// whether to come back to it: a skipped or failed write leaves the Sheet
  /// behind the app, and that is the one state this is meant to prevent.
  static Future<SyncResult> push(
    SheetBooks books, {
    bool force = false,
    bool everything = false,
  }) async {
    if (books.sheetId.isEmpty) return SyncResult.notReady;
    if (_writing) return SyncResult.skipped;

    if (!force && books.lastSyncAt != null) {
      final since = DateTime.now().difference(books.lastSyncAt!);
      if (since < _cooldown) return SyncResult.skipped;
    }

    _writing = true;
    try {
      final token = await _token(prompt: false);
      if (token == null) {
        // Not recorded as a failure. On a cold start this is usually the
        // Google plugin not being awake yet rather than a permission the farm
        // has not given, and writing it down puts a red line on the settings
        // screen that stays there long after it stopped being true — next to
        // a button that has correctly disappeared, because by the time the
        // screen asked, the answer was yes.
        _lastError = 'Not allowed to write to the sheet yet.';
        return SyncResult.notReady;
      }

      final tabs = books.tabs;
      final now = SheetBooks.fingerprintsOf(tabs);
      final held = books.wasWritten;

      // Only the tabs that actually changed. A khaata receipt moves two of
      // them; rewriting the animals and the wages as well is most of what
      // made the Sheet trail the app by a minute on a busy evening.
      final due = everything
          ? tabs.keys.toList()
          : [
              for (final t in tabs.keys)
                if (now[t] != held[t]) t,
            ];

      if (due.isEmpty) {
        // The Sheet already says what the app says. Not skipped — there is
        // nothing to come back for, and calling it skipped would set the
        // retry timer running against a Sheet that is already right.
        _lastError = null;
        return SyncResult.written;
      }

      // The tabs are only looked up when one of them might be missing. Every
      // tab we hold a fingerprint for was written at least once, so it is
      // there — and this saves a round trip on the ordinary write.
      if (everything || due.any((t) => !held.containsKey(t))) {
        await _ensureTabs(books.sheetId, token, tabs.keys.toList());
      }
      await _clear(books.sheetId, token, due);
      await _write(books.sheetId, token, {for (final t in due) t: tabs[t]!});

      _lastError = null;
      await _record(
        ok: true,
        wrote: {...held, for (final t in due) t: now[t]!},
      );
      return SyncResult.written;
    } on _NotMine catch (e) {
      // Not the farm's failure and not written down as one. The master's
      // phone keeps the Sheet; this one simply watches.
      _lastError = '$e';
      _denied = true;
      return SyncResult.denied;
    } catch (e) {
      _lastError = '$e';
      debugPrint('Sheet sync failed: $e');
      await _record(ok: false);
      return SyncResult.failed;
    } finally {
      _writing = false;
    }
  }

  // ---- Google ----

  static Future<String?> _token({required bool prompt}) async {
    final held = _cached;
    final until = _cachedUntil;
    if (held != null && until != null && DateTime.now().isBefore(until)) {
      return held;
    }

    try {
      await AuthService.ensureGoogleReady();
      final google = GoogleSignIn.instance;
      final client = google.authorizationClient;

      // Ask for the token first. If the account has already granted the
      // permission and the plugin knows who it is, this needs no waking and
      // shows nothing.
      var granted = await client.authorizationForScopes([scope]);

      // Only if that came back empty is the plugin worth waking — and only
      // once, because waking it again is what puts the picker on screen.
      if (granted == null && (!_woken || prompt)) {
        _woken = true;
        await google.attemptLightweightAuthentication();
        granted = await client.authorizationForScopes([scope]);
      }

      if (granted == null) {
        if (!prompt) return null;
        granted = await client.authorizeScopes([scope]);
      }
      return _keep(granted.accessToken);
    } catch (e) {
      _lastError = '$e';
      return null;
    }
  }

  /// Holds on to a token for a while, and hands it back.
  ///
  /// Fifty minutes against Google's hour, so a write that starts just inside
  /// the window does not finish just outside it.
  static String _keep(String token) {
    _cached = token;
    _cachedUntil = DateTime.now().add(const Duration(minutes: 50));
    return token;
  }

  static Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Content-Type': 'application/json',
  };

  /// Adds any tab the Sheet does not have yet, and leaves every other tab —
  /// including whatever the farm has built for itself — alone.
  static Future<void> _ensureTabs(
    String id,
    String token,
    List<String> wanted,
  ) async {
    final res = await http.get(
      Uri.parse('$_api/$id?fields=sheets.properties.title'),
      headers: _headers(token),
    );
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw _NotMine(res.statusCode);
    }
    if (res.statusCode != 200) {
      throw Exception('Could not read the sheet (${res.statusCode})');
    }

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final have = ((body['sheets'] as List?) ?? const [])
        .map((s) => ((s as Map)['properties'] as Map)['title'] as String)
        .toSet();

    final missing = wanted.where((t) => !have.contains(t)).toList();
    if (missing.isEmpty) return;

    final add = await http.post(
      Uri.parse('$_api/$id:batchUpdate'),
      headers: _headers(token),
      body: jsonEncode({
        'requests': [
          for (final title in missing)
            {
              'addSheet': {
                'properties': {'title': title},
              },
            },
        ],
      }),
    );
    if (add.statusCode == 401 || add.statusCode == 403) {
      throw _NotMine(add.statusCode);
    }
    if (add.statusCode != 200) {
      throw Exception('Could not add the tabs (${add.statusCode})');
    }
  }

  /// Empties the app's own tabs before writing, so a deleted entry actually
  /// disappears instead of being left behind under the new rows.
  static Future<void> _clear(String id, String token, List<String> tabs) async {
    final res = await http.post(
      Uri.parse('$_api/$id/values:batchClear'),
      headers: _headers(token),
      body: jsonEncode({
        'ranges': [for (final t in tabs) "'$t'!A1:Z10000"],
      }),
    );
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw _NotMine(res.statusCode);
    }
    if (res.statusCode != 200) {
      throw Exception('Could not clear the tabs (${res.statusCode})');
    }
  }

  static Future<void> _write(
    String id,
    String token,
    Map<String, List<List<String>>> tabs,
  ) async {
    final res = await http.post(
      Uri.parse('$_api/$id/values:batchUpdate'),
      headers: _headers(token),
      body: jsonEncode({
        // The Sheet reads dates as dates and rupees as numbers this way, which
        // is what lets the farm chart them without touching anything.
        'valueInputOption': 'USER_ENTERED',
        'data': [
          for (final tab in tabs.entries)
            {
              'range': "'${tab.key}'!A1",
              'majorDimension': 'ROWS',
              'values': tab.value,
            },
        ],
      }),
    );
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw _NotMine(res.statusCode);
    }
    if (res.statusCode != 200) {
      throw Exception('Could not write the rows (${res.statusCode})');
    }
  }

  static Future<void> _record({
    required bool ok,
    Map<String, String>? wrote,
  }) async {
    try {
      await Db.farmSettings.set({
        'lastSyncAt': FieldValue.serverTimestamp(),
        'syncOk': ok,
        'sheetTabs': ?wrote,
        if (!ok && _lastError != null) 'syncError': _lastError,
        if (ok) 'syncError': FieldValue.delete(),
      }, SetOptions(merge: true));
    } catch (_) {
      // The Sheet is written either way; this is only the status light.
    }
  }
}

/// Everything the Sheet shows, gathered once so the writer has no opinions
/// about where any of it came from.
///
/// Each tab is a header row and then the rows themselves — nothing merged,
/// nothing formatted, one thing per column. That is what lets the farm build
/// its own tables and charts on top without fighting the layout.
class SheetBooks {
  const SheetBooks({
    required this.sheetId,
    required this.lastSyncAt,
    required this.wasWritten,
    required this.txns,
    required this.periods,
    required this.partners,
    required this.contributions,
    required this.ratios,
    required this.khaata,
    required this.deliveries,
    required this.animals,
    required this.summary,
  });

  final String sheetId;
  final DateTime? lastSyncAt;

  /// A fingerprint of what each tab held when the Sheet was last written.
  final Map<String, String> wasWritten;

  final List<Txn> txns;
  final List<FarmMonth> periods;
  final List<Partner> partners;
  final List<Contribution> contributions;
  final Map<String, double> ratios;
  final List<UdhaarAccount> khaata;
  final List<Delivery> deliveries;
  final List<Animal> animals;
  final List<(String, num)> summary;

  static String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static String _n(num? v) => v == null ? '' : v.toString();

  /// A fingerprint of each tab as it stands now.
  ///
  /// FNV-1a rather than [Object.hashCode], which Dart makes no promise about
  /// across runs or releases. These are written into the farm's settings and
  /// compared by other phones running other builds, so the same rows have to
  /// come out as the same fingerprint everywhere, for ever.
  static Map<String, String> fingerprintsOf(
    Map<String, List<List<String>>> tabs,
  ) => {for (final t in tabs.entries) t.key: _print(t.value)};

  static String _print(List<List<String>> rows) {
    // 64-bit FNV-1a, in two 32-bit halves because Dart's web target has no
    // 64-bit integers and this has to agree with itself on every phone.
    var a = 0x811c9dc5;
    var b = 0x01000193;
    for (final row in rows) {
      for (final cell in row) {
        for (final unit in cell.codeUnits) {
          a = ((a ^ unit) * 0x01000193) & 0xFFFFFFFF;
          b = ((b ^ unit) * 0x85ebca6b) & 0xFFFFFFFF;
        }
        a = ((a ^ 0x1F) * 0x01000193) & 0xFFFFFFFF;
      }
      a = ((a ^ 0x0A) * 0x01000193) & 0xFFFFFFFF;
      b = ((b ^ rows.length) * 0x85ebca6b) & 0xFFFFFFFF;
    }
    return '${a.toRadixString(16)}${b.toRadixString(16)}';
  }

  /// Every tab, every time — even the empty ones.
  ///
  /// They used to be left out when the farm had nothing in them, which read
  /// as tidy and was wrong: a tab is only emptied if it is in this list, so
  /// the day the last animal was removed its tab stopped being rewritten and
  /// kept showing the animals that were no longer there. An empty tab with a
  /// header row on it is honest; a stale one is not.
  Map<String, List<List<String>>> get tabs => {
    'Summary': [
      ['What', 'Rupees'],
      for (final (label, value) in summary) [label, _n(value)],
    ],

    'Entries': [
      [
        'Date',
        'Period',
        'Type',
        'In or out',
        'Party',
        'Category',
        'Quantity',
        'Unit',
        'Rate',
        'Amount',
        'Paid',
        'Paid so far',
        'Still owed',
        'How',
        'Handled by',
        'Entered by',
        'Receipt',
        'Note',
      ],
      for (final t in txns)
        [
          _date(t.date),
          t.monthId,
          t.type.label,
          t.type.isIncoming ? 'In' : 'Out',
          t.party,
          t.category,
          _n(t.qty),
          t.unit ?? '',
          _n(t.rate),
          _n(t.amount),
          t.paid ? 'Yes' : 'No',
          // How much of it has actually gone, and what is left on it.
          // "Yes or no" cannot say that sixteen lakh of a twenty-six
          // lakh purchase has been paid, and most of the farm's big
          // money is that shape.
          _n(t.paidSoFar),
          _n(t.outstanding),
          t.paid ? t.payVia.label : '',
          t.handledBy,
          t.createdByName,
          t.hasReceipt ? 'Yes' : '',
          t.note,
        ],
    ],

    'Periods': [
      [
        'Period',
        'From',
        'To',
        'State',
        'Sales',
        'Running costs',
        'Cattle & equipment',
        'Profit',
        'Shared out',
        'Closed on',
      ],
      for (final p in periods)
        [
          periodLabel(p),
          p.from == null ? '' : _date(p.from!),
          p.to == null ? '' : _date(p.to!),
          p.status,
          _n(p.sales),
          _n((p.purchases ?? 0) + (p.expenses ?? 0) - (p.assets ?? 0)),
          _n(p.assets),
          _n(p.profit),
          _n(p.profitShared),
          p.closedAt == null ? '' : _date(p.closedAt!),
        ],
    ],

    'Co-founders': [
      [
        'Name',
        'Email',
        'In for',
        'Put in',
        'Still to come',
        'Left in from profit',
        'Capital',
        'Share %',
        'Taken out',
      ],
      for (final p in partners)
        [
          p.name,
          p.email,
          _n(p.pledged),
          _n(p.invested),
          _n(p.stillToPayIn),
          _n(p.profitHeld),
          _n(p.inTheFarm),
          ((ratios[p.id] ?? 0) * 100).toStringAsFixed(1),
          _n(p.withdrawn),
        ],
    ],

    // Every rupee of the four of them's own money, line by line. The tab
    // the farm will read when somebody asks what he has put in: the card's
    // total is the sum of these and of nothing else.
    'Money in': [
      [
        'Date',
        'Who',
        'Amount',
        'Kind',
        'How it went in',
        'Taken by',
        'How',
        'Note',
      ],
      for (final c in contributions)
        [
          _date(c.date),
          c.partnerName,
          _n(c.amount),
          c.kind.label,
          c.source.label,
          c.receivedBy,
          c.payVia.label,
          c.note,
        ],
    ],

    'Khaata': [
      [
        'Customer',
        'Mobile',
        'Litres a day',
        'Round',
        'Rate',
        'Balance',
        'State',
      ],
      for (final k in khaata)
        [
          k.name,
          k.mobile,
          _n(k.litresPerDay),
          k.slot,
          _n(k.rate),
          _n(k.balance),
          k.status.label,
        ],
    ],

    'Deliveries': [
      [
        'Date',
        'Customer',
        'Litres',
        'Rate',
        'Amount',
        'Round',
        'Marked by',
        'Billed',
      ],
      for (final d in deliveries)
        [
          _date(d.date),
          d.customerName,
          _n(d.litres),
          _n(d.rate),
          _n(d.amount),
          d.slot,
          d.deliveredByName,
          d.billed ? 'Yes' : 'No',
        ],
    ],

    'Cattle': [
      [
        'Tag',
        'Name',
        'Kind',
        'State',
        'Litres a day',
        'Bought for',
        'Bought on',
      ],
      for (final a in animals)
        [
          a.tag,
          a.name,
          a.species.label,
          a.status.name,
          _n(a.dailyLitres),
          _n(a.price),
          a.boughtOn == null ? '' : _date(a.boughtOn!),
        ],
    ],
  };
}
