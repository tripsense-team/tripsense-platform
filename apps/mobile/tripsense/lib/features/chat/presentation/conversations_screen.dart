import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/page_header.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../collections/presentation/collections_controller.dart';
import '../domain/chat.dart';
import 'chat_controller.dart';
import 'chat_widgets.dart';

/// "Chat" bottom tab: message requests first, then conversations.
class ConversationsScreen extends ConsumerWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final state = ref.watch(conversationsControllerProvider);
    final notifier = ref.read(conversationsControllerProvider.notifier);

    final header = TabHeader(
      title: l10n.chatTitle,
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      actions: [
        IconButton(
          key: const Key('chat-new'),
          tooltip: l10n.chatNew,
          onPressed: () => context.push(Routes.chatNew),
          icon: const Icon(AppIcons.pencilSimple),
        ),
      ],
    );

    // The title and the menu stay put while loading and after a failure.
    Widget underHeader(Widget body) => Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            0,
          ),
          child: header,
        ),
        Expanded(child: body),
      ],
    );

    return state.when(
      loading: () => underHeader(const LoadingView()),
      error: (e, _) =>
          underHeader(ErrorView(error: e, onRetry: notifier.refresh)),
      data: (page) {
        final requests = [
          for (final c in page.items)
            if (c.isIncomingRequest) c,
        ];
        final others = [
          for (final c in page.items)
            if (!c.isIncomingRequest && c.state != ConversationState.declined)
              c,
        ];
        if (requests.isEmpty && others.isEmpty) {
          return RefreshIndicator(
            onRefresh: notifier.refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.page,
              ),
              children: [
                header,
                const SizedBox(height: AppSpacing.xxl),
                EmptyView(
                  icon: AppIcons.chatCircle,
                  message: l10n.chatEmptyTitle,
                  actionLabel: l10n.chatNew,
                  onAction: () => context.push(Routes.chatNew),
                ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: notifier.refresh,
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.metrics.extentAfter < 400) notifier.loadMore();
              return false;
            },
            child: ListView(
              key: const Key('conversations-list'),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.page,
              ),
              children: [
                header,
                if (requests.isNotEmpty) ...[
                  Text(
                    '${l10n.chatRequests} (${requests.length})',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  for (final c in requests) ConversationTile(conversation: c),
                  const SizedBox(height: AppSpacing.lg),
                ],
                for (final c in others) ConversationTile(conversation: c),
              ],
            ),
          ),
        );
      },
    );
  }
}

class ConversationTile extends ConsumerWidget {
  const ConversationTile({super.key, required this.conversation});

  final Conversation conversation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final ownId = ref.watch(signedInUserIdProvider);
    final last = conversation.lastMessage;
    final unread = conversation.unreadCount > 0;
    final preview = conversation.isIncomingRequest
        ? l10n.chatRequestFrom(conversation.peer.displayName)
        : [
            if (last != null && last.senderId == ownId) l10n.chatYouPrefix,
            last?.previewText ?? '',
          ].where((s) => s.isNotEmpty).join(' ');

    return InkWell(
      key: Key('conversation-${conversation.id}'),
      borderRadius: BorderRadius.circular(AppRadius.xl),
      onTap: () => context.push(Routes.chatThread(conversation.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            ChatAvatar(
              name: conversation.peer.displayName,
              url: conversation.peer.avatarUrl,
              online: conversation.online,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          conversation.peer.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: unread
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                      if (conversation.muted)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(
                            AppIcons.bellSlash,
                            size: 14,
                            color: colors.mutedForeground,
                          ),
                        ),
                      Text(
                        formatChatTime(context, conversation.updatedAt),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: unread
                              ? colors.primary
                              : colors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: unread
                                ? colors.foreground
                                : colors.mutedForeground,
                            fontWeight: unread
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      if (unread)
                        Container(
                          key: Key('unread-${conversation.id}'),
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            conversation.unreadCount > 99
                                ? '99+'
                                : '${conversation.unreadCount}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.primaryForeground,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
