import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/session.dart';
import '../theme/tokens.dart';
import '../util/money.dart';

/// A white, rounded, softly lifted card — the single container every screen
/// is built from.
///
/// This used to be a transparent box with a hairline border and printer's
/// registration marks in the corners. On a phone in daylight that reads as one
/// flat grey sheet with nothing on it to grab, so the card now has its own
/// surface and sits slightly above the page.
class RegCard extends StatelessWidget {
  const RegCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(T.pad),
    this.onTap,
    this.dim = false,
    this.stripe,
    this.wash,
  });

  final Widget child;

  /// Geometry rather than plain insets, so a card can be padded by the side
  /// the reader starts on instead of the left-hand side of the glass. In
  /// English the two are the same; in Urdu they are opposite.
  final EdgeInsetsGeometry padding;

  final VoidCallback? onTap;

  /// Blocked users and inactive rows render at 55% opacity.
  final bool dim;

  /// A thick edge down the side the reader starts on, for a row whose state
  /// should read from across a courtyard: green for done, a soft red for
  /// still to go. On the left in English, on the right in Urdu — the eye
  /// meets it before the words either way, which is the whole point of it.
  final Color? stripe;

  /// A faint tint behind the card, to go with the stripe.
  final Color? wash;

  @override
  Widget build(BuildContext context) {
    Widget card = DecoratedBox(
      decoration: BoxDecoration(
        color: wash ?? T.surface,
        borderRadius: T.round,
        boxShadow: T.shadow,
      ),
      child: ClipRRect(
        borderRadius: T.round,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            splashColor: T.accent100,
            highlightColor: T.accent100.withValues(alpha: 0.5),
            // The card's height comes from its content, and the stripe is
            // then painted down the full height of it.
            //
            // A stretched Row would have been the obvious way to write this,
            // and it is wrong: inside a scrolling list there is no height to
            // stretch to, so the Row asks to be infinitely tall and the whole
            // card — and everything after it in the list — silently fails to
            // draw. A Stack takes its size from the child that is not
            // positioned, which is the content, so there is nothing to
            // stretch to and nothing to go wrong.
            child: Stack(
              children: [
                Padding(
                  // The stripe is four points wide and painted over the
                  // card, so the content is pushed clear of it by the same
                  // four — on the side the reader starts on. Added rather
                  // than summed because EdgeInsetsGeometry, which is what
                  // lets a caller pass either kind, has no '+'.
                  padding: stripe == null
                      ? padding
                      : padding.add(const EdgeInsetsDirectional.only(start: 4)),
                  child: child,
                ),
                if (stripe != null)
                  PositionedDirectional(
                    start: 0,
                    top: 0,
                    bottom: 0,
                    width: 4,
                    child: ColoredBox(color: stripe!),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    if (dim) card = Opacity(opacity: 0.55, child: card);
    return card;
  }
}

/// The headline figure on a page: white on the farm's navy-to-blue wash.
///
/// Only one of these belongs on a screen — it is the answer to "how are we
/// doing", and a page with three of them has no answer at all.
class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.label,
    required this.value,
    this.note,
    this.trailing,
    this.gradient,
    this.onTap,
    this.chip,
  });

  final String label;
  final String value;
  final String? note;

  /// A chip on the same line as the label — "Open", "Sealed", a period name.
  final Widget? trailing;

  /// A second figure beside the big one, in its own tinted pill — this
  /// period's profit next to the cash, so the headline answers both halves
  /// of what anybody asks: what have we got, and how is it going.
  final HeroChip? chip;

  /// Overrides the navy wash, for a page that has taken a filter's colour.
  final LinearGradient? gradient;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: gradient ?? T.heroWash,
      borderRadius: T.round,
      boxShadow: T.shadowLift,
    ),
    child: ClipRRect(
      borderRadius: T.round,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label.toUpperCase(),
                        style: T.kicker.copyWith(color: T.onHeroQuiet),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ?trailing,
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Text(
                        value,
                        style: T.num36.copyWith(color: T.onHero),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (chip != null) ...[
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: chip!,
                      ),
                    ],
                  ],
                ),
                if (note != null) ...[
                  const SizedBox(height: 4),
                  Text(note!, style: T.meta.copyWith(color: T.onHeroQuiet)),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The second figure on the headline card: how the period is going, beside
/// how much there is.
///
/// Its own ink and its own tint rather than the money colours, because it
/// sits on the deep hero wash where a green that reads on a card disappears
/// and a red turns to mud. The arrow carries the direction and the tint only
/// supports it, so it still reads for anybody who cannot tell the two apart.
class HeroChip extends StatelessWidget {
  const HeroChip({super.key, required this.label, required this.up});

  final String label;
  final bool up;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsetsDirectional.fromSTEB(8, 5, 10, 5),
    decoration: BoxDecoration(
      color: T.onHero.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(T.pill),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          up ? Icons.trending_up : Icons.trending_down,
          size: 15,
          color: T.onHero,
        ),
        const SizedBox(width: 5),
        Text(label, style: T.bodyMid.copyWith(fontSize: 12.5, color: T.onHero)),
      ],
    ),
  );
}

