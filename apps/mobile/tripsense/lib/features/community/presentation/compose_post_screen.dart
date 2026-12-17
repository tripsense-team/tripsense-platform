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
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/snack.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../trips/domain/trips.dart';
import '../data/community_repository_impl.dart';
import '../domain/community.dart';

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

  @override
  void initState() {
    super.initState();
    if (widget.trip != null) Future.microtask(_loadPreview);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _loadPreview() async {
    setState(() => _preview = const AsyncLoading());
    final result = await AsyncValue.guard(
      () => ref
          .read(communityRepositoryProvider)
          .previewTripShare(widget.trip!.id),
    );
    if (mounted) setState(() => _preview = result);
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
    setState(() => _images.addAll(picked.take(room)));
  }

  Future<void> _publish() async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(communityRepositoryProvider);
    final trip = widget.trip;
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
    final trip = widget.trip;
    final preview = _preview;
    final canPublish =
        !_busy && (trip == null || (preview?.value != null && _consent));

    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(
          trip == null ? l10n.composeTitle : l10n.composeShareTripTitle,
        ),
      ),
      bottomNavigationBar: BottomAction(
        child: FilledButton(
          key: const Key('compose-publish'),
          onPressed: canPublish ? _publish : null,
          child: _busy
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  trip == null ? l10n.composePublish : l10n.composeSharePublish,
                ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          if (trip != null) ...[
            switch (preview) {
              null || AsyncLoading() => const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: LoadingView(),
              ),
              AsyncError(:final error) => ErrorView(
                error: error,
                onRetry: _loadPreview,
              ),
              AsyncData(:final value) => Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: colors.emeraldSoft,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.foreground,
                      ),
                    ),
                    Text(value.destinationName),
                    Text(
                      l10n.postSharedTripMeta(
                        '${value.dayCount}',
                        '${value.itemCount}',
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
                                ?.copyWith(color: colors.foreground),
                          ),
                        ),
                  ],
                ),
              ),
            },
            const SizedBox(height: AppSpacing.lg),
          ],
          TextField(
            key: const Key('compose-text'),
            controller: _text,
            minLines: trip == null ? 5 : 2,
            maxLines: 10,
            maxLength: 2000,
            decoration: InputDecoration(
              hintText: trip == null ? l10n.composeHint : l10n.composeCaption,
            ),
          ),
          if (trip != null) ...[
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
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}
