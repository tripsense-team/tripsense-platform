import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/ui/action_menu.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/composer.dart';
import '../../../core/ui/failure_message.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/sections.dart';
import '../../../core/ui/state_views.dart';
import '../../../core/ui/snack.dart' show confirmDialog;
import '../../../l10n/gen/app_localizations.dart';
import '../../collections/presentation/collections_controller.dart';
import '../domain/chat.dart';
import 'chat_controller.dart';
import 'chat_widgets.dart';

enum _ThreadMenu { mute, block, report }

/// One conversation: messages, request banner and composer.
class ChatThreadScreen extends ConsumerStatefulWidget {
  const ChatThreadScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends ConsumerState<ChatThreadScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      // The list is reversed, so "max extent" is the oldest message.
      if (_scroll.hasClients &&
          _scroll.position.extentAfter < 300 &&
          _scroll.position.maxScrollExtent > 0) {
        ref
            .read(threadControllerProvider(widget.conversationId).notifier)
            .loadOlder();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(Future<void> Function() action) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await action();
    } on Object catch (error) {
      _toast(
        error is AppFailure
            ? failureMessage(l10n, error)
            : l10n.chatActionFailed,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() async {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    _controller.clear();
    await ref
        .read(threadControllerProvider(widget.conversationId).notifier)
        .send(text);
    if (_scroll.hasClients) {
      // Fire and forget: nothing waits for the scroll to finish.
      unawaited(
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  Future<void> _block(Conversation c) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AppDialog(
        title: Text(l10n.chatBlockTitle),
        content: Text(l10n.chatBlockBody(c.peer.displayName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const Key('confirm-block'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.chatBlock),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _run(() async {
      await ref.read(chatActionsProvider).block(c.id, c.peer.userId);
      if (mounted) context.popOr(Routes.chat);
    });
  }

  Future<void> _report(Conversation c) async {
    final l10n = AppLocalizations.of(context);
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _ReportDialog(),
    );
    if (reason == null || reason.isEmpty || !mounted) return;
    await _run(() async {
      await ref.read(chatActionsProvider).report(c.id, c.peer.userId, reason);
      _toast(l10n.chatReportSent);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final conversation = ref.watch(conversationProvider(widget.conversationId));
    final thread = ref.watch(threadControllerProvider(widget.conversationId));
    final ownId = ref.watch(signedInUserIdProvider);

    final canWrite =
        conversation == null ||
        (conversation.state != ConversationState.declined &&
            !conversation.isIncomingRequest);

    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        titleSpacing: 0,
        title: Row(
          children: [
            ChatAvatar(
              name: conversation?.peer.displayName ?? '',
              url: conversation?.peer.avatarUrl,
              size: 36,
              online: conversation?.online ?? false,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    conversation?.peer.displayName ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (conversation?.online ?? false)
                    Text(
                      l10n.chatOnline,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.emerald,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (conversation != null)
            ActionMenuButton<_ThreadMenu>(
              key: const Key('thread-menu'),
              tooltip: l10n.chatMenu,
              onSelected: (action) {
                switch (action) {
                  case _ThreadMenu.mute:
                    _run(
                      () => ref
                          .read(chatActionsProvider)
                          .setMuted(
                            conversation.id,
                            muted: !conversation.muted,
                          ),
                    );
                  case _ThreadMenu.block:
                    _block(conversation);
                  case _ThreadMenu.report:
                    _report(conversation);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _ThreadMenu.mute,
                  child: MenuLabel(
                    conversation.muted ? AppIcons.bell : AppIcons.bellSlash,
                    conversation.muted ? l10n.chatUnmute : l10n.chatMute,
                  ),
                ),
                PopupMenuItem(
                  value: _ThreadMenu.report,
                  child: MenuLabel(AppIcons.flag, l10n.chatReport),
                ),
                PopupMenuItem(
                  value: _ThreadMenu.block,
                  child: MenuLabel(AppIcons.prohibit, l10n.chatBlock),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          if (conversation != null && conversation.isIncomingRequest)
            _RequestBanner(
              conversation: conversation,
              busy: _busy,
              onAccept: () => _run(
                () => ref.read(chatActionsProvider).accept(conversation.id),
              ),
              onDecline: () async {
                final ok = await confirmDialog(
                  context,
                  title: l10n.chatDeclineTitle(conversation.peer.displayName),
                  confirmLabel: l10n.chatDecline,
                );
                if (!ok) return;
                await _run(() async {
                  await ref.read(chatActionsProvider).decline(conversation.id);
                  if (context.mounted) context.popOr(Routes.chat);
                });
              },
            ),
          if (conversation != null && conversation.isOutgoingRequest)
            _Notice(
              icon: AppIcons.hourglass,
              text: l10n.chatWaitingFor(conversation.peer.displayName),
            ),
          if (conversation?.state == ConversationState.declined)
            _Notice(icon: AppIcons.prohibit, text: l10n.chatDeclinedNotice),
          Expanded(
            child: thread.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(
                error: e,
                onRetry: () => ref.invalidate(
                  threadControllerProvider(widget.conversationId),
                ),
              ),
              data: (state) => ListView.builder(
                key: const Key('thread-list'),
                controller: _scroll,
                reverse: true,
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                  vertical: AppSpacing.md,
                ),
                itemCount: state.messages.length,
                itemBuilder: (context, index) {
                  final message =
                      state.messages[state.messages.length - 1 - index];
                  final previous = index + 1 < state.messages.length
                      ? state.messages[state.messages.length - 2 - index]
                      : null;
                  return _MessageBubble(
                    message: message,
                    // A time line starts the thread and any gap over 30 min.
                    showTime:
                        previous == null ||
                        message.createdAt
                                .difference(previous.createdAt)
                                .inMinutes >
                            30,
                    mine: message.senderId == ownId,
                    groupedWithPrevious:
                        previous != null &&
                        previous.senderId == message.senderId,
                    onRetry: () => ref
                        .read(
                          threadControllerProvider(
                            widget.conversationId,
                          ).notifier,
                        )
                        .retry(message),
                  );
                },
              ),
            ),
          ),
          if (canWrite) _Composer(controller: _controller, onSend: _send),
        ],
      ),
    );
  }
}

class _RequestBanner extends StatelessWidget {
  const _RequestBanner({
    required this.conversation,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
  });

  final Conversation conversation;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      color: colors.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.chatRequestFrom(conversation.peer.displayName),
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  key: const Key('request-accept'),
                  onPressed: busy ? null : onAccept,
                  child: Text(l10n.chatAccept),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: OutlinedButton(
                  key: const Key('request-decline'),
                  onPressed: busy ? null : onDecline,
                  child: Text(l10n.chatDecline),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.page,
        vertical: AppSpacing.md,
      ),
      color: colors.muted,
      child: Row(
        children: [
          Icon(icon, size: 18, color: colors.mutedForeground),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.mutedForeground),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.showTime,
    required this.mine,
    required this.groupedWithPrevious,
    required this.onRetry,
  });

  final ChatMessage message;
  final bool showTime;
  final bool mine;
  final bool groupedWithPrevious;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final bg = mine ? colors.primary : colors.muted;
    final fg = mine ? colors.primaryForeground : colors.foreground;
    final failed = message.status == ChatMessageStatus.failed;

    Widget body;
    switch (message.type) {
      case ChatMessageType.text:
        body = Text(
          message.text,
          style: theme.textTheme.bodyMedium?.copyWith(color: fg),
        );
      case ChatMessageType.sharedTrip:
        final trip = message.sharedTrip;
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.suitcaseRolling, size: 16, color: fg),
                const SizedBox(width: 6),
                Text(
                  l10n.chatSharedTrip,
                  style: theme.textTheme.labelSmall?.copyWith(color: fg),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              trip == null || !trip.available
                  ? l10n.chatTripUnavailable
                  : [trip.title, trip.location].whereType<String>().join(', '),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        );
      case ChatMessageType.reservationOffer:
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.receipt, size: 16, color: fg),
                const SizedBox(width: 6),
                Text(
                  l10n.chatOffer,
                  style: theme.textTheme.labelSmall?.copyWith(color: fg),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              message.offer?.title ?? '',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        );
    }

    final statusLabel = switch (message.status) {
      ChatMessageStatus.sending => l10n.chatSending,
      ChatMessageStatus.failed => l10n.chatFailed,
      ChatMessageStatus.read => l10n.chatRead,
      ChatMessageStatus.delivered => l10n.chatDelivered,
      ChatMessageStatus.sent => null,
    };

    final local = message.createdAt.toLocal();
    final clock = DateFormat.Hm(
      Localizations.localeOf(context).toString(),
    ).format(local);
    final day = formatChatTime(context, local);
    return Padding(
      padding: EdgeInsets.only(
        top: groupedWithPrevious && !showTime ? 3 : AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: mine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (showTime)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Center(
                child: Text(
                  day == clock ? clock : '$day $clock',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
              ),
            ),
          GestureDetector(
            onTap: failed ? onRetry : null,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.78,
              ),
              child: Container(
                key: Key('message-${message.clientMessageId}'),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm + 2,
                ),
                decoration: BoxDecoration(
                  color: failed
                      ? colors.destructive.withValues(alpha: 0.12)
                      : bg,
                  border: failed ? Border.all(color: colors.destructive) : null,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(AppRadius.xl),
                    topRight: const Radius.circular(AppRadius.xl),
                    bottomLeft: Radius.circular(mine ? AppRadius.xl : 4),
                    bottomRight: Radius.circular(mine ? 4 : AppRadius.xl),
                  ),
                ),
                child: failed
                    ? DefaultTextStyle.merge(
                        style: TextStyle(color: colors.foreground),
                        child: Text(
                          message.text,
                          style: theme.textTheme.bodyMedium,
                        ),
                      )
                    : body,
              ),
            ),
          ),
          if (mine && statusLabel != null && failed)
            // It says "tap to retry", so it has to be a button itself.
            Semantics(
              button: true,
              child: InkWell(
                onTap: onRetry,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: Text(
                        statusLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.destructive,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          else if (mine && statusLabel != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                statusLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({required this.controller, required this.onSend});

  final TextEditingController controller;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.page,
          AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.background,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                key: const Key('composer'),
                controller: controller,
                minLines: 1,
                maxLines: 5,
                maxLength: 2000,
                textInputAction: TextInputAction.newline,
                decoration: composerDecoration(context, l10n.chatComposerHint),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SendButton(
              key: const Key('composer-send'),
              controller: controller,
              tooltip: l10n.chatSend,
              onSend: onSend,
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for the report reason; owns (and disposes) its text controller.
class _ReportDialog extends StatefulWidget {
  const _ReportDialog();

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AppDialog(
      title: Text(l10n.chatReportTitle),
      content: TextField(
        key: const Key('report-reason'),
        controller: _reason,
        maxLines: 4,
        maxLength: 500,
        decoration: InputDecoration(hintText: l10n.chatReportHint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('confirm-report'),
          onPressed: () => Navigator.pop(context, _reason.text.trim()),
          child: Text(l10n.chatReport),
        ),
      ],
    );
  }
}
