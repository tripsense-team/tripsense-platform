import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/ui/app_buttons.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/sections.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/presentation/auth_form_support.dart';
import '../../auth/presentation/session_controller.dart';
import '../data/image_picker_service.dart';
import '../data/media_uploader.dart';
import '../data/profile_repository_impl.dart';
import '../domain/profile.dart';
import 'profile_controller.dart';

const profileNameMax = 50;
const profileBioMax = 300;

/// Field of this form; shape and colours come from the theme.
InputDecoration _field(
  BuildContext context,
  String label,
  IconData icon, {
  bool tall = false,
}) => InputDecoration(
  labelText: label,
  alignLabelWithHint: tall,
  // A tall field keeps its icon beside the first line, not halfway down.
  prefixIcon: tall
      ? Padding(
          padding: const EdgeInsets.only(bottom: 44),
          child: Icon(icon, size: 20),
        )
      : Icon(icon, size: 20),
);

/// The form only exists once the saved profile is here: it sends every field
/// on save, so one that opened empty would erase the bio, place and links.
class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    // Null is what the provider holds before sign-in has been restored.
    if (profile.value != null) return const _EditProfileForm();
    final error = profile.error;
    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(AppLocalizations.of(context).profileEdit),
      ),
      body: error == null
          ? const LoadingView()
          : ErrorView(
              error: error,
              onRetry: () => ref.invalidate(profileProvider),
            ),
    );
  }
}

class _EditProfileForm extends ConsumerStatefulWidget {
  const _EditProfileForm();

  @override
  ConsumerState<_EditProfileForm> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<_EditProfileForm>
    with SubmitMixin<_EditProfileForm> {
  late final TextEditingController _name;
  late final TextEditingController _bio;
  late final TextEditingController _location;
  late final TextEditingController _facebook;
  late final TextEditingController _instagram;

  /// Uploaded but not saved yet (null = unchanged).
  String? _newAvatarUrl;
  String? _newCoverUrl;
  bool _uploadingAvatar = false;
  bool _uploadingCover = false;

  @override
  void initState() {
    super.initState();
    final session = ref.read(sessionControllerProvider);
    final user = session is SessionAuthenticated ? session.user : null;
    final profile = ref.read(profileProvider).value;
    _name = TextEditingController(
      text: profile?.displayName ?? user?.name ?? '',
    );
    _bio = TextEditingController(text: profile?.bio ?? '');
    _location = TextEditingController(text: profile?.location ?? '');
    _facebook = TextEditingController(
      text: profile?.socialLinks['facebook'] ?? '',
    );
    _instagram = TextEditingController(
      text: profile?.socialLinks['instagram'] ?? '',
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _location.dispose();
    _facebook.dispose();
    _instagram.dispose();
    super.dispose();
  }

  /// Picks an image, uploads it and keeps the URL until the user saves.
  Future<void> _changeImage({required bool avatar}) async {
    if (avatar ? _uploadingAvatar : _uploadingCover) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final picked = await ref.read(imagePickerServiceProvider).pickFromGallery();
    if (picked == null || !mounted) return;
    setState(() => avatar ? _uploadingAvatar = true : _uploadingCover = true);
    try {
      final url = await ref
          .read(mediaUploaderProvider)
          .uploadImage(picked.bytes, filename: picked.filename);
      if (!mounted) return;
      setState(() => avatar ? _newAvatarUrl = url : _newCoverUrl = url);
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(l10n.profileUploadFailed)));
    } finally {
      if (mounted) {
        setState(
          () => avatar ? _uploadingAvatar = false : _uploadingCover = false,
        );
      }
    }
  }

  String? _socialValidator(AppLocalizations l10n, String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    return isValidSocialUrl(text) ? null : l10n.profileSocialInvalid;
  }

  Map<String, String> _socialLinks() {
    final existing = ref.read(profileProvider).value?.socialLinks ?? const {};
    return {
      ...existing,
      'facebook': _facebook.text.trim(),
      'instagram': _instagram.text.trim(),
    }..removeWhere((_, v) => v.isEmpty);
  }

