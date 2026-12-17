import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/ui/app_buttons.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_tiles.dart';
import '../../../core/ui/composer.dart';
import '../../../core/ui/page_header.dart';
import '../../shell/tab_reveal.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../trips/presentation/trips_controller.dart';
import '../data/planning_brief_repository.dart';
import '../domain/planner.dart';
import 'chat_menu.dart';
import 'itinerary_preview_screen.dart';
import 'planner_controller.dart';
import 'planner_start.dart';
import 'planner_widgets.dart';
import 'planning_brief_card.dart';

/// Body of the AI Planner tab. An empty conversation shows [PlannerStart];
/// once it has messages, the plan and the trip details sit in labelled bars
/// above the composer.
class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key});

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen>
    with WidgetsBindingObserver {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _inputFocus = FocusNode();

  /// Whether the list follows new text. Off while the user reads further up.
  bool _follow = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Typing and switching tabs don't go together.
    _inputFocus.addListener(() {
      if (_inputFocus.hasFocus) ref.read(tabRevealProvider.notifier).hide();
    });
  }

  /// The keyboard opening or closing changes the room for the chat: keep its
  /// end in sight.
  @override
  void didChangeMetrics() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inputFocus.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  /// Only a finger changes [_follow]: growing content and our own scrolling
  /// must not switch it off.
  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    // The list is reversed: its start is the newest message.
    final atEnd = n.metrics.extentBefore < 120;
    final dragged = n is ScrollUpdateNotification && n.dragDetails != null;
    // A fling that settles at the end turns following back on.
    final settled = n is ScrollEndNotification && atEnd;
    if ((dragged || settled) && atEnd != _follow) {
      setState(() => _follow = atEnd);
    }
    return false;
  }

  void _jumpToLatest() {
    setState(() => _follow = true);
    _toBottom();
  }

  void _sendText(String text) {
    if (text.trim().isEmpty) return;
    _follow = true;
    ref.read(plannerControllerProvider.notifier).send(text);
  }

  void _clearIntake() {
    ref.read(plannerDestinationProvider.notifier).select(null);
    ref.read(plannerIntakeProvider.notifier).clear();
  }

  void _sendInput() {
    var text = _input.text;
    if (ref.read(plannerControllerProvider).isEmpty) {
      text = plannerRequest(
        AppLocalizations.of(context),
        destination: ref.read(plannerDestinationProvider),
        intake: ref.read(plannerIntakeProvider),
        typed: text,
      );
      _clearIntake();
    }
    if (text.trim().isEmpty) return;
    _input.clear();
    _sendText(text);
  }

  Future<void> _open(PlannerChat chat) async {
    _inputFocus.unfocus();
    _follow = true;
    await ref.read(plannerControllerProvider.notifier).open(chat);
  }

  Future<void> _openHistory() async {
    _inputFocus.unfocus();
    final picked = await showModalBottomSheet<PlannerChat>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _HistorySheet(),
    );
    if (picked != null && mounted) await _open(picked);
  }

  /// Once a plan is saved the assistant edits the trip itself, so the trip's
  /// own itinerary is the one to show, freshly loaded.
  void _openTrip(String tripId) {
    ref.invalidate(tripProvider(tripId));
    ref.invalidate(itineraryControllerProvider(tripId));
    context.push(Routes.trip(tripId));
  }

  Future<void> _openPreview(TripProposal proposal) async {
    _inputFocus.unfocus();
    final ask = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ItineraryPreviewScreen(proposal: proposal),
      ),
    );
    if (ask == true && mounted) _inputFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final state = ref.watch(plannerControllerProvider);
    ref.listen(plannerControllerProvider, (prev, next) {
      // The brief changes while the assistant replies.
      if ((prev?.sending ?? false) && !next.sending) {
        ref.invalidate(planningBriefProvider(next.chatId));
      }
      // Streamed text needs no scrolling: the reversed list stays pinned to
      // its newest end. Chasing it with an animation per token made it jerk.
      final grew = prev?.messages.length != next.messages.length;
      if (grew && _follow) _toBottom();
    });
    final notifier = ref.read(plannerControllerProvider.notifier);
    final latest = state.messages.expand((m) => m.proposals).lastOrNull;
    // A proposal still waiting to be saved comes first; after that, the trip.
    final pending = latest?.status == ProposalStatus.pending ? latest : null;
    final savedTrip = state.tripId ?? latest?.appliedTripId;
    final ready = !state.loading && !state.loadFailed;
    final keyboardClosed = View.of(context).viewInsets.bottom == 0;

    return Column(
      children: [
        _Header(
          onHistory: _openHistory,
          onNew: state.sending || state.isEmpty
              ? null
              : () {
                  _input.clear();
                  _clearIntake();
                  _follow = true;
                  notifier.startNew();
                },
        ),
        Expanded(
          child: state.loading
              ? const LoadingView()
              : state.loadFailed
              ? ErrorView(
                  error: Exception(l10n.plannerLoadFailed),
                  onRetry: notifier.reload,
                )
              : state.isEmpty
              ? PlannerStart(onAsk: _sendText)
              : Stack(
                  children: [
                    NotificationListener<ScrollNotification>(
                      onNotification: _onScroll,
                      child: ListView.builder(
                        key: const Key('planner-messages'),
                        controller: _scroll,
                        reverse: true,
                        // A short chat can still be dragged to close the
                        // keyboard.
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          AppSpacing.md,
                          AppSpacing.page,
                          AppSpacing.md,
                        ),
                        itemCount: state.messages.length,
                        itemBuilder: (_, i) {
                          final m =
                              state.messages[state.messages.length - 1 - i];
                          final last = i == 0;
                          return PlannerBubble(
                            message: m,
                            toolName: last ? state.toolName : null,
                            // Only the newest reply can be asked for again.
                            onRetry: last ? notifier.retry : null,
                            onOpenProposal: _openPreview,
                            onOpenTrip: _openTrip,
                          );
                        },
                      ),
                    ),
                    if (!_follow)
                      Positioned(
                        right: AppSpacing.page,
                        bottom: AppSpacing.sm,
                        child: RoundIconButton(
                          key: const Key('planner-jump'),
                          size: 44,
                          tooltip: l10n.plannerJumpLatest,
                          onPressed: _jumpToLatest,
                          icon: const Icon(AppIcons.caretDown),
                        ),
                      ),
                  ],
                ),
        ),
        // While typing, the room goes to the conversation.
        if (ready && !state.isEmpty && keyboardClosed) ...[
          if (latest != null || savedTrip != null)
            _PlanBar(
              title: latest?.title,
              saved: pending == null && savedTrip != null,
              linked: state.tripId != null,
              onTap: pending != null
                  ? () => _openPreview(pending)
                  : savedTrip != null
                  ? () => _openTrip(savedTrip)
                  : () => _openPreview(latest!),
            ),
          PlanningBriefCard(chatId: state.chatId),
        ],
        if (ready)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: colors.border),
                boxShadow: AppShadows.float,
              ),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (keyboardClosed)
                      const _TabsToggle()
                    else
                      const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextField(
                        key: const Key('planner-input'),
                        controller: _input,
                        focusNode: _inputFocus,
                        minLines: 1,
                        maxLines: 5,
                        maxLength: 4000,
                        textInputAction: TextInputAction.newline,
                        decoration: InputDecoration(
                          hintText: state.isEmpty
                              ? l10n.plannerInputHintStart
                              : latest != null
                              ? l10n.plannerInputHintPlan
                              : l10n.plannerInputHint,
                          hintMaxLines: 1,
                          counterText: '',
                          isDense: true,
                          filled: false,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 14,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    if (state.sending)
                      RoundIconButton(
                        filled: false,
                        key: const Key('planner-stop'),
                        tooltip: l10n.plannerStop,
                        onPressed: notifier.stop,
                        icon: const Icon(AppIcons.stopFill),
                      )
                    else
                      SendButton(
                        key: const Key('planner-send'),
                        controller: _input,
                        tooltip: l10n.plannerSend,
                        // A picked destination is already a full request.
                        allowEmpty:
                            state.isEmpty &&
                            ref.watch(plannerDestinationProvider) != null,
                        onSend: _sendInput,
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Brings the tab bar in and out: the planner hides it to give the chat room.
class _TabsToggle extends ConsumerWidget {
  const _TabsToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(tabRevealProvider);
    final colors = context.colors;
    return IconButton(
      key: const Key('planner-tabs'),
      tooltip: AppLocalizations.of(context).plannerShowTabs,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(48),
        backgroundColor: colors.brandSoft,
        foregroundColor: colors.brandText,
      ),
      onPressed: () {
        FocusManager.instance.primaryFocus?.unfocus();
        ref.read(tabRevealProvider.notifier).toggle();
      },
      icon: Icon(open ? AppIcons.caretDown : AppIcons.squaresFour),
    );
  }
}

/// One row: menu, logo, then the chat's own actions and the bell. A chat wants
/// its height for messages, so there is no separate title line.
class _Header extends StatelessWidget {
  const _Header({required this.onHistory, required this.onNew});

  final VoidCallback onHistory;

  /// Null when there is nothing to leave yet, or a reply is on its way.
  final VoidCallback? onNew;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shell = ShellScope.maybeOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.xs,
          AppSpacing.xs,
        ),
        child: Row(
          children: [
            ?shell?.leading,
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child:
                    shell?.brand ??
                    Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.sm),
                      child: Text(
                        l10n.navAiPlanner,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
              ),
            ),
            IconButton(
              key: const Key('planner-history'),
              tooltip: l10n.plannerHistory,
              onPressed: onHistory,
              icon: const Icon(AppIcons.clockCounterClockwise),
            ),
            IconButton(
              key: const Key('planner-new'),
              tooltip: l10n.plannerNewChat,
              onPressed: onNew,
              icon: const Icon(AppIcons.plus),
            ),
            ?shell?.trailing,
          ],
        ),
      ),
    );
  }
}

