import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/network/uuid.dart';
import '../../../core/ui/app_chip.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_tiles.dart';
import '../../../core/ui/bottom_action.dart';
import '../../../core/ui/destination_cover.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/snack.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../trips/domain/trips.dart';
import '../../trips/presentation/trip_labels.dart';
import '../../trips/presentation/trips_controller.dart';
import '../data/community_repository_impl.dart';
import '../domain/community.dart';
import 'community_controllers.dart';
import 'widgets/shared_itinerary.dart';

/// Opens the system photo picker; overridable in tests.
final imagePickerProvider = Provider<Future<List<File>> Function(int limit)>(
  (ref) => (limit) async {
    final picked = await ImagePicker().pickMultiImage(
      limit: limit,
      maxWidth: 1920,
      imageQuality: 85,
    );
    return [for (final x in picked) File(x.path)];
  },
);

/// New standard post, or a trip share when [trip] is given.
class ComposePostScreen extends ConsumerStatefulWidget {
  const ComposePostScreen({super.key, this.trip});

  final Trip? trip;

  @override
  ConsumerState<ComposePostScreen> createState() => _ComposePostScreenState();
}

class _ComposePostScreenState extends ConsumerState<ComposePostScreen> {
  final _text = TextEditingController();
  final _images = <File>[];
  // One key per composing session so a retry after a timeout never duplicates.
  final _idempotencyKey = newUuid();
  PostVisibility _visibility = PostVisibility.publicPost;
  bool _consent = false;
  bool _busy = false;
  String? _error;
  AsyncValue<TripSharePreview>? _preview;
  late bool _tripMode = widget.trip != null;
  late Trip? _trip = widget.trip;

  @override
  void initState() {
    super.initState();
    if (_trip != null) Future.microtask(_loadPreview);
  }

