import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/ui/app_chip.dart';
import '../../../core/ui/picker_field.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/trips.dart';
import 'trip_labels.dart';
import 'trips_controller.dart';

Future<void> showAddItemSheet(
  BuildContext context,
  String tripId,
  String dayId, {
  ItineraryItem? item,
}) => showModalBottomSheet<void>(
  useRootNavigator: true,
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => AddItemSheet(tripId: tripId, dayId: dayId, item: item),
);

/// Bottom sheet to add an activity to one itinerary day, or edit [item].
class AddItemSheet extends ConsumerStatefulWidget {
  const AddItemSheet({
    super.key,
    required this.tripId,
    required this.dayId,
    this.item,
  });

  final String tripId;
  final String dayId;
  final ItineraryItem? item;

  @override
  ConsumerState<AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends ConsumerState<AddItemSheet> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _notes = TextEditingController();
  ItineraryItemType _type = ItineraryItemType.activity;
  TimeOfDay? _start;
  TimeOfDay? _end;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item == null) return;
    _title.text = item.title;
    _notes.text = item.notes ?? '';
    _type = item.type;
    _start = _parseTime(item.startTime);
    _end = _parseTime(item.endTime);
  }

  /// `HH:mm` or `HH:mm:ss` from the server.
  static TimeOfDay? _parseTime(String? value) {
    final parts = value?.split(':') ?? const <String>[];
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    return hour == null || minute == null
        ? null
        : TimeOfDay(hour: hour, minute: minute);
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool start}) async {
    final picked = await showTimePicker(
      context: context,
      cancelText: AppLocalizations.of(context).commonCancel,
      initialTime:
          (start ? _start : _end) ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked != null) setState(() => start ? _start = picked : _end = picked);
  }

  /// The server only takes a stop that ends after it starts.
  bool get _timesInvalid {
    final start = _start, end = _end;
    if (start == null || end == null) return false;
    return end.hour * 60 + end.minute <= start.hour * 60 + start.minute;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _timesInvalid) return;
    setState(() => _saving = true);
    try {
      final changes = NewItineraryItem(
        title: _title.text,
        type: _type,
        startTime: _start == null ? null : timeOfDayWire(_start!),
        endTime: _end == null ? null : timeOfDayWire(_end!),
        notes: _notes.text,
      );
      final notifier = ref.read(
        itineraryControllerProvider(widget.tripId).notifier,
      );
      final item = widget.item;
      item == null
          ? await notifier.addItem(widget.dayId, changes)
          : await notifier.updateItem(item, changes);
      if (mounted) Navigator.pop(context);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showFailureSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    Widget timeButton(String label, TimeOfDay? value, bool start) => Expanded(
      child: OutlinedButton(
        key: Key(start ? 'item-start' : 'item-end'),
        style: pickerFieldStyle(context),
        onPressed: () => _pickTime(start: start),
        child: Text(value == null ? label : value.format(context)),
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.page,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.item == null ? l10n.tripAddItem : l10n.tripItemEdit,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final type in ItineraryItemType.values)
                    AppChip(
                      key: Key('item-type-${type.name}'),
                      label: Text(itemTypeLabel(l10n, type)),
                      showCheckmark: false,
                      selected: _type == type,
                      onSelected: (_) => setState(() => _type = type),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: const Key('item-title'),
                controller: _title,
                inputFormatters: [LengthLimitingTextInputFormatter(200)],
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? l10n.validationItemTitleRequired
                    : null,
                decoration: InputDecoration(labelText: l10n.tripItemTitle),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  timeButton(l10n.tripItemStart, _start, true),
                  const SizedBox(width: AppSpacing.md),
                  timeButton(l10n.tripItemEnd, _end, false),
                ],
              ),
              if (_timesInvalid)
                Padding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.sm,
                    left: AppSpacing.lg,
                  ),
                  child: Text(
                    l10n.tripItemTimeInvalid,
                    key: const Key('item-time-error'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: const Key('item-notes'),
                controller: _notes,
                inputFormatters: [LengthLimitingTextInputFormatter(5000)],
                maxLines: 2,
                decoration: InputDecoration(labelText: l10n.tripItemNotes),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                key: const Key('item-submit'),
                onPressed: _saving ? null : _submit,
                child: Text(
                  widget.item == null ? l10n.commonAdd : l10n.commonSave,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
