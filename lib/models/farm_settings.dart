import 'package:cloud_firestore/cloud_firestore.dart';
import 'helpers.dart';

/// A part of the farm the master can switch off for everybody.
///
/// Switching one off is not a permission and not a delete: the screens vanish
/// from every phone, the notifications stop, and the records stay exactly
/// where they are, waiting for it to be switched back on.
/// What an entry must say before it can be saved.
///
/// The farm asked for these in the master's own settings: a question left
/// answered by the app is a question nobody reads, and which of them matter
/// is the master's call rather than the app's. Switched off, a sensible
/// answer is filled in and the farm is trusted to change it; switched on,
/// the form holds until it is told.
enum MustSay {
  /// Which milking the litres came from. A buffalo is milked twice a day,
  /// and left unanswered they land in neither half.
  shift('askShift', 'Morning or evening'),

  /// Whether the money has moved. Picked for them, an entry on credit went
  /// in as cash whenever nobody looked at the toggle.
  paid('askPaid', 'Paid now, or on the account'),

  /// Whose hands the money passed through. Money that moved with no name
  /// against it cannot be asked about a month later.
  handler('askHandler', 'Who handled the money');

  const MustSay(this.id, this.label);

  final String id;
  final String label;
}

/// Which of those the farm insists on.
class Insists {
  const Insists(this.on);

  final Set<MustSay> on;

  bool has(MustSay m) => on.contains(m);

  bool get shift => has(MustSay.shift);
  bool get paid => has(MustSay.paid);
  bool get handler => has(MustSay.handler);

  /// All three, which is how the farm has been running since it asked for
  /// them. A record written before any of this says nothing, and silence
  /// should not quietly loosen the books.
  static const Insists all = Insists({
    MustSay.shift,
    MustSay.paid,
    MustSay.handler,
  });

  static Insists read(Object? v) {
    if (v is! Map) return all;
    final on = <MustSay>{};
    for (final m in MustSay.values) {
      // Absent means yes. Only an explicit false turns one off.
      if (v[m.id] != false) on.add(m);
    }
    return Insists(on);
  }
}

enum Feature {
  orders('orders'),
  khaata('khaata'),

  /// Everything the rider does: the round, spot sales, the handover, and the
  /// cash he collects. It has no life of its own — with neither orders nor
  /// khaata running there is nothing to load onto a motorcycle — so the master
  /// cannot switch it on by itself. See [Features.riderPossible].
  rider('rider'),

  cattle('cattle'),

  /// The other farm whose milk goes out with the farm's own.
  ///
  /// Char Yar sells Samad's milk to the same buyers, buys his cattle their
  /// feed, and holds half the rented place's advance against his name. The
  /// money runs both ways, so he is a running account rather than a customer.
  ///
  /// Off until the master switches it on, and off is the farm as it was: no
  /// second set of litres is asked for anywhere, and no record carries his
  /// name. Switched on in the middle of a month it changes nothing that has
  /// already been entered — a day with no second lot of litres on it is the
  /// farm's own milk, which is what every day in the books already is.
  partnerFarm('partnerFarm'),

  /// Entries, the ledger, reports and closing a period. The farm's own books
  /// keep working whatever else is switched off, so this one is always on.
  books('books');

  const Feature(this.id);

  final String id;

  bool get alwaysOn => this == Feature.books;
}

/// Which parts of the farm are running.
class Features {
  const Features(this._on);

  final Set<Feature> _on;

  /// A farm that has never been configured runs the books and the cattle
  /// register. Orders and khaata are deliberately left off: they are switched
  /// on the day the farm starts selling, not the day the app is installed.
  static const initial = Features({Feature.books, Feature.cattle});

  /// Whether the rider's side can be run at all. With nothing to deliver it
  /// cannot, and the switch is shown but not usable.
  bool get riderPossible =>
      _on.contains(Feature.orders) || _on.contains(Feature.khaata);

  bool has(Feature f) {
    if (f.alwaysOn) return true;
    if (f == Feature.rider) return riderPossible && _on.contains(f);
    return _on.contains(f);
  }

