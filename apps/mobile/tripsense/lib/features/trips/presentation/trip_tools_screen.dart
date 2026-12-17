import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/network/uuid.dart';
import '../../../core/ui/app_chip.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_tabs.dart';
import '../../../core/ui/app_tiles.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/snack.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../collections/presentation/collections_controller.dart'
    show signedInUserIdProvider;
import '../domain/trips.dart';
import 'trips_controller.dart';

/// Device-local storage for the planning helpers (same as the web, which keeps
/// them in localStorage): one JSON string per account, trip and tool.
class TripToolsStorage {
  const TripToolsStorage({this.userId});

  /// Two people can share a phone and a trip; their lists stay apart.
  final String? userId;

  String _scoped(String key) => userId == null ? key : '$key:u:$userId';

  Future<Object?> read(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      var raw = prefs.getString(_scoped(key));
      if (raw == null && userId != null) {
        // Saved before keys had an account: it moves to whoever opens it first.
        raw = prefs.getString(key);
        if (raw != null) {
          await prefs.setString(_scoped(key), raw);
          await prefs.remove(key);
        }
      }
      return raw == null ? null : jsonDecode(raw);
    } on Object {
      return null;
    }
  }

  Future<void> write(String key, Object value) async {
    try {
      await (await SharedPreferences.getInstance()).setString(
        _scoped(key),
        jsonEncode(value),
      );
    } on Object {
      // Kept in memory for this session only.
    }
  }
}

final tripToolsStorageProvider = Provider<TripToolsStorage>(
  (ref) => TripToolsStorage(userId: ref.watch(signedInUserIdProvider)),
);

/// Checklist, activity ideas, reminders and safety information for one trip.
class TripToolsScreen extends StatelessWidget {
  const TripToolsScreen({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          leading: linkBack(context),
          title: Text(l10n.toolsTitle),
          bottom: AppTabBar(
            tabs: [
              AppTab(l10n.toolsChecklist),
              AppTab(l10n.toolsIdeas),
              AppTab(l10n.toolsReminders),
              AppTab(l10n.toolsSafety),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ChecklistTab(tripId: tripId),
            _IdeasTab(tripId: tripId),
            _RemindersTab(tripId: tripId),
            const _SafetyTab(),
          ],
        ),
      ),
    );
  }
}

// ----------------------------------------------------------------- Checklist

enum _Category { documents, clothing, medical, todo }

class _CheckItem {
  _CheckItem(this.id, this.text, this.category, [this.done = false]);

  final String id;
  final String text;
  final _Category category;
  bool done;

  Map<String, Object> toJson() => {
    'id': id,
    'text': text,
    'category': category.name,
    'done': done,
  };

  static _CheckItem? fromJson(Object? json) {
    if (json is! Map) return null;
    final category = _Category.values.firstWhere(
      (c) => c.name == json['category'],
      orElse: () => _Category.todo,
    );
    return _CheckItem(
      '${json['id']}',
      '${json['text']}',
      category,
      json['done'] == true,
    );
  }
}

class _ChecklistTab extends ConsumerStatefulWidget {
  const _ChecklistTab({required this.tripId});

  final String tripId;

  @override
  ConsumerState<_ChecklistTab> createState() => _ChecklistTabState();
}

class _ChecklistTabState extends ConsumerState<_ChecklistTab> {
  List<_CheckItem>? _items;
  final _input = TextEditingController();
  _Category _category = _Category.todo;

