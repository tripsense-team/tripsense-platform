import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/ui/app_chip.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/failure_message.dart';
import '../../../core/ui/sections.dart';
import '../../../core/ui/snack.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/session_controller.dart';
import '../../trips/data/trips_repository_impl.dart';
import '../data/expenses_repository.dart';
import '../domain/expenses.dart';
import 'expense_editor.dart';
import 'expense_labels.dart';

typedef TripExpensesData = ({ExpenseLedger ledger, List<Expense> expenses});

final tripExpensesProvider = FutureProvider.autoDispose
    .family<TripExpensesData, String>((ref, tripId) async {
      final repo = ref.watch(expensesRepositoryProvider);
      // The ledger first: it creates itself on first read.
      final ledger = await repo.ledger(tripId);
      final expenses = await repo.expenses(tripId);
      final names = <String, String>{};
      if (ledger.participants.any((p) => !p.isGuest)) {
        try {
          final trip = await ref
              .read(tripsRepositoryProvider)
              .collaboration(tripId);
          for (final m in trip.members) {
            names[m.userId] = m.label;
          }
        } on AppFailure {
          // Names are a nicety; the amounts still show without them.
        }
        final session = ref.read(sessionControllerProvider);
        if (session is SessionAuthenticated) {
          names.putIfAbsent(session.user.id, () => session.user.displayName);
        }
      }
      return (ledger: ledger.withNames(names), expenses: expenses);
    }, retry: (_, _) => null);

/// Shared costs of a trip: what was spent, who owes whom, and settling up.
class TripExpensesScreen extends ConsumerStatefulWidget {
  const TripExpensesScreen({super.key, required this.tripId});

  final String tripId;

  @override
  ConsumerState<TripExpensesScreen> createState() => _TripExpensesScreenState();
}

class _TripExpensesScreenState extends ConsumerState<TripExpensesScreen> {
  bool _balances = false;
  bool _busy = false;

  ExpensesRepository get _repo => ref.read(expensesRepositoryProvider);
  String get _id => widget.tripId;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final l10n = AppLocalizations.of(context);
    try {
      await action();
    } on AppFailure catch (failure) {
      if (mounted) showTextSnack(context, failureMessage(l10n, failure));
    } finally {
      // Also after a failure: a conflict means someone else changed the ledger.
      if (mounted) {
        ref.invalidate(tripExpensesProvider(_id));
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _edit(ExpenseLedger ledger, [Expense? expense]) async {
    if (expense != null && !expense.editableHere) {
      showTextSnack(context, AppLocalizations.of(context).expEditOnWeb);
      return;
    }
    final saved = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            ExpenseEditor(tripId: _id, ledger: ledger, expense: expense),
      ),
    );
    if (saved == true && mounted) ref.invalidate(tripExpensesProvider(_id));
  }