  bool get orders => has(Feature.orders);
  bool get khaata => has(Feature.khaata);
  bool get rider => has(Feature.rider);
  bool get cattle => has(Feature.cattle);
  bool get partnerFarm => has(Feature.partnerFarm);

  /// Anything a customer can do at all. With both off, a customer's app has
  /// nothing in it, so they are told so rather than shown empty tabs.
  bool get anythingForCustomers => orders || khaata;

  Features with_(Feature f, bool on) {
    final next = Set<Feature>.from(_on);
    if (on) {
      next.add(f);
      // Turning delivery back on brings the rider with it, which is what the
      // master means by it — otherwise the round would be on with nobody
      // able to walk it.
      if (f == Feature.orders || f == Feature.khaata) next.add(Feature.rider);
    } else {
      next.remove(f);
    }
    return Features(next);
  }

  List<String> get ids => _on.map((f) => f.id).toList();

  static Features from(Object? value) {
    if (value == null) return initial;
    final ids = _strings(value).toSet();
    return Features(
      Feature.values.where((f) => ids.contains(f.id)).toSet()
        ..add(Feature.books),
    );
  }
}

class FarmSettings {
  const FarmSettings({
    required this.name,
    required this.milkPriceCache,
    required this.bankAccount,
    required this.jazzcashNumber,
    required this.sheetId,
    required this.whatsappNumbers,
    required this.cofounderEmails,
    required this.staffEmails,
    required this.founders,
    required this.bankQr,
    required this.lastSyncAt,
    required this.syncOk,
    required this.sheetTabs,
    this.partnerFarmName = 'The other farm',
    required this.syncError,
    required this.features,
    this.insists = Insists.all,
  });

  final String name;
  final num milkPriceCache;
  final String bankAccount;
  final String jazzcashNumber;
  final String sheetId;
  final List<String> whatsappNumbers;

  /// Emails the master set aside, so those people arrive in the right place
  /// the first time they sign in.
  final List<String> cofounderEmails;
  final List<String> staffEmails;

  /// The co-founders, by name, so a rider knows who he can hand the day's
  /// cash to.
  ///
  /// Kept here rather than read from the users collection, which a rider's
  /// phone cannot see and should not. The master's app keeps it in step.
  final List<FarmPerson> founders;

  /// The bank or JazzCash QR, as a picture, so a customer paying online can
  /// scan instead of typing an account number wrong.
  final String bankQr;

  final DateTime? lastSyncAt;
  final bool syncOk;

  /// A fingerprint of what each of the app's own tabs held when the Sheet was
  /// last written, so the next write can leave the unchanged ones alone.
  ///
  /// Kept here rather than on the phone because every partner's app writes the
  /// same Sheet: a fingerprint one phone holds in memory says nothing about
  /// what another phone has since put there. Shared, it is a record of what
  /// the Sheet itself holds.
  ///
  /// Only ever an optimisation. A fingerprint that has drifted from the Sheet —
  /// because somebody typed into it by hand — is put right by the whole-Sheet
  /// write that runs when an app opens.
  final Map<String, String> sheetTabs;

  /// What the other farm is called, so no screen has to say "the other farm".
  ///
  /// Kept as a setting rather than written into the app, because the farm
  /// named it after a person and a person can be replaced by an arrangement
  /// with somebody else without the code being touched.
  final String partnerFarmName;

  /// What went wrong the last time the Sheet was written, so the master can
  /// see it without plugging the phone into anything.
  final String syncError;

  /// Which parts of the farm are switched on. Master only.
  final Features features;

  /// What an entry must say before it can be saved.
  final Insists insists;

  String get sheetUrl =>
      sheetId.isEmpty ? '' : 'https://docs.google.com/spreadsheets/d/$sheetId';

  static const fallback = FarmSettings(
    name: 'Char Yar Dairy Farm',
    milkPriceCache: 200,
    bankAccount: '',
    jazzcashNumber: '',
    sheetId: '',
    whatsappNumbers: [],
    cofounderEmails: [],
    staffEmails: [],
    founders: [],
    bankQr: '',
    lastSyncAt: null,
    syncOk: true,
    sheetTabs: {},
    syncError: '',
    features: Features.initial,
    insists: Insists.all,
  );

