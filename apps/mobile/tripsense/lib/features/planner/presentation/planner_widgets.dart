import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/color_tiles.dart';
import '../../../core/ui/destination_cover.dart';
import '../../../core/ui/failure_message.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/planner.dart';
import 'planner_controller.dart';

/// Renders the light markdown the assistant uses: `**bold**`, `*italic*`, `#`
/// headings and `-`/`*` bullets. Anything else shows as plain text.
class AssistantText extends StatelessWidget {
  const AssistantText(this.text, {super.key});

  final String text;

  /// Group 1 is bold, group 2 italic. A lone `*` (as in `2 * 3`) stays text.
  static final _emphasis = RegExp(
    r'\*\*(.+?)\*\*|(?<![*\w])\*(?![*\s])([^*]+?)(?<!\s)\*(?![*\w])',
  );
  static final _dayTitle = RegExp(
    r'^[^\p{L}]*(ngày|day)\s*\d+\b',
    caseSensitive: false,
    unicode: true,
  );
  static final _link = RegExp(r'\[([^\]]+)\]\(([^)]*)\)');

  /// Markdown links are not tappable here: keep the label only, so the AI's
  /// `[Place](#place:Place)` references never leak raw syntax into the chat.
  static String _stripLinks(String line) =>
      line.replaceAllMapped(_link, (m) => m.group(1)!);

  List<InlineSpan> _inline(String raw, TextStyle? base) {
    final line = _stripLinks(raw);
    final spans = <InlineSpan>[];
    var last = 0;
    for (final m in _emphasis.allMatches(line)) {
      if (m.start > last) {
        spans.add(TextSpan(text: line.substring(last, m.start)));
      }
      final bold = m.group(1);
      spans.add(
        TextSpan(
          text: bold ?? m.group(2),
          style: bold != null
              ? const TextStyle(fontWeight: FontWeight.w700)
              : const TextStyle(fontStyle: FontStyle.italic),
        ),
      );
      last = m.end;
    }
    if (last < line.length) spans.add(TextSpan(text: line.substring(last)));
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.textTheme.bodyMedium?.copyWith(height: 1.45);
    final children = <Widget>[];
    for (final raw in text.split('\n')) {
      final line = raw.trimRight();
      if (line.trim().isEmpty || line.trim() == '---') {
        children.add(const SizedBox(height: AppSpacing.sm));
        continue;
      }
      final heading = RegExp(r'^#{1,6}\s+(.*)$').firstMatch(line.trim());
      final bullet = RegExp(r'^\s*[-*•]\s+(.*)$').firstMatch(line);
      final plain = (heading?.group(1) ?? line.trim()).replaceAll('*', '');
      if (bullet == null && _dayTitle.hasMatch(plain)) {
        children.add(_DayHeading(plain));
      } else if (heading != null) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              heading.group(1)!.replaceAll('**', ''),
              style: base?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        );
      } else if (bullet != null) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    '•',
                    style: base?.copyWith(
                      color: context.colors.primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: _inline(bullet.group(1)!, base)),
                    style: base,
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        children.add(
          Text.rich(TextSpan(children: _inline(line, base)), style: base),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }
}

/// A reply that repeats its plan day by day opens with the introduction only.
class _Reply extends StatefulWidget {
  const _Reply(this.text, {required this.collapsible});

  final String text;
  final bool collapsible;

  @override
  State<_Reply> createState() => _ReplyState();
}

class _ReplyState extends State<_Reply> {
  bool _open = false;

  /// Everything before the first "Day N" line; null when there is none.
  String? get _intro {
    final lines = widget.text.split('\n');
    final first = lines.indexWhere(
      (line) => AssistantText._dayTitle.hasMatch(
        line.replaceAll(RegExp(r'[#*]'), '').trim(),
      ),
    );
    if (first <= 0) return null;
    final intro = lines.take(first).join('\n').trim();
    return intro.isEmpty ? null : intro;
  }

  @override
  Widget build(BuildContext context) {
    final intro = widget.collapsible ? _intro : null;
    if (intro == null) return AssistantText(widget.text);
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AssistantText(_open ? widget.text : intro),
        TextButton.icon(
          key: const Key('reply-toggle'),
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          icon: Icon(_open ? AppIcons.caretUp : AppIcons.caretDown, size: 16),
          label: Text(_open ? l10n.plannerReplyLess : l10n.plannerReplyMore),
          onPressed: () => setState(() => _open = !_open),
        ),
      ],
    );
  }
}