/// A figure in a small card with a coloured top edge — the pair of tiles under
/// the hero. The edge carries the meaning, so the tiles read at a glance.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.tone,
    this.note,
    this.onTap,
  });

  final String label;
  final String value;
  final Color tone;
  final String? note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: T.surface,
      borderRadius: T.round,
      boxShadow: T.shadow,
    ),
    child: ClipRRect(
      borderRadius: T.round,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(height: 3, color: tone),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(13, 11, 13, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label.toUpperCase(),
                      style: T.kicker,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(value, style: T.num26.copyWith(color: tone)),
                    ),
                    if (note != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        note!,
                        style: T.meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// One square in the grid of things a person can go and do: icon in a tinted
/// rounded square, name underneath.
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    this.icon,
    this.drawn,
    required this.label,
    required this.tone,
    this.onTap,
    this.badge = 0,
  }) : assert(icon != null || drawn != null, 'a tile needs something to show');

  final IconData? icon;

  /// A hand-drawn icon, for the few things Material has no glyph for — the
  /// farm's own animals, chiefly.
  final Widget? drawn;

  final String label;
  final Color tone;
  final VoidCallback? onTap;
  final int badge;

  @override
  Widget build(BuildContext context) => Pressable(
    height: 96,
    onTap: onTap,
    face: T.surface,
    depth: 3,
    border: Border.all(color: T.divider, width: 1),
    glow: T.shadow,
    child: Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(6, 10, 6, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 42,
                height: 42,
                // Centred, so the icon keeps its own size. Without this
                // the box hands the child tight constraints and a drawn
                // icon is stretched to fill the whole tile.
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  // Each errand has its own colour and the square behind
                  // the glyph carries it, so the grid is read by colour
                  // from across the yard before any of it is read as words.
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tone.withValues(alpha: T.isDark ? 0.34 : 0.20),
                      tone.withValues(alpha: T.isDark ? 0.14 : 0.08),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(T.radiusXs + 3),
                  border: Border.all(
                    color: tone.withValues(alpha: 0.30),
                    width: 1,
                  ),
                  // The light the square throws onto the tile behind it.
                  // On a black page fourteen errands read as fourteen lit
                  // signs rather than fourteen grey boxes; on a white one
                  // it comes to almost nothing, which is right — a glow
                  // on paper is a smudge.
                  boxShadow: T.glowOf(tone),
                ),
                child: drawn ?? Icon(icon, size: 22, color: tone),
              ),
              if (badge > 0)
                PositionedDirectional(
                  end: -5,
                  top: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: T.pending,
                      borderRadius: BorderRadius.circular(T.pill),
                    ),
                    child: Text(
                      '$badge',
                      style: T.meta.copyWith(
                        color: T.inkOn(T.pending),
                        fontSize: 10,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 7),
          Flexible(
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: T.meta.copyWith(
                color: T.text,
                fontSize: 11.5,
                height: 1.2,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Three to a row on a phone, more on a tablet — sized by the tiles rather
/// than by a fixed count, so nothing stretches across a wide screen.
class ActionGrid extends StatelessWidget {
  const ActionGrid({super.key, required this.tiles});

  final List<ActionTile> tiles;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, c) {
      final columns = (c.maxWidth / 118).floor().clamp(3, 6);
      const gap = 9.0;
      final side = (c.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final t in tiles) SizedBox(width: side, child: t)],
      );
    },
  );
}

/// A rupee figure written in the colour of its state: deep when the money has
/// moved, pale when it is still only owed.
class Money extends StatelessWidget {
  const Money(
    this.amount, {
    super.key,
    required this.incoming,
    required this.settled,
    this.style,
  });

  final num amount;
  final bool incoming;
  final bool settled;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Text(
    rs(amount),
    style: (style ?? T.bodyMid).copyWith(
      color: T.money(incoming: incoming, settled: settled),
      fontWeight: T.moneyWeight(settled),
    ),
  );
}