  Future<String?> _ask(String title, String hint, int maxLength) {
    final l10n = AppLocalizations.of(context);
    var value = '';
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AppDialog(
        title: Text(title),
        content: TextField(
          autofocus: true,
          maxLength: maxLength,
          decoration: InputDecoration(hintText: hint),
          onChanged: (v) => value = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () {
              if (value.trim().isNotEmpty) {
                Navigator.pop(dialogContext, value.trim());
              }
            },
            child: Text(l10n.expOk),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(tripExpensesProvider(_id));
    final data = state.value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.expTitle)),
      floatingActionButton: data != null && data.ledger.canChange
          ? FloatingActionButton.extended(
              key: const Key('expense-add'),
              onPressed: () => _edit(data.ledger),
              icon: const Icon(AppIcons.plus),
              label: Text(l10n.expAdd),
            )
          : null,
      body: state.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  error is AppFailure
                      ? failureMessage(l10n, error)
                      : l10n.errUnknown,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton(
                  onPressed: () => ref.invalidate(tripExpensesProvider(_id)),
                  child: Text(l10n.expRetry),
                ),
              ],
            ),
          ),
        ),
        data: (data) => RefreshIndicator(
          onRefresh: () => ref.refresh(tripExpensesProvider(_id).future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              96,
            ),
            children: [
              _Summary(ledger: data.ledger),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  AppChip(
                    label: Text(l10n.expTabExpenses),
                    selected: !_balances,
                    onSelected: (_) => setState(() => _balances = false),
                  ),
                  AppChip(
                    key: const Key('expense-tab-balances'),
                    label: Text(l10n.expTabBalances),
                    selected: _balances,
                    onSelected: (_) => setState(() => _balances = true),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (_balances)
                ..._balanceSections(data.ledger)
              else
                ..._expenseList(data),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _expenseList(TripExpensesData data) {
    final l10n = AppLocalizations.of(context);
    final ledger = data.ledger;
    final muted = TextStyle(color: context.colors.mutedForeground);
    if (data.expenses.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: Text(l10n.expEmpty, textAlign: TextAlign.center, style: muted),
        ),
      ];
    }
    final enabled = ledger.canChange && !_busy;
    return [
      SectionCard(
        children: [
          for (final e in data.expenses)
            ListTile(
              key: Key('expense-${e.id}'),
              leading: Icon(
                categoryIcon(e.category),
                color: context.colors.brand,
              ),
              title: Text(e.title),
              subtitle: Text(
                [
                  l10n.expPaidBy(ledger.nameOf(e.payerId)),
                  if (e.spentAt != null)
                    DateFormat.Md(l10n.localeName).format(e.spentAt!.toLocal()),
                ].join(' · '),
              ),
              trailing: Text(
                formatMoney(e.amountMinor, ledger),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              onTap: enabled ? () => _edit(ledger, e) : null,
              onLongPress: enabled
                  ? () async {
                      if (await confirmDialog(
                        context,
                        title: l10n.expDeleteTitle(e.title),
                        confirmLabel: l10n.expDelete,
                      )) {
                        await _run(() => _repo.delete(_id, e));
                      }
                    }
                  : null,
            ),
        ],
      ),
      if (ledger.canChange)
        Text(l10n.expHoldToDelete, textAlign: TextAlign.center, style: muted),
    ];
  }

  Widget _resolveButton(
    Settlement s,
    String action,
    IconData icon,
    String tooltip,
  ) => IconButton(
    tooltip: tooltip,
    icon: Icon(icon),
    onPressed: _busy
        ? null
        : () => _run(() => _repo.resolveSettlement(_id, s.id, action)),
  );

  List<Widget> _balanceSections(ExpenseLedger ledger) {
    final l10n = AppLocalizations.of(context);
    String pair(String from, String to) =>
        '${ledger.nameOf(from)} → ${ledger.nameOf(to)}';
    return [
      SectionCard(
        title: l10n.expWhoPaysWhom,
        children: [
          if (ledger.transfers.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                l10n.expAllSettled,
                style: TextStyle(color: context.colors.mutedForeground),
              ),
            ),
          for (final t in ledger.transfers)
            ListTile(
              title: Text(pair(t.from, t.to)),
              subtitle: Text(formatMoney(t.amountMinor, ledger)),
              trailing: ledger.editable
                  ? TextButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              if (await confirmDialog(
                                context,
                                title: l10n.expRecordTitle,
                                body:
                                    '${pair(t.from, t.to)}: '
                                    '${formatMoney(t.amountMinor, ledger)}',
                                confirmLabel: l10n.expMarkPaid,
                              )) {
                                await _run(
                                  () => _repo.recordSettlement(_id, t),
                                );
                              }
                            },
                      child: Text(l10n.expMarkPaid),
                    )
                  : null,
            ),
        ],
      ),
      if (ledger.settlements.isNotEmpty)
        SectionCard(
          title: l10n.expPayments,
          children: [
            for (final s in ledger.settlements)
              ListTile(
                title: Text(pair(s.from, s.to)),
                subtitle: Text(
                  '${formatMoney(s.amountMinor, ledger)} · '
                  '${settlementLabel(l10n, s.status)}',
                ),
                trailing: s.status == SettlementStatus.pending
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (s.to == ledger.myParticipantId ||
                              ledger.isOwner) ...[
                            _resolveButton(
                              s,
                              'confirm',
                              AppIcons.check,
                              l10n.expConfirm,
                            ),
                            _resolveButton(
                              s,
                              'reject',
                              AppIcons.x,
                              l10n.expReject,
                            ),
                          ] else
                            _resolveButton(
                              s,
                              'cancel',
                              AppIcons.prohibit,
                              l10n.commonCancel,
                            ),
                        ],
                      )
                    : null,
              ),
          ],
        ),
      SectionCard(
        title: l10n.expPeople,
        children: [
          for (final p in ledger.participants.where((p) => p.active))
            ListTile(
              leading: Icon(p.isGuest ? AppIcons.userPlus : AppIcons.user),
              title: Text(p.name),
              subtitle: p.isGuest ? Text(l10n.expCompanion) : null,
              trailing: p.isGuest && ledger.canChange
                  ? IconButton(
                      tooltip: l10n.expDelete,
                      icon: const Icon(AppIcons.trash),
                      onPressed: _busy
                          ? null
                          : () async {
                              if (await confirmDialog(
                                context,
                                title: l10n.expDeleteTitle(p.name),
                                confirmLabel: l10n.expDelete,
                              )) {
                                await _run(
                                  () => _repo.removeCompanion(_id, p.id),
                                );
                              }
                            },
                    )
                  : null,
            ),
          if (ledger.canChange)
            ListTile(
              leading: const Icon(AppIcons.plusCircle),
              title: Text(l10n.expAddCompanion),
              onTap: _busy
                  ? null
                  : () async {
                      final name = await _ask(
                        l10n.expAddCompanion,
                        l10n.expCompanionHint,
                        80,
                      );
                      if (name != null) {
                        await _run(() => _repo.addCompanion(_id, name));
                      }
                    },
            ),
        ],
      ),
      if (ledger.isOwner)
        OutlinedButton(
          onPressed: _busy
              ? null
              : () async {
                  if (ledger.finalized) {
                    final reason = await _ask(
                      l10n.expReopen,
                      l10n.expReopenHint,
                      300,
                    );
                    if (reason != null) {
                      await _run(
                        () => _repo.reopen(_id, ledger.revision, reason),
                      );
                    }
                  } else if (await confirmDialog(
                    context,
                    title: l10n.expFinalize,
                    body: l10n.expFinalizeBody,
                    confirmLabel: l10n.expFinalize,
                  )) {
                    await _run(() => _repo.finalize(_id, ledger.revision));
                  }
                },
          child: Text(ledger.finalized ? l10n.expReopen : l10n.expFinalize),
        ),
    ];
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.ledger});

  final ExpenseLedger ledger;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final net = ledger.myNetMinor;
    final budget = ledger.budgetMinor;
    final muted = TextStyle(color: colors.mutedForeground);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.expTotal, style: muted),
          Text(
            formatMoney(ledger.totalMinor, ledger),
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            net > 0
                ? l10n.expYouGetBack(formatMoney(net, ledger))
                : net < 0
                ? l10n.expYouOwe(formatMoney(-net, ledger))
                : l10n.expYouAreEven,
            style: theme.textTheme.titleSmall,
          ),
          if (budget != null && budget > 0) ...[
            const SizedBox(height: AppSpacing.md),
            LinearProgressIndicator(
              value: (ledger.totalMinor / budget).clamp(0.0, 1.0),
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
              color: ledger.overBudget ? colors.destructive : colors.brand,
            ),
            const SizedBox(height: 6),
            Text(
              ledger.overBudget
                  ? l10n.expOverBudget(
                      formatMoney(ledger.overrunMinor!, ledger),
                    )
                  : l10n.expBudgetLeft(
                      formatMoney(ledger.remainingMinor ?? 0, ledger),
                    ),
              style: ledger.overBudget
                  ? TextStyle(color: colors.destructive)
                  : muted,
            ),
          ],
          if (ledger.finalized) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.expFinalizedNote, style: muted),
          ],
        ],
      ),
    );
  }
}