  String get _key => 'tripsense:checklist:${widget.tripId}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  List<_CheckItem> _presets(AppLocalizations l10n) => [
    _CheckItem('p1', l10n.checklistPreset1, _Category.documents),
    _CheckItem('p2', l10n.checklistPreset2, _Category.documents),
    _CheckItem('p3', l10n.checklistPreset3, _Category.documents),
    _CheckItem('p4', l10n.checklistPreset4, _Category.clothing),
    _CheckItem('p5', l10n.checklistPreset5, _Category.clothing),
    _CheckItem('p6', l10n.checklistPreset6, _Category.medical),
    _CheckItem('p7', l10n.checklistPreset7, _Category.medical),
    _CheckItem('p8', l10n.checklistPreset8, _Category.todo),
    _CheckItem('p9', l10n.checklistPreset9, _Category.todo),
    _CheckItem('p10', l10n.checklistPreset10, _Category.todo),
  ];

  Future<void> _load() async {
    final stored = await ref.read(tripToolsStorageProvider).read(_key);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final items = stored is List
        ? [for (final j in stored) ?_CheckItem.fromJson(j)]
        : _presets(l10n);
    setState(() => _items = items);
    if (stored is! List) await _save();
  }

  Future<void> _save() => ref.read(tripToolsStorageProvider).write(_key, [
    for (final i in _items!) i.toJson(),
  ]);

  void _add() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    setState(() => _items!.add(_CheckItem(newUuid(), text, _category)));
    _input.clear();
    _save();
  }

  String _label(AppLocalizations l10n, _Category c) => switch (c) {
    _Category.documents => l10n.checklistDocuments,
    _Category.clothing => l10n.checklistClothing,
    _Category.medical => l10n.checklistMedical,
    _Category.todo => l10n.checklistTodo,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final items = _items;
    if (items == null) return const LoadingView();
    final done = items.where((i) => i.done).length;

    return ListView(
      // The last control must clear the system navigation bar.
      padding:
          const EdgeInsets.all(AppSpacing.page) +
          EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      children: [
        Text(
          l10n.checklistProgress(done, items.length),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: LinearProgressIndicator(
            minHeight: 8,
            value: items.isEmpty ? 0 : done / items.length,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final category in _Category.values)
          if (items.any((i) => i.category == category)) ...[
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Text(
                _label(l10n, category),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: context.colors.mutedForeground,
                ),
              ),
            ),
            for (final item in items.where((i) => i.category == category))
              Dismissible(
                key: ValueKey(item.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: AppSpacing.lg),
                  color: theme.colorScheme.error,
                  child: const Icon(AppIcons.trash, color: Colors.white),
                ),
                onDismissed: (_) {
                  final at = items.indexOf(item);
                  setState(() => items.removeAt(at));
                  _save();
                  // A swipe is easy to make by accident.
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        persist: false,
                        content: Text(l10n.checklistRemoved(item.text)),
                        action: SnackBarAction(
                          label: l10n.commonUndo,
                          onPressed: () {
                            if (!mounted || items.contains(item)) return;
                            setState(
                              () =>
                                  items.insert(at.clamp(0, items.length), item),
                            );
                            _save();
                          },
                        ),
                      ),
                    );
                },
                child: AppCheckTile(
                  key: Key('check-${item.id}'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: item.done,
                  title: Text(
                    item.text,
                    style: TextStyle(
                      decoration: item.done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  onChanged: (v) {
                    setState(() => item.done = v ?? false);
                    _save();
                  },
                ),
              ),
          ],
        const SizedBox(height: AppSpacing.xl),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final c in _Category.values)
              AppChip(
                label: Text(_label(l10n, c)),
                selected: _category == c,
                onSelected: (_) => setState(() => _category = c),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          key: const Key('checklist-input'),
          controller: _input,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _add(),
          decoration: InputDecoration(
            hintText: l10n.checklistAdd,
            suffixIcon: IconButton(
              key: const Key('checklist-add'),
              icon: const Icon(AppIcons.plusCircleFill),
              onPressed: _add,
            ),
          ),
        ),
      ],
    );
  }
}

// --------------------------------------------------------------------- Ideas

class _Idea {
  _Idea(this.id, this.title, [this.votes = 0, this.myVote = 0]);

  final String id;
  final String title;
  int votes;

  /// -1, 0 or 1.
  int myVote;

  Map<String, Object> toJson() => {
    'id': id,
    'title': title,
    'votes': votes,
    'myVote': myVote,
  };