/// A button built as an object with a thickness, not a coloured rectangle.
///
/// The farm looked at the flat version and said it did not look like
/// anything you could press. So every button in the app is now two pieces:
/// a face, and a lip of the same colour driven into the dark underneath it.
/// Press it and the face drops onto the lip and the button gets shallower —
/// the height never changes, so nothing on the page moves.
///
/// This is the only place that geometry is written down. Every button in
/// the app goes through it, which is what keeps them all the same object.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.height,
    this.onTap,
    this.face,
    this.gradient,
    this.radius = T.radiusSm,
    this.depth = 4,
    this.border,
    this.glow,
  });

  final Widget child;
  final double height;
  final VoidCallback? onTap;

  /// The face's colour, or [gradient] for the ones that carry a wash.
  final Color? face;
  final Gradient? gradient;

  final double radius;

  /// How thick the button is. The lip is this tall at rest and 1 px down.
  final double depth;

  final BoxBorder? border;
  final List<BoxShadow>? glow;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  bool get _live => widget.onTap != null;

  void _set(bool v) {
    if (_down != v && _live) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(widget.radius);
    final face = widget.face ?? T.fill;
    final lip = _live ? T.lipOf(face) : T.n400;
    final sunk = _down && _live;

    return Semantics(
      button: true,
      enabled: _live,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap,
        child: SizedBox(
          height: widget.height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: lip,
              borderRadius: r,
              boxShadow: sunk ? null : widget.glow,
            ),
            child: AnimatedPadding(
              duration: const Duration(milliseconds: 70),
              curve: Curves.easeOut,
              padding: EdgeInsets.only(
                top: sunk ? widget.depth - 1 : 0,
                bottom: sunk ? 1 : widget.depth,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: widget.gradient == null ? face : null,
                  gradient: widget.gradient ?? T.faceOf(face),
                  borderRadius: r,
                  border:
                      widget.border ??
                      Border(top: BorderSide(color: T.lit, width: 1)),
                ),
                child: Center(child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The one action a screen is really for: the farm's wash, rounded, thick.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.busy = false,
    this.height = 50,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    const ink = Color(0xFFFFFFFF);
    return SizedBox(
      width: double.infinity,
      child: Pressable(
        height: height,
        onTap: enabled ? onPressed : null,
        gradient: enabled ? T.cta : null,
        face: enabled ? null : T.n300,
        // The button that does the thing is the brightest thing on the
        // page. Through [T.glowOf] so it answers to the skin: a real glow
        // on the two black ones, barely a shadow on the two pale ones.
        glow: enabled ? T.glowOf(T.accent, strong: true) : null,
        child: busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: ink),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(
                      icon,
                      size: 18,
                      color: enabled ? ink : T.inkOn(T.n300),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    label,
                    style: T.bodyMid.copyWith(
                      color: enabled ? ink : T.inkOn(T.n300),
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// The same object in the page's own colour, for the second-choice actions
/// (Approve, Mark paid, Add). Thinner lip, because it is a lesser thing.
class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.danger = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool danger;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final off = onPressed == null;
    final fg = off
        ? T.n500
        : danger
        ? T.alert
        : T.accent700;
    return Pressable(
      height: compact ? 36 : T.tap + 2,
      onTap: onPressed,
      face: T.raised,
      depth: 3,
      border: Border.all(
        color: off ? T.n300 : fg.withValues(alpha: 0.42),
        width: 1.3,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: T.bodyMid.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum TagTone { neutral, accent, good, warn, bad }

/// The farm crest.
///
/// A round emblem, dark with gold, so it needs no ground of its own — it
/// reads on a pale page and on a black one alike. [mark] is the same crest
/// on a tile of its own colour, for the two places that cannot give it a
/// background: a 36 point top bar, and the home screen of a phone whose
/// wallpaper nobody chose.
class FarmLogo extends StatelessWidget {
  const FarmLogo({super.key, this.width = 180, this.mark = false});

  final double width;

  /// The roundel alone. At 36 points the whole lockup is a smudge; one mark
  /// is still recognisable.
  final bool mark;

  @override
  Widget build(BuildContext context) {
    // Decode at the size it will be drawn at, times the screen's own scale.
    // Without this the whole picture is decoded at full size into memory for
    // a 36-point badge, which is most of what the app was doing while it
    // looked like it was still loading.
    final ratio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 3;
    final cache = (width * ratio).round();

    if (mark) {
      // The mark is drawn on its ground already.
      return ClipRRect(
        borderRadius: BorderRadius.circular(T.radiusXs),
        child: Image.asset(
          'assets/mark.png',
          width: width,
          height: width,
          cacheWidth: cache,
        ),
      );
    }
    // No card behind it. The crest is a complete emblem with its own
    // ring, and the ring is near-black: a navy tile behind it reads as a
    // second rectangle round a circle. The lockup before this one was
    // silver line-work that disappeared on anything pale and genuinely
    // needed a dark ground; swapping the drawing swapped the rule.
    return Image.asset('assets/logo.png', width: width, cacheWidth: cache);
  }
}

/// Small status chip: "Open", "Pending", "unpaid", "Sheets synced".
class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.tone = TagTone.neutral});

  final String label;
  final TagTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      TagTone.neutral => (T.n200, T.n700),
      TagTone.accent => (T.accent100, T.accent700),
      TagTone.good => (T.moneyInWash, T.moneyIn),
      TagTone.warn => (T.moneyDueWash, T.moneyDue),
      TagTone.bad => (T.pendingWash, T.pending),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(T.pill),
      ),
      child: Text(
        label,
        style: T.meta.copyWith(
          color: fg,
          fontWeight: FontWeight.w500,
          height: 1.1,
        ),
      ),
    );
  }
}

/// Uppercase 11 px label above a number or section.
class Kicker extends StatelessWidget {
  const Kicker(this.text, {super.key, this.tone});

  final String text;

  /// A colour, where this heading marks something out from what is beside
  /// it — the other farm's box among the farm's own. See [Field.tone].
  final Color? tone;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: tone == null ? T.kicker : T.kicker.copyWith(color: tone),
  );
}

/// Rounded segmented control used for filters and either/or choices.
class Segmented<V> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.compact = false,
    this.tone,
  });

  final V value;
  final List<(V, String)> options;
  final ValueChanged<V> onChanged;
  final bool compact;

  /// The colour the chosen segment takes. Defaults to the app's blue; a
  /// filtered page passes its own so the control matches the page.
  final Color? tone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: T.n200,
      borderRadius: BorderRadius.circular(T.radiusSm),
    ),
    child: Row(
      children: [
        for (final option in options)
          Expanded(
            child: _Seg(
              label: option.$2,
              selected: option.$1 == value,
              compact: compact,
              tone: tone ?? T.accent,
              onTap: () => onChanged(option.$1),
            ),
          ),
      ],
    ),
  );
}

