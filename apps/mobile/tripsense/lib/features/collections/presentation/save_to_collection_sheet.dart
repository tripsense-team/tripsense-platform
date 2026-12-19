import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/failure_message.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../places/domain/place.dart';
import '../domain/collections.dart';
import 'collections_controller.dart';

Future<void> showSaveToCollectionSheet(BuildContext context, Place place) =>
    showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SaveToCollectionSheet(place: place),
    );

String _message(AppLocalizations l10n, Object error) => failureMessage(
  l10n,
  error is AppFailure ? error : const AppFailure(type: AppFailureType.unknown),
);

class SaveToCollectionSheet extends ConsumerStatefulWidget {
  const SaveToCollectionSheet({super.key, required this.place});

  final Place place;

  @override
  ConsumerState<SaveToCollectionSheet> createState() => _SheetState();
}

class _SheetState extends ConsumerState<SaveToCollectionSheet> {
  final _name = TextEditingController();
  late final Set<String> _selected;

  /// Whether [_selected] already includes where the place is saved now.
  late bool _seeded;
  bool _saving = false;
  bool _creating = false;
  bool _naming = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final known = ref.read(savedStatusProvider)[widget.place.id];
    _seeded = known != null;
    _selected = {...?known};
    // Make sure the real status is known (e.g. opened before the batch ran).
    ref.read(savedStatusProvider.notifier).request([widget.place.id]);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty || _creating) return;
    setState(() {
      _creating = true;
      _error = null;
    });
    final l10n = AppLocalizations.of(context);
    try {
      final created = await ref
          .read(collectionsControllerProvider.notifier)
          .create(name);
      if (!mounted) return;
      setState(() {
        _selected.add(created.id);
        _naming = false;
        _name.clear();
      });
    } on Object catch (e) {
      if (mounted) setState(() => _error = _message(l10n, e));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    try {
      await ref
          .read(savedStatusProvider.notifier)
          .update(widget.place.id, _selected);
      if (mounted) navigator.pop();
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = _message(l10n, e);
        });
      }
    }
  }

  Widget _nameField(AppLocalizations l10n) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.sm),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            key: const Key('new-collection-name'),
            controller: _name,
            autofocus: _naming,
            maxLength: maxCollectionNameLength,
            buildCounter:
                (_, {required currentLength, required isFocused, maxLength}) =>
                    null,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _create(),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: l10n.collectionNameHint),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        FilledButton(
          key: const Key('create-collection'),
          style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: _name.text.trim().isEmpty || _creating ? null : _create,
          child: Text(l10n.commonCreate),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final collections = ref.watch(collectionsControllerProvider);
    // The status can land after the sheet opened; without this, Save would
    // remove the place from collections it was never shown as being in.
    ref.listen(savedStatusProvider.select((m) => m[widget.place.id]), (
      _,
      known,
    ) {
      if (_seeded || known == null) return;
      setState(() {
        _seeded = true;
        _selected.addAll(known);
      });
    });

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.page,
        right: AppSpacing.page,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.saveToCollection,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.place.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: context.colors.mutedForeground,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Flexible(
            child: collections.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: LoadingView(),
              ),
              error: (e, _) => ErrorView(
                error: e,
                onRetry: ref
                    .read(collectionsControllerProvider.notifier)
                    .refresh,
              ),
              data: (items) => ListView(
                shrinkWrap: true,
                children: [
                  if (_naming || items.isEmpty)
                    _nameField(l10n)
                  else
                    _Row(
                      key: const Key('show-create-collection'),
                      icon: AppIcons.plus,
                      title: l10n.collectionCreate,
                      onTap: () => setState(() => _naming = true),
                    ),
                  if (items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      child: Text(
                        l10n.collectionsEmptyHint,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  for (final c in items)
                    _Row(
                      key: Key('pick-${c.id}'),
                      icon: AppIcons.bookmarkSimple,
                      title: c.name,
                      subtitle: l10n.collectionPlacesCount(c.placeCount),
                      selected: _selected.contains(c.id),
                      onTap: () => setState(() {
                        if (!_selected.remove(c.id)) _selected.add(c.id);
                      }),
                    ),
                ],
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                _error!,
                key: const Key('save-error'),
                style: TextStyle(color: context.colors.destructive),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            key: const Key('save-memberships'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _saving ? null : _save,
            child: Text(l10n.commonSave),
          ),
        ],
      ),
    );
  }
}

/// A whole-row choice. With [selected] it ends in a check circle.
class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.selected,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool? selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final on = selected ?? false;
    return Semantics(
      button: selected == null,
      checked: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: selected == null ? colors.muted : colors.brandSoft,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Icon(icon, size: 22, color: colors.foreground),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.mutedForeground,
                        ),
                      ),
                  ],
                ),
              ),
              if (selected != null)
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: on ? theme.colorScheme.primary : null,
                    border: on
                        ? null
                        : Border.all(color: colors.mutedForeground, width: 1.5),
                  ),
                  child: on
                      ? Icon(
                          AppIcons.check,
                          size: 18,
                          color: theme.colorScheme.onPrimary,
                        )
                      : null,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