  factory FarmSettings.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data();
    if (m == null) return fallback;
    return FarmSettings(
      name: s(m['name']).isEmpty ? fallback.name : s(m['name']),
      milkPriceCache: m['milkPriceCache'] == null
          ? fallback.milkPriceCache
          : n(m['milkPriceCache']),
      bankAccount: s(m['bankAccount']),
      jazzcashNumber: s(m['jazzcashNumber']),
      sheetId: s(m['sheetId']),
      whatsappNumbers: _strings(m['whatsappNumbers']),
      cofounderEmails: _strings(m['autoCofounderEmails']),
      staffEmails: _strings(m['staffEmails']),
      founders: FarmPerson.listFrom(m['founders']),
      bankQr: s(m['bankQr']),
      lastSyncAt: dt(m['lastSyncAt']),
      syncOk: m['syncOk'] == null ? true : b(m['syncOk']),
      sheetTabs: _texts(m['sheetTabs']),
      partnerFarmName: s(m['partnerFarmName']).trim().isEmpty
          ? 'The other farm'
          : s(m['partnerFarmName']).trim(),
      syncError: s(m['syncError']),
      features: Features.from(m['features']),
      insists: Insists.read(m['insists']),
    );
  }
}

/// Somebody the app has to name without being able to read the users list.
class FarmPerson {
  const FarmPerson({
    required this.uid,
    required this.name,
    this.alsoKnownAs = const [],
  });

  final String uid;
  final String name;

  /// Every other way this one man has been written down.
  ///
  /// A co-founder has two records — the capital record the master opened
  /// for him and the user document his own sign-in made — and they can
  /// carry different spellings. The master wrote "Munawar Soomro" into
  /// the sheet; Google told the app his account was "Munawar Ali". Both
  /// names are on entries now, and both are him.
  ///
  /// The entry form offers one name and the books are read by the id, but
  /// what is already written down is a name, so the man has to carry the
  /// names he has been written under or the old rows never find him.
  final List<String> alsoKnownAs;

  /// Whether this written name is this man, whichever way it was spelled.
  bool answersTo(String said) {
    final key = partyKey(said);
    if (key.isEmpty) return false;
    if (partyKey(name) == key) return true;
    for (final other in alsoKnownAs) {
      if (partyKey(other) == key) return true;
    }
    return false;
  }

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'name': name,
    if (alsoKnownAs.isNotEmpty) 'alsoKnownAs': alsoKnownAs,
  };

  static List<FarmPerson> listFrom(Object? value) =>
      ((value as List?) ?? const [])
          .map((e) => (e as Map?)?.cast<String, dynamic>() ?? const {})
          .map(
            (m) => FarmPerson(
              uid: s(m['uid']),
              name: s(m['name']),
              alsoKnownAs: _strings(m['alsoKnownAs']),
            ),
          )
          .where((p) => p.uid.isNotEmpty)
          .toList();
}

/// Which co-founder a written name belongs to, or null for anybody else.
///
/// The farm's own people are known by their records, never by the letters
/// somebody typed. That cuts both ways and the second way is the one that
/// matters: a customer called Munawar, or a supplier whose name happens to
/// match a co-founder's, is not a co-founder and none of his money is
/// counted as passing through one of their hands.
///
/// Only the fields that mean "one of us" are ever put through this — who
/// handled the cash, whose own money paid for an entry, who a transfer
/// was between. Who the farm traded with is a different question and is
/// never resolved against this list.
FarmPerson? founderNamed(String said, List<FarmPerson> founders) {
  for (final p in founders) {
    if (p.answersTo(said)) return p;
  }
  return null;
}

/// Firestore maps arrive loosely typed too, and a key whose value is not a
/// string is worth dropping rather than guessing at.
Map<String, String> _texts(Object? value) {
  final m = value as Map?;
  if (m == null) return const {};
  return {
    for (final e in m.entries)
      if (e.value is String) s(e.key): e.value as String,
  };
}

/// Firestore arrays arrive loosely typed and sometimes with blanks in them.
List<String> _strings(Object? value) => ((value as List?) ?? const [])
    .map((e) => s(e).trim())
    .where((e) => e.isNotEmpty)
    .toList();