class _Seg extends StatelessWidget {
  const _Seg({
    required this.label,
    required this.selected,
    required this.compact,
    required this.tone,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool compact;
  final Color tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(T.radiusXs),
      child: Container(
        height: compact ? 32 : 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? tone : Colors.transparent,
          borderRadius: BorderRadius.circular(T.radiusXs),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: tone.withValues(alpha: 0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: T.bodyMid.copyWith(
              fontSize: compact ? 12 : 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? T.inkOn(tone) : T.n700,
            ),
          ),
        ),
      ),
    ),
  );
}

/// The 4-segment order progress bar, and the thin profit bar on Home.
class StepBar extends StatelessWidget {
  const StepBar({super.key, required this.step, this.steps = 4});

  final int step;
  final int steps;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 1; i <= steps; i++) ...[
        if (i > 1) const SizedBox(width: 3),
        Expanded(
          child: Container(
            height: 6,
            decoration: BoxDecoration(
              // Each segment carries its own depth, so a finished bar is dark
              // all the way and a new one is barely there.
              color: i <= step ? T.stage(i, steps: steps) : T.n300,
              borderRadius: BorderRadius.circular(T.pill),
            ),
          ),
        ),
      ],
    ],
  );
}

/// Single filled bar — profit over sales.
class RatioBar extends StatelessWidget {
  const RatioBar({super.key, required this.fraction, this.color});

  final double fraction;

