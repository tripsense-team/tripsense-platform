import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/ui/app_chip.dart';
import '../../../core/ui/failure_message.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/expenses_repository.dart';
import '../domain/expenses.dart';
import 'expense_labels.dart';

/// Add or edit one expense, split evenly or by exact amounts.
/// Pops `true` once the expense is saved.
class ExpenseEditor extends ConsumerStatefulWidget {
  const ExpenseEditor({
    super.key,
    required this.tripId,
    required this.ledger,
    this.expense,
  });

  final String tripId;
  final ExpenseLedger ledger;
  final Expense? expense;

  @override
  ConsumerState<ExpenseEditor> createState() => _ExpenseEditorState();
}

class _ExpenseEditorState extends ConsumerState<ExpenseEditor> {
  // One id for the life of the form, so a retry cannot create it twice.
  final _requestId = newRequestId();
  late final _title = TextEditingController(text: widget.expense?.title);
  late final _amount = TextEditingController(
    text: widget.expense == null
        ? ''
        : editableAmount(widget.expense!.amountMinor, widget.ledger.scale),
  );
  final _exact = <String, TextEditingController>{};
  late ExpenseCategory _category =
      widget.expense?.category ?? ExpenseCategory.food;
  late String _payer =
      widget.expense?.payerId ??
      widget.ledger.myParticipantId ??
      widget.ledger.participants.firstOrNull?.id ??
      '';
  late final Set<String> _selected = widget.expense == null
      ? {
          for (final p in widget.ledger.participants)
            if (p.active) p.id,
        }
      : {for (final s in widget.expense!.shares) s.participantId};
  late bool _even = widget.expense?.splitMethod != 'EXACT';
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final p in widget.ledger.participants) {
      final share = widget.expense?.shares
          .where((s) => s.participantId == p.id)
          .firstOrNull;
      _exact[p.id] = TextEditingController(
        text: share == null
            ? ''
            : editableAmount(share.shareMinor, widget.ledger.scale),
      );
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    for (final c in _exact.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final scale = widget.ledger.scale;
    final amount = parseMoney(_amount.text, scale);
    String? problem;
    if (_title.text.trim().isEmpty) {
      problem = l10n.expNeedTitle;
    } else if (amount == null || amount < 1) {
      problem = l10n.expNeedAmount;
    } else if (_selected.isEmpty || _payer.isEmpty) {
      problem = l10n.expNeedPeople;
    }
    Map<String, int>? exact;
    if (problem == null && !_even) {
      exact = {
        for (final id in _selected)
          id: parseMoney(_exact[id]?.text ?? '', scale) ?? 0,
      };
      if (exact.values.fold(0, (a, b) => a + b) != amount) {
        problem = l10n.expExactMismatch;
      }
    }
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(expensesRepositoryProvider)
          .save(
            widget.tripId,
            ExpenseDraft(
              title: _title.text.trim(),
              category: _category,
              amountMinor: amount!,
              payerId: _payer,
              participantIds: _selected.toList(),
              exactMinor: exact,
            ),
            requestId: _requestId,
            existing: widget.expense,
          );
      if (mounted) Navigator.of(context).pop(true);
    } on AppFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failureMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // Someone who left the trip can still be on an old expense.
    final people = widget.ledger.participants
        .where((p) => p.active || _selected.contains(p.id) || p.id == _payer)
        .toList();
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(text, style: theme.textTheme.titleSmall),
    );
    final numeric = TextInputType.numberWithOptions(
      decimal: widget.ledger.scale > 0,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.expense == null ? l10n.expAdd : l10n.expEdit),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          TextField(
            key: const Key('expense-title'),
            controller: _title,
            maxLength: 120,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l10n.expFieldTitle),
          ),
          TextField(
            key: const Key('expense-amount'),
            controller: _amount,
            keyboardType: numeric,
            decoration: InputDecoration(
              labelText: l10n.expFieldAmount,
              suffixText: widget.ledger.currency,
            ),
          ),
          label(l10n.expFieldCategory),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final c in ExpenseCategory.values)
                AppChip(
                  label: Text(categoryLabel(l10n, c)),
                  selected: c == _category,
                  onSelected: (_) => setState(() => _category = c),
                ),
            ],
          ),
          label(l10n.expFieldPayer),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final p in people)
                AppChip(
                  label: Text(p.name),
                  selected: p.id == _payer,
                  onSelected: (_) => setState(() => _payer = p.id),
                ),
            ],
          ),
          label(l10n.expFieldSplit),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              AppChip(
                label: Text(l10n.expSplitEven),
                selected: _even,
                onSelected: (_) => setState(() => _even = true),
              ),
              AppChip(
                label: Text(l10n.expSplitExact),
                selected: !_even,
                onSelected: (_) => setState(() => _even = false),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final p in people)
            Row(
              children: [
                Expanded(
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(p.name),
                    value: _selected.contains(p.id),
                    onChanged: (on) => setState(
                      () => on == true
                          ? _selected.add(p.id)
                          : _selected.remove(p.id),
                    ),
                  ),
                ),
                if (!_even && _selected.contains(p.id))
                  SizedBox(
                    width: 130,
                    child: TextField(
                      controller: _exact[p.id],
                      textAlign: TextAlign.end,
                      keyboardType: numeric,
                      decoration: const InputDecoration(hintText: '0'),
                    ),
                  ),
              ],
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Text(
                _error!,
                style: TextStyle(color: context.colors.destructive),
              ),
            ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            key: const Key('expense-save'),
            onPressed: _busy ? null : _save,
            child: Text(l10n.expSave),
          ),
        ],
      ),
    );
  }
}