  Future<void> _chooseTrip() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showModalBottomSheet<Trip>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _TripPickerSheet(),
    );
    if (picked == null || !mounted || picked.id == _trip?.id) return;
    setState(() {
      _trip = picked;
      // Consent was given for the previous trip's itinerary.
      _consent = false;
      _error = null;
    });
    await _loadPreview();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _loadPreview() async {
    final tripId = _trip!.id;
    setState(() => _preview = const AsyncLoading());
    final result = await AsyncValue.guard(
      () => ref.read(communityRepositoryProvider).previewTripShare(tripId),
    );
    if (mounted && tripId == _trip?.id) setState(() => _preview = result);
  }

  Future<void> _pickImages() async {
    final l10n = AppLocalizations.of(context);
    final room = maxPostImages - _images.length;
    if (room <= 0) {
      showTextSnack(context, l10n.composeMaxPhotos(maxPostImages));
      return;
    }
    final picked = await ref.read(imagePickerProvider)(room);
    if (picked.isEmpty || !mounted) return;
    final usable = picked.where((f) => isPostableImage(f.path)).toList();
    setState(() {
      _images.addAll(usable.take(room));
      _error = usable.length < picked.length ? l10n.composePhotoType : null;
    });
  }

  Future<void> _publish() async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(communityRepositoryProvider);
    final trip = _tripMode ? _trip : null;
    if (trip == null && _text.text.trim().isEmpty && _images.isEmpty) {
      setState(() => _error = l10n.composeEmpty);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (trip == null) {
        await repo.createPost(_text.text, _images, _idempotencyKey);
      } else {
        await repo.shareTrip(
          tripId: trip.id,
          caption: _text.text,
          visibility: _visibility,
          fingerprint: _preview!.value!.fingerprint,
          idempotencyKey: _idempotencyKey,
        );
      }
      if (!mounted) return;
      ref.invalidate(feedControllerProvider);
      showTextSnack(context, l10n.composePublished);
      context.popOr(Routes.community, true);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = messageFor(context, e);
        });
      }
    }
  }

  Future<void> _confirmLeave() async {
    final l10n = AppLocalizations.of(context);
    final leave = await confirmDialog(
      context,
      title: l10n.composeDiscardTitle,
      body: l10n.composeDiscardBody,
      confirmLabel: l10n.composeDiscard,
      dismissLabel: l10n.composeKeepWriting,
    );
    if (leave && mounted) context.popOr(Routes.community);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _text,
    // A stray back swipe must not throw away a written post or its photos.
    builder: (context, value, child) => PopScope(
      canPop: value.text.trim().isEmpty && _images.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: _page(context),
    ),
  );

  Widget _page(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final trip = _trip;
    final preview = _preview;
    final canPublish =
        !_busy &&
        (!_tripMode || (trip != null && preview?.value != null && _consent));

    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(
          _tripMode ? l10n.composeShareTripTitle : l10n.composeTitle,
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Beside the button, so a failure is seen wherever the page is
            // scrolled to.
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    key: const Key('compose-error'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              ),
            FilledButton(
              key: const Key('compose-publish'),
              onPressed: canPublish ? _publish : null,
              child: _busy
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      _tripMode
                          ? l10n.composeSharePublish
                          : l10n.composePublish,
                    ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          // Opened from a trip page the choice is already made.
          if (widget.trip == null) ...[
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final (tripMode, key, icon, label) in [
                  (
                    false,
                    'post',
                    AppIcons.pencilSimple,
                    l10n.communityFilterPosts,
                  ),
                  (
                    true,
                    'trip',
                    AppIcons.suitcaseRolling,
                    l10n.composeShareTripTitle,
                  ),
                ])
                  AppChip(
                    key: Key('compose-mode-$key'),
                    avatar: Icon(icon),
                    label: Text(label),
                    selected: _tripMode == tripMode,
                    onSelected: (_) {
                      if (_busy) return;
                      setState(() {
                        _tripMode = tripMode;
                        _error = null;
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (_tripMode && trip == null) ...[
            OutlinedButton.icon(
              key: const Key('compose-pick-trip'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              onPressed: _chooseTrip,
              icon: const Icon(AppIcons.suitcaseRolling),
              label: Text(l10n.composePickTrip),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (_tripMode && trip != null) ...[
            switch (preview) {
              null || AsyncLoading() => const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: LoadingView(),
              ),
              AsyncError(:final error) => ErrorView(
                error: error,
                onRetry: _loadPreview,
              ),
              AsyncData(:final value) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.xl),
                    child: DestinationCover(
                      destination: value.destinationName,
                      imageUrl: trip.coverImageUrl,
                      height: 132,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              value.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                            ),
                            Text(
                              '${value.destinationName}, ${l10n.postSharedTripMeta('${value.dayCount}', '${value.itemCount}')}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (widget.trip == null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        key: const Key('compose-change-trip'),
                        onPressed: _busy ? null : _chooseTrip,
                        child: Text(l10n.composeChangeTrip),
                      ),
                    ),
                  // Codes the app has no words for stay hidden.
                  for (final warning in value.warnings)
                    if (switch (warning) {
                          'EXACT_DATES_AND_TIMES_HIDDEN' =>
                            l10n.composeWarningDatesHidden,
                          'PRIVATE_DETAILS_REDACTED' =>
                            l10n.composeWarningPrivateRemoved,
                          _ => null,
                        }
                        case final text?)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: Text(
                          text,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colors.mutedForeground),
                        ),
                      ),
                ],
              ),
            },
            const SizedBox(height: AppSpacing.lg),
          ],
          TextField(
            key: const Key('compose-text'),
            controller: _text,
            minLines: _tripMode ? 2 : 5,
            maxLines: 10,
            maxLength: 5000,
            decoration: InputDecoration(
              hintText: _tripMode ? l10n.composeCaption : l10n.composeHint,
            ),
          ),
          if (_tripMode) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.composeVisibility,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final (vis, label) in [
                  (PostVisibility.publicPost, l10n.composeVisPublic),
                  (PostVisibility.unlisted, l10n.composeVisUnlisted),
                  (PostVisibility.private, l10n.composeVisPrivate),
                ])
                  AppChip(
                    key: Key('visibility-${vis.name}'),
                    label: Text(label),
                    selected: _visibility == vis,
                    onSelected: (_) => setState(() => _visibility = vis),
                  ),
              ],
            ),
            AppCheckTile(
              key: const Key('compose-consent'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _consent,
              onChanged: (v) => setState(() => _consent = v ?? false),
              title: Text(l10n.composeConsent),
            ),
            if (trip != null)
              if (preview?.value?.days case final days? when days.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  l10n.composeItineraryPreview,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                SharedItineraryView(days: days),
              ],
          ] else ...[
            const SizedBox(height: AppSpacing.sm),
            if (_images.isNotEmpty)
              SizedBox(
                height: 96,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _images.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (_, i) => Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        child: Image.file(
                          _images[i],
                          width: 96,
                          height: 96,
                          fit: BoxFit.cover,
                          cacheWidth: 300,
                        ),
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: GestureDetector(
                          key: Key('remove-image-$i'),
                          onTap: () => setState(() => _images.removeAt(i)),
                          child: const CircleAvatar(
                            radius: 11,
                            backgroundColor: Colors.black54,
                            child: Icon(
                              AppIcons.x,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              key: const Key('compose-add-photos'),
              onPressed: _busy ? null : _pickImages,
              icon: const Icon(AppIcons.imageSquare),
              label: Text(l10n.composeAddPhotos),
            ),
          ],
        ],
      ),
    );
  }
}

/// The traveler's trips, to pick the one to share. Pops with the trip.
class _TripPickerSheet extends ConsumerWidget {
  const _TripPickerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final trips = ref.watch(tripsControllerProvider);
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
            child: Text(l10n.composePickTrip, style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: AppSpacing.sm),
          Flexible(
            child: trips.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: LoadingView(),
              ),
              error: (e, _) => ErrorView(
                error: e,
                onRetry: ref.read(tripsControllerProvider.notifier).refresh,
              ),
              data: (page) => page.items.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(AppSpacing.page),
                      child: Text(l10n.composeNoTrips),
                    )
                  : NotificationListener<ScrollNotification>(
                      onNotification: (n) {
                        if (n.metrics.extentAfter < 300) {
                          ref.read(tripsControllerProvider.notifier).loadMore();
                        }
                        return false;
                      },
                      child: ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                        children: [
                          for (final trip in tripsInTravelOrder(
                            page.items,
                            DateTime.now(),
                          ))
                            AppListTile(
                              key: Key('compose-trip-${trip.id}'),
                              leading: const Icon(AppIcons.suitcaseRolling),
                              title: Text(trip.name),
                              subtitle: Text(
                                '${trip.destinationName}, ${l10n.tripDaysCount(trip.dayCount)}',
                              ),
                              onTap: () => Navigator.pop(context, trip),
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
