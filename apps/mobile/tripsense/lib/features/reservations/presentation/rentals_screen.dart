import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/format/formatters.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_tabs.dart';
import '../../../core/ui/picker_field.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/snack.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/session_controller.dart';
import '../data/reservations_repository_impl.dart';
import '../domain/reservations.dart';
import 'reservations_controllers.dart';
import 'widgets/reservation_widgets.dart';

class RentalsScreen extends ConsumerStatefulWidget {
  const RentalsScreen({super.key});

  @override
  ConsumerState<RentalsScreen> createState() => _RentalsScreenState();
}

class _RentalsScreenState extends ConsumerState<RentalsScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(rentalItemsProvider(_query));

    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(l10n.rentalsTitle),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: TextField(
              key: const Key('rental-search'),
              controller: _search,
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 350), () {
                  if (mounted) setState(() => _query = v.trim());
                });
              },
              decoration: InputDecoration(
                hintText: l10n.rentalsSearch,
                prefixIcon: const Icon(AppIcons.magnifyingGlass),
              ),
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const LoadingView(),
              error: (e, _) => ErrorView(
                error: e,
                onRetry: () => ref.invalidate(rentalItemsProvider(_query)),
              ),
              data: (items) => items.isEmpty
                  ? EmptyView(
                      message: l10n.rentalsNone,
                      icon: AppIcons.motorcycle,
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        try {
                          ref.invalidate(rentalItemsProvider(_query));
                          await ref.read(rentalItemsProvider(_query).future);
                        } on Object {
                          /* the list shows the error */
                        }
                      },
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          0,
                          AppSpacing.page,
                          AppSpacing.page,
                        ),
                        children: [
                          for (final item in items)
                            ReservationCard(
                              key: Key('rental-item-${item.id}'),
                              onTap: () => showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                useSafeArea: true,
                                showDragHandle: true,
                                builder: (_) => RentalSheet(item: item),
                              ),
                              child: ServiceRow(
                                icon: rentalIcon(item.category, item.name),
                                imageUrl: item.thumbnailUrl,
                                children: [
                                  Text(
                                    item.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  Text(
                                    l10n.rentalsPerDay(
                                      formatVnd(context, item.pricePerDay),
                                    ),
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  if (item.depositAmount != null)
                                    Text(
                                      l10n.rentalsDeposit(
                                        formatVnd(context, item.depositAmount!),
                                      ),
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color:
                                                context.colors.mutedForeground,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class RentalSheet extends ConsumerStatefulWidget {
  const RentalSheet({super.key, required this.item});

  final RentalItem item;

  @override
  ConsumerState<RentalSheet> createState() => _RentalSheetState();
}

class _RentalSheetState extends ConsumerState<RentalSheet> {
  late final _name = TextEditingController(text: _signedInName());
  final _phone = TextEditingController();
  final _note = TextEditingController();
  // Shops are open in the morning; "this time tomorrow" can be 1 a.m.
  late DateTime _pickup = _morningIn(1);
  late DateTime _return = _morningIn(2);

  static DateTime _morningIn(int days) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + days, 9);
  }

  String _signedInName() {
    final session = ref.read(sessionControllerProvider);
    return session is SessionAuthenticated ? (session.user.name ?? '') : '';
  }

  int _quantity = 1;
  late bool _delivery = !widget.item.storePickupAvailable;
  final _address = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _note.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      cancelText: AppLocalizations.of(context).commonCancel,
      initialDate: initial,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      cancelText: AppLocalizations.of(context).commonCancel,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  String? _problem(AppLocalizations l10n) {
    if (!_return.isAfter(_pickup) || !_pickup.isAfter(DateTime.now())) {
      return l10n.rentalsInvalid;
    }
    if (_delivery && _address.text.trim().isEmpty) {
      return l10n.rentalsAddressNeeded;
    }
    if (_name.text.trim().isEmpty) return l10n.rentalsNameNeeded;
    final digits = _phone.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 9 || digits.length > 15)
      return l10n.rentalsPhoneInvalid;
    return null;
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final problem = _problem(l10n);
    setState(() => _error = problem);
    if (problem != null) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(reservationsRepositoryProvider)
          .bookRental(
            RentalDraft(
              item: widget.item,
              pickupAt: _pickup,
              returnAt: _return,
              quantity: _quantity,
              customerName: _name.text,
              customerPhone: _phone.text,
              note: _note.text,
              deliveryAddress: _delivery ? _address.text : null,
            ),
          );
      ref.invalidate(myRentalsProvider);
      if (!mounted) return;
      Navigator.pop(context);
      showTextSnack(context, l10n.rentalsBooked);
    } on Object catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showFailureSnack(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String stamp(DateTime d) =>
        '${formatDate(context, d)} ${TimeOfDay.fromDateTime(d).format(context)}';
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
        left: AppSpacing.page,
        right: AppSpacing.page,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.item.name,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (widget.item.description != null) Text(widget.item.description!),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              key: const Key('rental-pickup'),
              style: pickerFieldStyle(context),
              onPressed: () async {
                final picked = await _pickDateTime(_pickup);
                if (picked != null) setState(() => _pickup = picked);
              },
              child: Text('${l10n.rentalsPickup}: ${stamp(_pickup)}'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              key: const Key('rental-return'),
              style: pickerFieldStyle(context),
              onPressed: () async {
                final picked = await _pickDateTime(_return);
                if (picked != null) setState(() => _return = picked);
              },
              child: Text('${l10n.rentalsReturn}: ${stamp(_return)}'),
            ),
            if (widget.item.deliveryAvailable &&
                widget.item.storePickupAvailable)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: AppSegmented<bool>(
                  key: const Key('rental-mode'),
                  segments: [
                    (false, l10n.rentalsStorePickup),
                    (true, l10n.rentalsDelivery),
                  ],
                  selected: _delivery,
                  onChanged: (v) => setState(() => _delivery = v),
                ),
              ),
            if (_delivery) ...[
              TextField(
                key: const Key('rental-address'),
                controller: _address,
                decoration: InputDecoration(
                  labelText: l10n.rentalsAddress,
                  helperText: widget.item.deliveryFee == null
                      ? null
                      : l10n.rentalsDeliveryFee(
                          formatVnd(context, widget.item.deliveryFee!),
                        ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            Row(
              children: [
                Expanded(child: Text(l10n.rentalsQuantity)),
                IconButton(
                  tooltip: l10n.stepperDecrease(l10n.rentalsQuantity),
                  icon: const Icon(AppIcons.minusCircle),
                  onPressed: _quantity > 1
                      ? () => setState(() => _quantity--)
                      : null,
                ),
                Text('$_quantity'),
                IconButton(
                  tooltip: l10n.stepperIncrease(l10n.rentalsQuantity),
                  icon: const Icon(AppIcons.plusCircle),
                  onPressed: () => setState(() => _quantity++),
                ),
              ],
            ),
            TextField(
              key: const Key('rental-name'),
              controller: _name,
              decoration: InputDecoration(labelText: l10n.rentalsName),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              key: const Key('rental-phone'),
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: l10n.rentalsPhone),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _note,
              maxLength: 300,
              decoration: InputDecoration(labelText: l10n.rentalsNote),
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            FilledButton(
              key: const Key('rental-send'),
              onPressed: _busy ? null : _send,
              child: Text(l10n.rentalsSend),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

/// The glyph for a rental: clear words in its name win (partners often file
/// cameras and tents as plain equipment), then the category.
IconData rentalIcon(String? category, [String name = '']) {
  final n = name.toLowerCase();
  bool has(List<String> words) => words.any(n.contains);
  if (has(['máy ảnh', 'camera', 'gopro', 'flycam'])) return AppIcons.camera;
  if (has(['lều', 'tent', 'cắm trại', 'camping'])) return AppIcons.tent;
  if (has(['xe đạp', 'bicycle', 'bike'])) return AppIcons.bicycle;
  if (has(['ô tô', 'xe hơi'])) return AppIcons.car;
  if (has(['kayak', 'chèo', 'lặn', 'snorkel'])) return AppIcons.waves;
  return switch (category?.toUpperCase()) {
    'CAR_4_SEATS' || 'CAR_7_SEATS' => AppIcons.car,
    'BICYCLE' => AppIcons.bicycle,
    'CAMPING_GEAR' || 'ACTIVITY_GEAR' => AppIcons.tent,
    'WATER_SPORTS' => AppIcons.waves,
    'PHOTOGRAPHY_GEAR' => AppIcons.camera,
    'EQUIPMENT' || 'OTHER' => AppIcons.package,
    _ => AppIcons.motorcycle,
  };
}