/// The itinerary of this conversation, always one tap away and named. It was
/// an unlabelled calendar icon in the header before.
class _PlanBar extends StatelessWidget {
  const _PlanBar({
    required this.title,
    required this.saved,
    required this.linked,
    required this.onTap,
  });

  /// Null for a chat linked to a trip before any plan was drafted in it.
  final String? title;
  final bool saved;
  final bool linked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final status = saved
        ? (title == null ? null : l10n.plannerProposalApplied)
        : l10n.plannerBarUnsaved;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.sm,
      ),
      child: Material(
        color: colors.brandSoft,
        borderRadius: BorderRadius.circular(AppRadius.control),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('planner-preview'),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(
                    AppIcons.calendarDots,
                    key: linked ? const Key('planner-linked') : null,
                    size: 22,
                    color: colors.brandText,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title ?? l10n.plannerLinkedTrip,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                        if (status != null)
                          Text(
                            status,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    saved ? l10n.plannerOpenTrip : l10n.plannerViewDays,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.brandText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HistorySheet extends ConsumerWidget {
  const _HistorySheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final chats = ref.watch(plannerChatsProvider);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                0,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: Text(
                l10n.plannerHistory,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Flexible(child: _HistoryList(chats: chats)),
          ],
        ),
      ),
    );
  }
}