  static _Idea? fromJson(Object? json) => json is Map
      ? _Idea(
          '${json['id']}',
          '${json['title']}',
          (json['votes'] as num?)?.toInt() ?? 0,
          (json['myVote'] as num?)?.toInt() ?? 0,
        )
      : null;
}

class _IdeasTab extends ConsumerStatefulWidget {
  const _IdeasTab({required this.tripId});

  final String tripId;

  @override
  ConsumerState<_IdeasTab> createState() => _IdeasTabState();
}

class _IdeasTabState extends ConsumerState<_IdeasTab> {
  List<_Idea>? _ideas;
  final _input = TextEditingController();

  String get _key => 'tripsense:poll:${widget.tripId}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final stored = await ref.read(tripToolsStorageProvider).read(_key);
    if (!mounted) return;
    setState(
      () => _ideas = stored is List
          ? [for (final j in stored) ?_Idea.fromJson(j)]
          : [],
    );
  }

  Future<void> _save() => ref.read(tripToolsStorageProvider).write(_key, [
    for (final i in _ideas!) i.toJson(),
  ]);

  void _vote(_Idea idea, int direction) {
    setState(() {
      final next = idea.myVote == direction ? 0 : direction;
      idea.votes += next - idea.myVote;
      idea.myVote = next;
      _ideas!.sort((a, b) => b.votes.compareTo(a.votes));
    });
    _save();
  }

  void _add() {
    final title = _input.text.trim();
    if (title.isEmpty) return;
    setState(() => _ideas!.add(_Idea(newUuid(), title)));
    _input.clear();
    _save();
  }

  Future<void> _pin(_Idea idea) async {
    final l10n = AppLocalizations.of(context);
    final itinerary = await ref.read(
      itineraryControllerProvider(widget.tripId).future,
    );
    if (!mounted || itinerary.days.isEmpty) return;
    final day = await showModalBottomSheet<ItineraryDay>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final d in itinerary.days)
              AppListTile(
                key: Key('pin-day-${d.dayNumber}'),
                leading: CircleAvatar(child: Text('${d.dayNumber}')),
                title: Text(l10n.tripDetailDay(d.dayNumber)),
                onTap: () => Navigator.pop(sheetContext, d),
              ),
          ],
        ),
      ),
    );
    if (day == null || !mounted) return;
    try {
      await ref
          .read(itineraryControllerProvider(widget.tripId).notifier)
          .addItem(day.id, NewItineraryItem(title: idea.title));
      if (mounted) showTextSnack(context, l10n.ideasPinned);
    } on Object catch (e) {
      if (mounted) showFailureSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final ideas = _ideas;
    if (ideas == null) return const LoadingView();
    final colors = context.colors;

    return ListView(
      // The last control must clear the system navigation bar.
      padding:
          const EdgeInsets.all(AppSpacing.page) +
          EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      children: [
        TextField(
          key: const Key('idea-input'),
          controller: _input,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _add(),
          decoration: InputDecoration(
            hintText: l10n.ideasAdd,
            suffixIcon: IconButton(
              key: const Key('idea-add'),
              icon: const Icon(AppIcons.plusCircleFill),
              onPressed: _add,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (ideas.isEmpty)
          EmptyView(icon: AppIcons.listChecks, message: l10n.ideasEmpty),
        for (final idea in ideas)
          Container(
            key: Key('idea-${idea.id}'),
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              border: Border.all(color: colors.border),
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            child: Row(
              children: [
                Column(
                  children: [
                    IconButton(
                      key: Key('idea-up-${idea.id}'),
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        AppIcons.thumbsUpFill,
                        size: 20,
                        color: idea.myVote == 1 ? colors.emerald : null,
                      ),
                      onPressed: () => _vote(idea, 1),
                    ),
                    Text('${idea.votes}'),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        AppIcons.thumbsDownFill,
                        size: 20,
                        color: idea.myVote == -1 ? colors.destructive : null,
                      ),
                      onPressed: () => _vote(idea, -1),
                    ),
                  ],
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        idea.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      TextButton(
                        key: Key('idea-pin-${idea.id}'),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(44, 44),
                        ),
                        onPressed: () => _pin(idea),
                        child: Text(l10n.ideasPin),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.ideasDelete,
                  icon: const Icon(AppIcons.x),
                  onPressed: () {
                    final at = ideas.indexOf(idea);
                    setState(() => ideas.removeAt(at));
                    _save();
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          persist: false,
                          content: Text(l10n.checklistRemoved(idea.title)),
                          action: SnackBarAction(
                            label: l10n.commonUndo,
                            onPressed: () {
                              if (!mounted || ideas.contains(idea)) return;
                              setState(
                                () => ideas.insert(
                                  at.clamp(0, ideas.length),
                                  idea,
                                ),
                              );
                              _save();
                            },
                          ),
                        ),
                      );
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ----------------------------------------------------------------- Reminders

class _RemindersTab extends ConsumerStatefulWidget {
  const _RemindersTab({required this.tripId});

  final String tripId;

  @override
  ConsumerState<_RemindersTab> createState() => _RemindersTabState();
}

class _RemindersTabState extends ConsumerState<_RemindersTab> {
  Map<String, bool> _settings = {
    'remind1DayBefore': true,
    'remind3DaysBefore': false,
    'remindActivity1HourBefore': true,
  };

  String get _key => 'tripsense:reminders:${widget.tripId}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final stored = await ref.read(tripToolsStorageProvider).read(_key);
    if (!mounted || stored is! Map) return;
    setState(() {
      _settings = {
        for (final entry in _settings.entries)
          entry.key: stored[entry.key] is bool
              ? stored[entry.key] as bool
              : entry.value,
      };
    });
  }

  void _toggle(String key, bool value) {
    setState(() => _settings = {..._settings, key: value});
    ref.read(tripToolsStorageProvider).write(_key, _settings);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      // The last control must clear the system navigation bar.
      padding:
          const EdgeInsets.all(AppSpacing.page) +
          EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      children: [
        Text(
          l10n.remindersIntro,
          style: TextStyle(color: context.colors.mutedForeground),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final (key, label) in [
          ('remind1DayBefore', l10n.reminders1Day),
          ('remind3DaysBefore', l10n.reminders3Days),
          ('remindActivity1HourBefore', l10n.remindersActivity),
        ])
          AppSwitchTile(
            key: Key('reminder-$key'),
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            value: _settings[key] ?? false,
            onChanged: (v) => _toggle(key, v),
          ),
      ],
    );
  }
}

// -------------------------------------------------------------------- Safety

class _SafetyTab extends StatelessWidget {
  const _SafetyTab();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final hotlines = [
      ('113', l10n.safetyPolice, AppIcons.shieldStar, colors.blue),
      ('115', l10n.safetyAmbulance, AppIcons.firstAid, colors.destructive),
      ('114', l10n.safetyFire, AppIcons.fire, colors.amber),
    ];
    final tips = [
      (l10n.safetyTip1Title, l10n.safetyTip1Body),
      (l10n.safetyTip2Title, l10n.safetyTip2Body),
      (l10n.safetyTip3Title, l10n.safetyTip3Body),
    ];
    return ListView(
      // The last control must clear the system navigation bar.
      padding:
          const EdgeInsets.all(AppSpacing.page) +
          EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      children: [
        Text(
          l10n.safetyHotlines,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final (number, label, icon, color) in hotlines)
          AppListTile(
            key: Key('hotline-$number'),
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color),
            ),
            title: Text(label),
            trailing: Text(
              number,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            onTap: () => launchUrl(Uri(scheme: 'tel', path: number)),
          ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          l10n.safetyTips,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final (title, body) in tips)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(body),
              ],
            ),
          ),
      ],
    );
  }
}