class _DayHeading extends StatelessWidget {
  const _DayHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: AppSpacing.sm, bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.accent,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Row(
        children: [
          Icon(AppIcons.calendarCheckFill, size: 18, color: colors.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

class PlannerBubble extends StatelessWidget {
  const PlannerBubble({
    super.key,
    required this.message,
    required this.toolName,
    required this.onRetry,
  });

  final PlannerMessage message;
  final String? toolName;
  final VoidCallback onRetry;

  String _toolLabel(AppLocalizations l10n) => switch (toolName) {
    'searchPlaces' ||
    'prepareTripCandidates' ||
    'recommendPlaces' => l10n.plannerToolSearch,
    'updateTripPlanningBrief' => l10n.plannerToolBrief,
    'createTripProposal' ||
    'getTripDraft' ||
    'reviseTripDraft' => l10n.plannerToolProposal,
    'getWeather' => l10n.plannerToolWeather,
    null => l10n.plannerThinking,
    _ => l10n.plannerToolGeneric,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isUser = message.role == PlannerRole.user;
    final waiting = message.streaming && message.text.isEmpty;

    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.86,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: isUser ? colors.primary : colors.card,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(AppRadius.card),
          topRight: const Radius.circular(AppRadius.card),
          bottomLeft: Radius.circular(isUser ? AppRadius.card : 6),
          bottomRight: Radius.circular(isUser ? 6 : AppRadius.card),
        ),
        border: isUser ? null : Border.all(color: colors.border),
      ),
      child: isUser
          ? Text(
              message.text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.primaryForeground,
                height: 1.4,
              ),
            )
          : waiting
          ? _Working(label: _toolLabel(l10n))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (message.text.isNotEmpty)
                  _Reply(
                    message.text,
                    // The card below already shows the days.
                    collapsible:
                        !message.streaming && message.proposals.isNotEmpty,
                  ),
                if (message.streaming && toolName != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: _Working(label: _toolLabel(l10n)),
                  ),
              ],
            ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: isUser
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (isUser || message.text.isNotEmpty || message.streaming) bubble,
          for (final proposal in message.proposals)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: ProposalCard(proposal: proposal),
            ),
          if (message.failed)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    AppIcons.warningCircle,
                    size: 16,
                    color: colors.destructive,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.plannerReplyFailed,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: colors.destructive),
                  ),
                  TextButton(
                    key: const Key('planner-retry'),
                    onPressed: onRetry,
                    child: Text(l10n.plannerRetry),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Working extends StatelessWidget {
  const _Working({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: colors.mutedForeground,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          '$label…',
          key: const Key('planner-working'),
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: colors.mutedForeground),
        ),
      ],
    );
  }
}

/// A drafted itinerary with the action to turn it into (or add it to) a trip.
/// Asks for a start date when there is no trip yet, saves the proposal and says
/// how it went. False when nothing was saved.
Future<bool> applyProposal(
  BuildContext context,
  WidgetRef ref,
  TripProposal proposal, {
  List<String>? selectedItemKeys,
  required VoidCallback onStart,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final controller = ref.read(plannerControllerProvider.notifier);
  final linked = ref.read(plannerControllerProvider).tripId != null;
  final replacing = proposal.changedDays.isNotEmpty;
  DateTime? start;
  if (replacing) {
    final days = proposal.changedDays.map(l10n.tripDayLabel).join(', ');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.plannerSaveChanges),
        content: Text(l10n.plannerReplaceBody(days)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('replace-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.plannerSaveChanges),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return false;
  } else if (!linked) {
    final now = DateTime.now();
    start = await showDatePicker(
      context: context,
      helpText: l10n.plannerPickStart,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (start == null || !context.mounted) return false;
  }
  onStart();
  try {
    await controller.apply(
      proposal,
      startDate: start,
      selectedItemKeys: selectedItemKeys,
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          replacing
              ? l10n.plannerSaved
              : linked
              ? l10n.plannerAdded
              : l10n.plannerCreated,
        ),
      ),
    );
    return true;
  } on Object catch (error) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          error is AppFailure ? failureMessage(l10n, error) : l10n.errUnknown,
        ),
      ),
    );
    return false;
  }
}

class ProposalCard extends ConsumerStatefulWidget {
  const ProposalCard({super.key, required this.proposal});

  final TripProposal proposal;

  @override
  ConsumerState<ProposalCard> createState() => _ProposalCardState();
}

class _ProposalCardState extends ConsumerState<ProposalCard> {
  bool _busy = false;
  bool _expanded = false;

