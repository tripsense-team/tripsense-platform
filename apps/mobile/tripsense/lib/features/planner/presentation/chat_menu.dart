import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/ui/action_menu.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_tiles.dart';
import '../../../core/ui/sections.dart';
import '../../../core/ui/snack.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../trips/presentation/trips_controller.dart';
import '../data/chat_actions_repository.dart';
import '../domain/planner.dart';
import 'planner_controller.dart';

/// Overflow menu of one history row: rename, link to a trip, delete.
class PlannerChatMenu extends ConsumerWidget {
  const PlannerChatMenu({
    super.key,
    required this.chat,
    required this.onDelete,
  });

  final PlannerChat chat;
  final VoidCallback onDelete;

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initial: chat.title),
    );
    if (title == null || title.trim().isEmpty || !context.mounted) return;
    try {
      await ref.read(chatActionsRepositoryProvider).rename(chat.id, title);
      ref.invalidate(plannerChatsProvider);
    } on Object catch (e) {
      if (context.mounted) showFailureSnack(context, e);
    }
  }

  Future<void> _link(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    try {
      final page = await ref.read(tripsControllerProvider.future);
      if (!context.mounted) return;
      final tripId = await showModalBottomSheet<String>(
        context: context,
        useRootNavigator: true,
        showDragHandle: true,
        builder: (sheet) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  l10n.aiLinkTrip,
                  style: Theme.of(sheet).textTheme.titleMedium,
                ),
              ),
              if (page.items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(l10n.addToTripNoTrips),
                ),
              for (final trip in page.items)
                AppListTile(
                  key: Key('link-trip-${trip.id}'),
                  leading: const Icon(AppIcons.suitcaseRolling),
                  title: Text(trip.name),
                  onTap: () => Navigator.pop(sheet, trip.id),
                ),
            ],
          ),
        ),
      );
      if (tripId == null) return;
      await ref.read(chatActionsRepositoryProvider).linkTrip(chat.id, tripId);
      ref.read(plannerControllerProvider.notifier).tripLinked(chat.id, tripId);
      ref.invalidate(plannerChatsProvider);
      if (context.mounted) showTextSnack(context, l10n.aiLinkedTrip);
    } on Object catch (e) {
      if (context.mounted) showFailureSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ActionMenuButton<String>(
      key: Key('planner-menu-${chat.id}'),
      onSelected: (action) => switch (action) {
        'rename' => _rename(context, ref),
        'link' => _link(context, ref),
        _ => onDelete(),
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'rename',
          child: MenuLabel(AppIcons.pencilSimple, l10n.aiRename),
        ),
        PopupMenuItem(
          value: 'link',
          child: MenuLabel(AppIcons.linkSimple, l10n.aiLinkTrip),
        ),
        PopupMenuItem(
          key: Key('planner-delete-${chat.id}'),
          value: 'delete',
          child: MenuLabel(AppIcons.trash, l10n.plannerDelete),
        ),
      ],
    );
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});

  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppDialog(
      title: Text(l10n.aiRenameTitle),
      content: TextField(
        key: const Key('planner-rename-field'),
        controller: _controller,
        autofocus: true,
        maxLength: 80,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          key: const Key('planner-rename-save'),
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l10n.aiRename),
        ),
      ],
    );
  }
}