class _HistoryList extends ConsumerWidget {
  const _HistoryList({required this.chats});

  final AsyncValue<List<PlannerChat>> chats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final currentId = ref.watch(
      plannerControllerProvider.select((s) => s.chatId),
    );
    return chats.when(
      loading: () => const SizedBox(height: 160, child: LoadingView()),
      error: (e, _) => ErrorView(
        error: e,
        onRetry: () => ref.invalidate(plannerChatsProvider),
      ),
      data: (items) => items.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: EmptyView(
                icon: AppIcons.clockCounterClockwise,
                message: l10n.plannerHistoryEmpty,
              ),
            )
          : ListView.builder(
              shrinkWrap: true,
              itemCount: items.length,
              itemBuilder: (_, i) {
                final chat = items[i];
                final current = chat.id == currentId;
                return Material(
                  color: current ? colors.muted : Colors.transparent,
                  child: Semantics(
                    selected: current,
                    child: AppListTile(
                      key: Key('planner-chat-${chat.id}'),
                      leading: Icon(
                        chat.tripId == null
                            ? AppIcons.chatCircle
                            : AppIcons.suitcaseRolling,
                      ),
                      title: Text(
                        chat.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        MaterialLocalizations.of(
                          context,
                        ).formatMediumDate(chat.updatedAt),
                      ),
                      trailing: PlannerChatMenu(
                        chat: chat,
                        onDelete: () => _confirmDelete(context, ref, chat),
                      ),
                      onTap: () => Navigator.of(context).pop(chat),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    PlannerChat chat,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppDialog(
        title: Text(l10n.plannerDeleteTitle),
        content: Text(l10n.plannerDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            key: const Key('planner-delete-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.plannerDelete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await deletePlannerChat(ref, chat);
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.errUnknown)));
    }
  }
}