  /// Left off, the bar takes the skin's accent.
  final Color? color;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(T.pill),
    child: SizedBox(
      height: 7,
      child: LayoutBuilder(
        builder: (_, c) => Stack(
          children: [
            Container(color: T.n300),
            Container(
              width: c.maxWidth * fraction.clamp(0, 1),
              color: color ?? T.accent,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Labelled form field, 44 px tall, square corners.
class Field extends StatelessWidget {
  const Field({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType,
    this.maxLines = 1,
    this.prefix,
    this.onChanged,
    this.textCapitalization = TextCapitalization.sentences,
    this.focusNode,
    this.shape,
    this.tone,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;
  final int maxLines;
  final String? prefix;
  final ValueChanged<String>? onChanged;
  final TextCapitalization textCapitalization;

  /// Passed in when the caller needs to know whether the field has the
  /// keyboard — a suggestion list below it only belongs there while it does.
  final FocusNode? focusNode;

  /// How what is typed is shaped as it is typed.
  ///
  /// For the two numbers this country writes a particular way: a CNIC takes
  /// its dashes and a mobile number takes its own, while they are being
  /// entered, so a wrong one is plain on the screen rather than discovered
  /// on saving. Given one of these, the number keyboard's own filter steps
  /// aside — the formatter does that job and more.
  final List<TextInputFormatter>? shape;

  /// A colour of its own, for a box that must not be filled in by mistake.
  ///
  /// Two boxes side by side asking for litres — the farm's own and the
  /// other farm's — are one slip apart from each other all day, and the
  /// slip is silent: nothing about the entry looks wrong afterwards, the
  /// litres simply sat under the wrong name. So the second one is not the
  /// same box with a different word over it. It carries its own colour on
  /// its label, its edge and the ground behind it, and the farm sees which
  /// box it is in before it has read anything.
  final Color? tone;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Kicker(label, tone: tone),
      const SizedBox(height: 5),
      TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: keyboardType,
        maxLines: maxLines,
        minLines: maxLines,
        onChanged: onChanged,
        textCapitalization: textCapitalization,
        inputFormatters:
            shape ??
            (keyboardType == TextInputType.number
                ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))]
                : null),
        style: T.body,
        decoration: InputDecoration(
          hintText: hint,
          prefixText: prefix,
          prefixStyle: T.body.copyWith(color: T.n600),
          fillColor: tone == null ? null : T.washOf(tone!).colors.first,
          enabledBorder: tone == null ? null : _tinted(tone!, faint: true),
          border: tone == null ? null : _tinted(tone!, faint: true),
          focusedBorder: tone == null ? null : _tinted(tone!),
        ),
      ),
    ],
  );
}

/// Shown only to somebody who may change something.
///
/// A silent investor sees the farm and not one button that moves it. This
/// is how the pages say so without every one of them learning about roles:
/// wrap the door, and for him there is no door.
class IfCanWrite extends StatelessWidget {
  const IfCanWrite({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      context.watch<Session>().canWrite ? child : const SizedBox.shrink();
}

/// Square-cornered dropdown matching the fields.
class Picker<V> extends StatelessWidget {
  const Picker({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.markOf,
  });

  final String label;
  final V value;
  final List<(V, String)> items;
  final ValueChanged<V> onChanged;

  /// A badge to put against a row, when the rows mean different things.
  ///
  /// The category list uses it to say which headings are earnings, which
  /// are costs, which the farm keeps and which only move cash — so the
  /// answer to "does this change the profit" is on the list rather than
  /// found out afterwards.
  final PickerMark? Function(V value)? markOf;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Kicker(label),
      const SizedBox(height: 5),
      DropdownButtonFormField<V>(
        initialValue: value,
        isExpanded: true,
        style: T.body,
        dropdownColor: T.bg,
        borderRadius: BorderRadius.circular(T.radius),
        icon: const Icon(Icons.expand_more, size: 18),
        // The closed field shows the name on its own. The badge belongs
        // with the choosing; once chosen, the line under the field says the
        // same thing in words and at more length.
        selectedItemBuilder: markOf == null
            ? null
            : (_) => [
                for (final (_, label) in items)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: T.body,
                    ),
                  ),
              ],
        items: [
          for (final (v, label) in items)
            DropdownMenuItem(
              value: v,
              child: Builder(
                builder: (_) {
                  final mark = markOf?.call(v);
                  if (mark == null) {
                    return Text(label, overflow: TextOverflow.ellipsis);
                  }
                  return Row(
                    children: [
                      Icon(mark.icon, size: 16, color: mark.tone),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(label, overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        mark.label,
                        style: T.meta.copyWith(
                          color: mark.tone,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    ],
  );
}

/// The badge beside one row of a [Picker].
class PickerMark {
  const PickerMark({
    required this.icon,
    required this.label,
    required this.tone,
  });

  final IconData icon;
  final String label;
  final Color tone;
}

/// Section heading above a list.
/// A setting you turn on or off, with room to say what it does.
///
/// [why] is shown when the row cannot be used — a switch that is greyed out
/// with no explanation is just a broken control.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.note,
    this.why,
    this.enabled = true,
  });

  final String title;
  final String? note;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? why;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final live = enabled && onChanged != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Opacity(
          opacity: live ? 1 : 0.45,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: T.cardTitle),
                    if (note != null)
                      Text(note!, style: T.meta.copyWith(fontSize: 11.5)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Switch(
                value: value,
                onChanged: live ? onChanged : null,
                activeThumbColor: Colors.white,
                activeTrackColor: T.moneyIn,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: T.n300,
                trackOutlineColor: const WidgetStatePropertyAll(
                  Colors.transparent,
                ),
              ),
            ],
          ),
        ),
        if (!live && why != null) ...[
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: T.moneyDueWash,
              borderRadius: BorderRadius.circular(T.radiusXs),
            ),
            child: Text(
              why!,
              style: T.meta.copyWith(color: T.moneyDue, fontSize: 11.5),
            ),
          ),
        ],
      ],
    );
  }
}