  Future<void> _save(AppLocalizations l10n) => submit(() async {
    final saved = await ref
        .read(profileRepositoryProvider)
        .update(
          ProfileUpdate(
            displayName: _name.text,
            bio: _bio.text,
            location: _location.text,
            avatarUrl: _newAvatarUrl,
            coverUrl: _newCoverUrl,
            socialLinks: _socialLinks(),
          ),
        );
    ref
        .read(sessionControllerProvider.notifier)
        .profileUpdated(
          displayName: saved.displayName ?? _name.text.trim(),
          avatarUrl: saved.avatarUrl,
        );
    ref.invalidate(profileProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.profileSaved)));
    context.popOr(Routes.profile);
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(sessionControllerProvider);
    final user = session is SessionAuthenticated ? session.user : null;
    final profile = ref.watch(profileProvider).value;
    return Scaffold(
      appBar: AppBar(leading: linkBack(context), title: Text(l10n.profileEdit)),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FormError(errorText),
              SubmitButton(
                key: const Key('edit-save'),
                label: l10n.commonSave,
                busy: busy,
                onPressed: () => _save(l10n),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _MediaHeader(
                  coverUrl: _newCoverUrl ?? profile?.coverUrl,
                  avatarUrl:
                      _newAvatarUrl ?? profile?.avatarUrl ?? user?.avatarUrl,
                  initial: (profile?.displayName ?? user?.displayName ?? '?')
                      .characters
                      .first
                      .toUpperCase(),
                  uploadingAvatar: _uploadingAvatar,
                  uploadingCover: _uploadingCover,
                  onCover: () => _changeImage(avatar: false),
                  onAvatar: () => _changeImage(avatar: true),
                ),
                const SizedBox(height: AppSpacing.xl),
                SectionCard(
                  title: l10n.profileSectionAbout,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    TextFormField(
                      key: const Key('edit-name'),
                      controller: _name,
                      maxLength: profileNameMax,
                      textInputAction: TextInputAction.next,
                      decoration: _field(
                        context,
                        l10n.profileName,
                        AppIcons.user,
                      ),
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? l10n.validationNameRequired
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      key: const Key('edit-location'),
                      controller: _location,
                      textInputAction: TextInputAction.next,
                      decoration: _field(
                        context,
                        l10n.profileLocation,
                        AppIcons.mapPin,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      key: const Key('edit-bio'),
                      controller: _bio,
                      maxLength: profileBioMax,
                      minLines: 3,
                      maxLines: 6,
                      decoration: _field(
                        context,
                        l10n.profileBio,
                        AppIcons.note,
                        tall: true,
                      ),
                    ),
                  ],
                ),
                SectionCard(
                  title: l10n.profileSocialLinks,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    TextFormField(
                      key: const Key('edit-facebook'),
                      controller: _facebook,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.next,
                      decoration: _field(
                        context,
                        l10n.profileFacebook,
                        AppIcons.facebookLogoFill,
                      ),
                      validator: (v) => _socialValidator(l10n, v),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      key: const Key('edit-instagram'),
                      controller: _instagram,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.done,
                      decoration: _field(
                        context,
                        l10n.profileInstagram,
                        AppIcons.instagramLogo,
                      ),
                      validator: (v) => _socialValidator(l10n, v),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cover photo with the avatar overlapping its bottom edge; each has a
/// small camera button that opens the gallery.
class _MediaHeader extends StatelessWidget {
  const _MediaHeader({
    required this.coverUrl,
    required this.avatarUrl,
    required this.initial,
    required this.uploadingAvatar,
    required this.uploadingCover,
    required this.onCover,
    required this.onAvatar,
  });

  final String? coverUrl;
  final String? avatarUrl;
  final String initial;
  final bool uploadingAvatar;
  final bool uploadingCover;
  final VoidCallback onCover;
  final VoidCallback onAvatar;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return SizedBox(
      height: 190,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            bottom: 40,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.hero),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  // No cover yet: the soft orange used for missing photos.
                  color: colors.brandSoft,
                  image: coverUrl == null
                      ? null
                      : DecorationImage(
                          image: NetworkImage(coverUrl!),
                          fit: BoxFit.cover,
                        ),
                ),
                child: uploadingCover ? const LoadingView() : null,
              ),
            ),
          ),
          Positioned(
            right: AppSpacing.sm,
            top: AppSpacing.sm,
            child: RoundIconButton(
              floating: true,
              size: 44,
              key: const Key('change-cover'),
              tooltip: l10n.profileChangeCover,
              icon: const Icon(AppIcons.camera),
              onPressed: onCover,
            ),
          ),
          Positioned(
            left: AppSpacing.lg,
            bottom: 0,
            child: Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.background,
                  ),
                  child: CircleAvatar(
                    radius: 44,
                    backgroundColor: colors.border,
                    foregroundColor: colors.foreground,
                    backgroundImage: avatarUrl == null
                        ? null
                        : NetworkImage(avatarUrl!),
                    child: uploadingAvatar
                        ? const CircularProgressIndicator()
                        : (avatarUrl == null
                              ? Text(
                                  initial,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.headlineMedium,
                                )
                              : null),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.background, width: 2),
                    ),
                    child: RoundIconButton(
                      key: const Key('change-avatar'),
                      size: 32,
                      tooltip: l10n.profileChangeAvatar,
                      icon: const Icon(AppIcons.camera),
                      onPressed: onAvatar,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
