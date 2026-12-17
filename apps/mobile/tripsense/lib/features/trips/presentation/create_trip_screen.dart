import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/ui/bottom_action.dart';
import '../../../core/ui/picker_field.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/snack.dart' show confirmDialog;
import '../../../l10n/gen/app_localizations.dart';
import '../../onboarding/presentation/vnd_input_formatter.dart';
import '../data/trips_repository_impl.dart';
import '../domain/trips.dart';
import 'trip_labels.dart';
import 'trips_controller.dart';

/// Form to create a trip and open it, or to edit [trip] and go back.
class CreateTripScreen extends ConsumerStatefulWidget {
  const CreateTripScreen({super.key, this.trip});

  final Trip? trip;

  @override
  ConsumerState<CreateTripScreen> createState() => _CreateTripScreenState();
}

class _CreateTripScreenState extends ConsumerState<CreateTripScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _destination = TextEditingController();
  final _travelers = TextEditingController();
  final _budget = TextEditingController();
  final _notes = TextEditingController();
  DateTime? _start;
  DateTime? _end;
  bool _datesInvalid = false;
  bool _saving = false;

  /// The form as it opened, to tell whether leaving would lose anything.
  late String _opened;

  String get _snapshot => [
    _name.text,
    _destination.text,
    _travelers.text,
    _budget.text,
    _notes.text,
    _start,
    _end,
  ].join('\u0000');

  Future<void> _confirmLeave() async {
    final l10n = AppLocalizations.of(context);
    final leave = await confirmDialog(
      context,
      title: l10n.formDiscardTitle,
      confirmLabel: l10n.formDiscard,
      dismissLabel: l10n.formKeepEditing,
    );
    if (leave && mounted) Navigator.of(context).pop();
  }

  /// After a failed submit, an error clears as soon as its field is fixed.
  AutovalidateMode _validate = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    final trip = widget.trip;
    if (trip == null) {
      _opened = _snapshot;
      return;
    }
    _name.text = trip.name;
    _destination.text = trip.destinationName;
    _travelers.text = trip.travelerCount?.toString() ?? '';
    _budget.text = formatVnd(trip.budgetAmount?.round().toString() ?? '');
    _notes.text = trip.notes ?? '';
    _start = DateTime.tryParse(trip.startDate);
    _end = DateTime.tryParse(trip.endDate);
    _opened = _snapshot;
  }

  @override
  void dispose() {
    _name.dispose();
    _destination.dispose();
    _travelers.dispose();
    _budget.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool start}) async {
    final now = DateTime.now();
    final initial = (start ? _start : _end) ?? _start ?? now;
    final picked = await showDatePicker(
      context: context,
      cancelText: AppLocalizations.of(context).commonCancel,
      initialDate: initial,
      firstDate: initial.year < now.year - 1
          ? DateTime(initial.year)
          : DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _start = picked;
        if (_end != null && _end!.isBefore(picked)) _end = picked;
      } else {
        _end = picked;
      }
      _datesInvalid = false;
    });
  }

  String? Function(String?) _required(String message) =>
      (value) => (value == null || value.trim().isEmpty) ? message : null;

  String? _travelerError(String? value) {
    if (value == null || value.isEmpty) return null;
    final count = int.tryParse(value);
    return count == null || count < 1 || count > 100
        ? AppLocalizations.of(context).tripTravelersInvalid
        : null;
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState!.validate();
    if (!valid) setState(() => _validate = AutovalidateMode.always);
    final start = _start;
    final end = _end;
    if (start == null || end == null || end.isBefore(start)) {
      setState(() => _datesInvalid = true);
      return;
    }
    if (!valid) return;

    setState(() => _saving = true);
    final details = NewTrip(
      name: _name.text,
      destinationName: _destination.text,
      startDate: isoDate(start),
      endDate: isoDate(end),
      travelerCount: int.tryParse(_travelers.text.trim()),
      budgetAmount: int.tryParse(digitsOf(_budget.text)),
      notes: _notes.text,
    );
    final existing = widget.trip;
    try {
      if (existing != null) {
        await ref
            .read(tripsRepositoryProvider)
            .updateDetails(existing.id, details);
        if (!mounted) return;
        Navigator.of(context).pop(true);
        return;
      }
      final trip = await ref
          .read(tripsControllerProvider.notifier)
          .create(details);
      if (!mounted) return;
      context.pushReplacement(Routes.trip(trip.id), extra: trip);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showFailureSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    Widget dateField(String label, DateTime? value, bool start) => Expanded(
      child: OutlinedButton(
        key: Key(start ? 'trip-start' : 'trip-end'),
        style: pickerFieldStyle(context),
        onPressed: () => _pick(start: start),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: context.colors.mutedForeground,
              ),
            ),
            Text(
              value == null
                  ? l10n.tripPickDate
                  : formatDate(context, isoDate(value)),
            ),
          ],
        ),
      ),
    );

    final page = Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(
          widget.trip == null ? l10n.tripCreateTitle : l10n.tripEditTitle,
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: FilledButton(
          key: const Key('trip-submit'),
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  widget.trip == null ? l10n.tripCreateSubmit : l10n.commonSave,
                ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: _validate,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.page),
            children: [
              TextFormField(
                key: const Key('trip-name'),
                controller: _name,
                inputFormatters: [LengthLimitingTextInputFormatter(160)],
                textInputAction: TextInputAction.next,
                validator: _required(l10n.tripNameRequired),
                decoration: InputDecoration(labelText: l10n.tripFieldName),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: const Key('trip-destination'),
                controller: _destination,
                inputFormatters: [LengthLimitingTextInputFormatter(255)],
                textInputAction: TextInputAction.next,
                validator: _required(l10n.tripDestinationRequired),
                decoration: InputDecoration(
                  labelText: l10n.tripFieldDestination,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  dateField(l10n.tripFieldStart, _start, true),
                  const SizedBox(width: AppSpacing.md),
                  dateField(l10n.tripFieldEnd, _end, false),
                ],
              ),
              if (_datesInvalid)
                Padding(
                  // Same inset as the error line under a text field.
                  padding: const EdgeInsets.only(
                    top: AppSpacing.sm,
                    left: AppSpacing.lg,
                  ),
                  child: Text(
                    _start == null || _end == null
                        ? l10n.tripDatesRequired
                        : l10n.tripDatesInvalid,
                    key: const Key('trip-dates-error'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.colors.destructive,
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              Row(
                // An error under one field must not push the other down.
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('trip-travelers'),
                      controller: _travelers,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      validator: _travelerError,
                      decoration: InputDecoration(
                        errorMaxLines: 2,
                        labelText: l10n.tripFieldTravelers,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextFormField(
                      key: const Key('trip-budget'),
                      controller: _budget,
                      keyboardType: TextInputType.number,
                      inputFormatters: const [VndInputFormatter()],
                      decoration: InputDecoration(
                        labelText: l10n.tripFieldBudget,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: const Key('trip-notes'),
                controller: _notes,
                inputFormatters: [LengthLimitingTextInputFormatter(5000)],
                maxLines: 3,
                decoration: InputDecoration(labelText: l10n.tripFieldNotes),
              ),
            ],
          ),
        ),
      ),
    );
    return ListenableBuilder(
      listenable: Listenable.merge([
        _name,
        _destination,
        _travelers,
        _budget,
        _notes,
      ]),
      child: page,
      builder: (context, child) => PopScope(
        canPop: _snapshot == _opened,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmLeave();
        },
        child: child!,
      ),
    );
  }
}