/// Who handled the money — picked from the farm's own people rather than
/// typed out every time.
///
/// The names come from `settings/farm`, which the master's app keeps in step
/// as co-founders are added and removed, and which every role can read — so a
/// rider's phone offers the same list without being able to see the users
/// collection. Somebody not on it can still be typed in: money is sometimes
/// handed to a labourer or a neighbour, and the entry has to be able to say so.
/// Whether a name is one the app put in front of somebody, or one typed
/// out by hand.
///
/// It decides whether the field shows a chosen chip or opens a box to type
/// in. The farm's own account belongs on the offered side as much as any of
/// the names: left off it, choosing the farm marked "Someone else" and
/// opened a box over a choice that had just been made.
bool isOfferedName(String chosen, List<FarmPerson> people) =>
    chosen == farmAccountName || people.any((p) => p.name == chosen);

class WhoField extends StatefulWidget {
  const WhoField({
    super.key,
    required this.label,
    required this.controller,
    required this.hint,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;

  @override
  State<WhoField> createState() => _WhoFieldState();
}

class _WhoFieldState extends State<WhoField> {
  /// Open only when somebody has said this was not them.
  ///
  /// Shut by default, because nine times in ten the person holding the phone
  /// is the person who handled the money, and a row of names to pick from
  /// every single time is four taps a day spent confirming what the app
  /// already knew.
  bool _open = false;

  /// True once "Someone else" has been chosen, or a name was typed that is not
  /// on the list.
  bool _typing = false;

  /// Whoever is signed in, filled in the moment the field is built.
  void _defaultToMe() {
    if (widget.controller.text.trim().isNotEmpty) return;
    final me = context.read<Session>().actor.name;
    if (me.isEmpty) return;
    // Straight onto the controller rather than through setState: this runs
    // during build, and the form only needs to know the value is there.
    widget.controller.text = me;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onChanged?.call(me);
    });
  }