  Future<void> _apply() async {
    final done = await applyProposal(
      context,
      ref,
      widget.proposal,
      onStart: () => setState(() => _busy = true),
    );
    if (!done && mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final p = widget.proposal;
    final applied = p.status != ProposalStatus.pending;
    final linked = ref.watch(
      plannerControllerProvider.select((s) => s.tripId != null),
    );

    return Container(
      key: Key('proposal-${p.id}'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: colors.border.withValues(alpha: 0.6)),
        boxShadow: AppShadows.soft,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DestinationCover(
            destination: p.destination,
            height: 170,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    p.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      GlassChip(AppIcons.mapPinFill, p.destination),
                      GlassChip(
                        AppIcons.calendarDots,
                        l10n.plannerProposalMeta(
                          p.durationDays,
                          p.activityCount,
                        ),
                      ),
                      if (p.estimatedBudget != null)
                        GlassChip(
                          AppIcons.wallet,
                          _groupDigits(p.estimatedBudget!),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (p.summary != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                0,
              ),
              child: Text(
                p.summary!,
                maxLines: _expanded ? null : 2,
                overflow: _expanded ? null : TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          if (_expanded)
            for (final day in p.days) _DayBlock(day: day)
          else
            _DayStrip(days: p.days),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: Key('proposal-toggle-${p.id}'),
                    onPressed: () => setState(() => _expanded = !_expanded),
                    icon: Icon(
                      _expanded ? AppIcons.caretUp : AppIcons.caretDown,
                    ),
                    label: Text(
                      _expanded
                          ? MaterialLocalizations.of(context).closeButtonLabel
                          : l10n.plannerProposalDetails,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (applied && p.appliedTripId != null)
                  SizedBox(
                    child: FilledButton.tonalIcon(
                      key: Key('proposal-open-${p.id}'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44),
                      ),
                      onPressed: () =>
                          context.push(Routes.trip(p.appliedTripId!)),
                      icon: const Icon(AppIcons.checkCircle),
                      label: Text(l10n.plannerOpenTrip),
                    ),
                  )
                else
                  SizedBox(
                    child: FilledButton(
                      key: Key('proposal-apply-${p.id}'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44),
                      ),
                      onPressed: _busy ? null : _apply,
                      child: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              p.changedDays.isNotEmpty
                                  ? l10n.plannerSaveChanges
                                  : linked
                                  ? l10n.plannerProposalAdd
                                  : l10n.plannerProposalCreate,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

IconData activityIcon(String? category) => switch (category) {
  'FOOD' => AppIcons.forkKnife,
  'CAFE' => AppIcons.coffee,
  'STAY' => AppIcons.buildings,
  'BEACH' => AppIcons.umbrella,
  'ATTRACTION' => AppIcons.camera,
  _ => AppIcons.ticket,
};

Color activityColor(String? category) => switch (category) {
  'FOOD' => AppTileColors.rose,
  'CAFE' => AppTileColors.brown,
  'STAY' => AppTileColors.teal,
  'BEACH' => AppTileColors.teal,
  'ATTRACTION' => AppTileColors.green,
  _ => AppTileColors.orange,
};

/// The plan at a glance: one tile per day showing what kind of stops it has.
class _DayStrip extends StatelessWidget {
  const _DayStrip({required this.days});

  final List<ProposalDay> days;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final day in days)
            Container(
              width: 112,
              margin: const EdgeInsets.only(right: AppSpacing.sm),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.secondary,
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.tripDayLabel(day.dayNumber),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 5,
                    runSpacing: 6,
                    children: [
                      for (final a in day.activities.take(6))
                        Icon(
                          activityIcon(a.category),
                          size: 18,
                          color: activityColor(a.category),
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DayBlock extends StatelessWidget {
  const _DayBlock({required this.day});

  final ProposalDay day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colors.accent,
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: Text(
              l10n.plannerDayTitle(day.dayNumber, day.theme),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final (i, a) in day.activities.indexed)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      IconBadge(
                        activityIcon(a.category),
                        activityColor(a.category),
                        size: 36,
                      ),
                      if (i < day.activities.length - 1)
                        Expanded(
                          child: Container(width: 2, color: colors.border),
                        ),
                    ],
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.title,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (a.timeSlot != null || a.estimatedCost != null)
                            Text(
                              [?a.timeSlot, ?a.estimatedCost].join(' · '),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.mutedForeground,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// "3000000 VNĐ" -> "3.000.000 VNĐ" (digit runs of 4+ only).
String _groupDigits(String text) => text.replaceAllMapped(
  RegExp(r'\d{4,}'),
  (m) =>
      m.group(0)!.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.'),
);