  void _pick(String name) {
    widget.controller.text = name;
    setState(() {
      _typing = false;
      _open = false;
    });
    widget.onChanged?.call(name);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    _defaultToMe();

    // The farm's people, and failing that the one person who is certainly
    // here — whoever is holding the phone.
    //
    // The list is published by the master's app, so on a co-founder's phone it
    // can be empty for a while, and this used to fall back to a bare box to
    // type a name into. That is the one thing worth avoiding: a name typed out
    // by hand is a name that gets spelled two ways by the second month, and
    // then no total under it ever adds up again.
    final me = session.actor;
    final published = session.settings.founders;
    final people = published.isNotEmpty
        ? published
        : [FarmPerson(uid: me.uid, name: me.name)];

    final chosen = widget.controller.text.trim();
    // The farm's own account is on the list as much as any of the names
    // is. Left out of this, choosing it marked "Someone else" and opened a
    // box to type a name into, over a choice that had just been made.
    final onList = isOfferedName(chosen, people);

    // At rest: the name that is already in, and a way to say it was not them.
    if (!_open && chosen.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Kicker(widget.label),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(11, 9, 6, 9),
            decoration: BoxDecoration(
              color: T.doneWash,
              borderRadius: BorderRadius.circular(T.radiusXs),
            ),
            child: Row(
              children: [
                Icon(
                  chosen == farmAccountName
                      ? Icons.account_balance_outlined
                      : Icons.person_outline,
                  size: 17,
                  color: T.done,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    chosen,
                    style: T.bodyMid.copyWith(color: T.done),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GhostButton(
                  label: 'Change',
                  compact: true,
                  onPressed: () => setState(() => _open = true),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Kicker(widget.label),
        const SizedBox(height: 6),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            // The farm itself, first, because it is where money goes when
            // it goes nowhere in particular — the box, or the bank. Drawn
            // apart from the names, since it is not one of them.
            _WhoChip(
              label: farmAccountName,
              icon: Icons.account_balance_outlined,
              selected: !_typing && chosen == farmAccountName,
              onTap: () => _pick(farmAccountName),
            ),
            for (final person in people)
              _WhoChip(
                label: person.name,
                selected: !_typing && person.name == chosen,
                onTap: () => _pick(person.name),
              ),
            _WhoChip(
              label: 'Someone else',
              selected: _typing || (chosen.isNotEmpty && !onList),
              onTap: () => setState(() => _typing = true),
            ),
          ],
        ),
        if (_typing || (chosen.isNotEmpty && !onList)) ...[
          const SizedBox(height: 8),
          TextField(
            controller: widget.controller,
            autofocus: _typing,
            textCapitalization: TextCapitalization.words,
            style: T.body,
            decoration: InputDecoration(hintText: widget.hint),
            onChanged: (v) {
              setState(() {});
              widget.onChanged?.call(v);
            },
          ),
        ],
      ],
    );
  }
}

class _WhoChip extends StatelessWidget {
  const _WhoChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Set on the farm's own account, which is not a person.
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(T.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? T.fill : T.surface,
          borderRadius: BorderRadius.circular(T.pill),
          border: Border.all(color: selected ? T.fill : T.n300, width: 1.3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: selected ? T.onFill : T.n700),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: T.bodyMid.copyWith(
                fontSize: 13,
                color: selected ? T.onFill : T.n700,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The line drawn through a running list where one period of trading ended.
///
/// The books are read as one continuous account, newest at the top, so this is
/// what tells you where September stopped and October began — and what
/// September came to. Everything above the line belongs to the period after
/// it; everything below belongs to the period it names.
class PeriodDivider extends StatelessWidget {
  const PeriodDivider({
    super.key,
    required this.label,
    required this.state,
    this.note,
    this.tone,
  });

  /// What the period is called: "September 2026", "1–14 Sep 2026".
  final String label;

  /// "closed here", "open now", "waiting on the co-founders".
  final String state;

  /// What it came to, when it came to anything.
  final String? note;

  final Color? tone;

  @override
  Widget build(BuildContext context) {
    final colour = tone ?? T.accent700;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Divider(color: colour.withValues(alpha: 0.35))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colour.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(T.pill),
                    border: Border.all(color: colour.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: T.bodyMid.copyWith(
                          color: colour,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        state,
                        style: T.meta.copyWith(color: colour, fontSize: 10.5),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(child: Divider(color: colour.withValues(alpha: 0.35))),
            ],
          ),
          if (note != null) ...[
            const SizedBox(height: 6),
            Text(note!, style: T.meta, textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Expanded(child: Text(text, style: T.cardTitle)),
        ?trailing,
      ],
    ),
  );
}

/// Quiet placeholder for an empty list.
class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Text(text, style: T.meta),
  );
}

/// Dark bar above the tab bar, 2.4 s.
void toast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 2400),
        margin: const EdgeInsetsDirectional.fromSTEB(T.pad, 0, T.pad, 8),
      ),
    );
}

/// What the person settling an entry said happened to the money.
class Settlement {
  const Settlement({required this.payVia, required this.handledBy});

  /// Null when nothing was collected — the entry stays owed.
  final PayVia? payVia;
  final String handledBy;

  bool get collected => payVia != null;
}

/// Asks how the money moved and who handled it, before settling an entry.
///
/// Returns null if the sheet is dismissed, so the caller can leave the entry
/// alone rather than settling it on a guess. With [allowUnpaid] the sheet also
/// offers "nothing taken", which is how a delivery made on trust is recorded.
Future<Settlement?> askSettlement(
  BuildContext context, {
  required bool incoming,
  required String party,
  required num amount,
  bool allowUnpaid = false,
}) {
  var via = PayVia.cash;
  final who = TextEditingController();
  // Money that moved without a name against it is money nobody can be asked
  // about later, so the sheet will not close until there is one.
  var named = false;

  return showModalBottomSheet<Settlement>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        left: T.pad,
        right: T.pad,
        top: T.pad,
        bottom: MediaQuery.of(sheetContext).viewInsets.bottom + T.pad,
      ),
      child: StatefulBuilder(
        builder: (context, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              incoming ? 'Money received' : 'Money paid',
              style: T.screenTitle,
            ),
            const SizedBox(height: 4),
            Text('$party · ${rs(amount)}', style: T.meta),
            const SizedBox(height: T.pad),
            const Kicker('How'),
            const SizedBox(height: 6),
            Segmented<PayVia>(
              value: via,
              compact: true,
              options: [for (final v in PayVia.values) (v, v.label)],
              onChanged: (v) => setSheetState(() => via = v),
            ),
            const SizedBox(height: T.gap),
            WhoField(
              label: incoming ? 'Received by' : 'Paid by',
              controller: who,
              hint: incoming ? 'Who took the money' : 'Who handed it over',
              onChanged: (v) =>
                  setSheetState(() => named = v.trim().isNotEmpty),
            ),
            const SizedBox(height: 6),
            Text(
              named
                  ? ' '
                  : incoming
                  ? 'Who took the money? Needed before this can be saved.'
                  : 'Who handed it over? Needed before this can be saved.',
              style: T.meta.copyWith(color: named ? T.n600 : T.alert),
            ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Save',
              onPressed: named
                  ? () => Navigator.pop(
                      sheetContext,
                      Settlement(payVia: via, handledBy: who.text.trim()),
                    )
                  : null,
            ),
            if (allowUnpaid) ...[
              const SizedBox(height: 10),
              GhostButton(
                label: 'Nothing taken — they still owe it',
                onPressed: named
                    ? () => Navigator.pop(
                        sheetContext,
                        Settlement(payVia: null, handledBy: who.text.trim()),
                      )
                    : null,
              ),
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  ).whenComplete(who.dispose);
}

/// Square-cornered confirm dialog; returns true only on the primary action.
/// Ask for one figure and nothing else.
///
/// For the small over-the-counter moments — somebody hands cash in against a
/// loan — where opening a whole form to take one number would be the wrong
/// size of thing.
Future<num?> askForMoney(
  BuildContext context, {
  required String title,
  String hint = '',
  String? note,

  /// What the box starts with. For correcting a figure rather than adding
  /// one: the person should be able to see what it is now before they change
  /// it, and change one digit rather than retype the lot.
  num? starting,
}) async {
  final field = TextEditingController(
    text: starting == null ? '' : '${starting.round()}',
  );
  final said = await showDialog<num>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: T.surface,
      title: Text(title, style: T.cardTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: field,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(hintText: hint),
            style: T.body,
          ),
          if (note != null) ...[
            const SizedBox(height: 10),
            Text(note, style: T.meta),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text('Cancel', style: T.bodyMid),
        ),
        TextButton(
          onPressed: () =>
              Navigator.pop(ctx, num.tryParse(field.text.trim()) ?? 0),
          child: Text('Save', style: T.bodyMid.copyWith(color: T.accent700)),
        ),
      ],
    ),
  );
  field.dispose();
  return said;
}

/// A few words, when a figure is not what is wanted.
///
/// Written for the one case where somebody says he did not get money that
/// another man says he handed over. What he types is kept on the record and
/// both of them can read it, which is the only thing that makes a refusal
/// worth more than a shrug.
Future<String?> askForWords(
  BuildContext context, {
  required String title,
  String hint = '',
  String? note,
}) async {
  final field = TextEditingController();
  final said = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: T.surface,
      title: Text(title, style: T.cardTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: field,
            autofocus: true,
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(hintText: hint),
            style: T.body,
          ),
          if (note != null) ...[
            const SizedBox(height: 10),
            Text(note, style: T.meta),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text('Cancel', style: T.bodyMid),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, field.text.trim()),
          child: Text('Save', style: T.bodyMid.copyWith(color: T.accent700)),
        ),
      ],
    ),
  );
  field.dispose();
  return said;
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  String confirmLabel = 'Confirm',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: T.screenTitle),
      content: Text(body, style: T.body),
      actionsPadding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 12),
      actions: [
        GhostButton(
          label: 'Cancel',
          onPressed: () => Navigator.pop(ctx, false),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 150,
          child: PrimaryButton(
            label: confirmLabel,
            height: T.tap,
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// The edge of a field that carries a colour of its own. See [Field.tone].
OutlineInputBorder _tinted(Color c, {bool faint = false}) => OutlineInputBorder(
  borderRadius: const BorderRadius.all(Radius.circular(T.radiusSm)),
  borderSide: BorderSide(
    color: faint ? c.withValues(alpha: 0.45) : c,
    width: faint ? T.hairline : T.hairline * 2,
  ),
);

/// A chip you press to narrow what is on a page.
///
/// Lives here rather than on the accounts page it started on, because the
/// other farm's account is read by the same people in the same sitting.
/// The farm asked for the two pages to look alike and gave the reason
/// itself: a team that has learned one layout has not learned two, and a
/// second layout is a second thing to be told wrong about.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.tone,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color tone;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(T.pill),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 36,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(
          color: selected ? tone : T.surface,
          borderRadius: BorderRadius.circular(T.pill),
          border: Border.all(color: selected ? tone : T.n300, width: 1.3),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: tone.withValues(alpha: 0.32),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: T.bodyMid.copyWith(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? T.inkOn(tone) : T.n700,
          ),
        ),
      ),
    ),
  );
}
