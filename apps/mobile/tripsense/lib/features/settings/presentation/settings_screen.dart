import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/ui/app_dialog.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/empty_art.dart';
import '../../../core/ui/page_banner.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/sections.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../auth/data/auth_repository_impl.dart';
import '../../auth/presentation/auth_form_support.dart';
import '../../auth/presentation/session_controller.dart';
import '../../trips/presentation/trip_labels.dart';
import 'locale_controller.dart';
import 'theme_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _logoutAll(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(l10n.settingsLogoutAll),
        content: Text(l10n.settingsLogoutAllHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            key: const Key('confirm-logout-all'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.commonLogout),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(sessionControllerProvider.notifier).logoutAll();
    } on Object catch (e) {
      // The session stays as it was; show a safe, localized message.
      if (context.mounted) showFailureSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final session = ref.watch(sessionControllerProvider);
    final user = session is SessionAuthenticated ? session.user : null;
    final current =
        ref.watch(localeProvider)?.languageCode ??
        Localizations.localeOf(context).languageCode;
    final mode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(leading: linkBack(context), title: Text(l10n.navSettings)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          PageBanner(
            art: EmptyArtKind.waiting,
            title: l10n.settingsBannerTitle,
            body: l10n.settingsBannerBody,
          ),
          const SizedBox(height: AppSpacing.lg),
          _ChoiceSection(
            title: l10n.settingsTheme,
            child: Row(
              key: const Key('theme-picker'),
              spacing: AppSpacing.sm,
              children: [
                for (final option in [
                  (ThemeMode.system, l10n.settingsThemeSystem),
                  (ThemeMode.light, l10n.settingsThemeLight),
                  (ThemeMode.dark, l10n.settingsThemeDark),
                ])
                  Expanded(
                    child: _ThemeOption(
                      mode: option.$1,
                      label: option.$2,
                      selected: mode == option.$1,
                      onTap: () => ref
                          .read(themeModeProvider.notifier)
                          .select(option.$1),
                    ),
                  ),
              ],
            ),
          ),
          _ChoiceSection(
            key: const Key('language-picker'),
            title: l10n.settingsLanguage,
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                for (final option in [
                  ('vi', '🇻🇳', l10n.settingsLanguageVi),
                  ('en', '🇬🇧', l10n.settingsLanguageEn),
                ])
                  Expanded(
                    child: _ChoiceTile(
                      key: Key('settings-language-${option.$1}'),
                      visual: ExcludeSemantics(
                        child: Text(
                          option.$2,
                          style: const TextStyle(fontSize: 38, height: 1.1),
                        ),
                      ),
                      label: option.$3,
                      selected: current == option.$1,
                      onTap: () => ref
                          .read(localeProvider.notifier)
                          .select(Locale(option.$1)),
                    ),
                  ),
              ],
            ),
          ),
          SectionCard(
            title: l10n.settingsAccount,
            children: [
              if (user != null)
                SettingRow(
                  key: const Key('open-password'),
                  icon: AppIcons.lockKey,
                  title: l10n.settingsChangePassword,
                  onTap: () => showModalBottomSheet<void>(
                    context: context,
                    useRootNavigator: true,
                    isScrollControlled: true,
                    useSafeArea: true,
                    showDragHandle: true,
                    builder: (sheet) => Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.page,
                        0,
                        AppSpacing.page,
                        AppSpacing.lg + MediaQuery.viewInsetsOf(sheet).bottom,
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l10n.settingsChangePassword,
                              style: Theme.of(sheet).textTheme.titleLarge,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            if (user.hasPassword)
                              const _ChangePasswordForm()
                            else
                              Text(
                                l10n.settingsNoPassword,
                                key: const Key('no-password-note'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              SettingRow(
                key: const Key('chat-blocked'),
                icon: AppIcons.prohibit,
                title: l10n.chatBlockedUsers,
                onTap: () => context.push(Routes.chatBlocked),
              ),
              if (user != null)
                SettingRow(
                  key: const Key('logout-all'),
                  icon: AppIcons.devices,
                  titleColor: colors.destructive,
                  title: l10n.settingsLogoutAll,
                  onTap: () => _logoutAll(context, ref),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A titled row of choice tiles. No card around it: the tiles are the cards.
class _ChoiceSection extends StatelessWidget {
  const _ChoiceSection({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        child,
      ],
    ),
  );
}

/// A theme shown as its icon: a screen for "system", sun and moon for the rest.
class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.mode,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final ThemeMode mode;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _ChoiceTile(
      inkKey: Key('theme-${mode.name}'),
      visual: Icon(
        switch (mode) {
          ThemeMode.system => AppIcons.monitor,
          ThemeMode.light => AppIcons.sun,
          ThemeMode.dark => AppIcons.moon,
        },
        size: 38,
        color: selected ? colors.brandText : colors.mutedForeground,
      ),
      label: label,
      selected: selected,
      onTap: onTap,
    );
  }
}

/// One option of a setting, as a picture with its name under it.
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    super.key,
    this.inkKey,
    required this.visual,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key? inkKey;
  final Widget visual;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(AppRadius.card);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? colors.brandSoft : colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? colors.brandText : colors.border,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: inkKey,
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 4,
              vertical: AppSpacing.md,
            ),
            child: Column(
              children: [
                SizedBox(height: 46, child: Center(child: visual)),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: selected
                        ? colors.foreground
                        : colors.mutedForeground,
                    fontWeight: selected ? FontWeight.w700 : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChangePasswordForm extends ConsumerStatefulWidget {
  const _ChangePasswordForm();

  @override
  ConsumerState<_ChangePasswordForm> createState() =>
      _ChangePasswordFormState();
}

class _ChangePasswordFormState extends ConsumerState<_ChangePasswordForm>
    with SubmitMixin<_ChangePasswordForm> {
  final _current = TextEditingController();
  final _next = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _submit(AppLocalizations l10n) => submit(() async {
    await ref
        .read(authRepositoryProvider)
        .changePassword(
          currentPassword: _current.text,
          newPassword: _next.text,
        );
    if (!mounted) return;
    _current.clear();
    _next.clear();
    formKey.currentState?.reset();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.settingsPasswordChanged)));
  }, unauthorizedMessage: l10n.settingsPasswordWrong);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final validators = AuthValidators(l10n);
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('current-password'),
            controller: _current,
            obscureText: true,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.settingsCurrentPassword,
            ),
            validator: validators.requiredPassword,
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            key: const Key('new-password'),
            controller: _next,
            obscureText: true,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(labelText: l10n.settingsNewPassword),
            validator: validators.newPassword,
            onFieldSubmitted: (_) => _submit(l10n),
          ),
          const SizedBox(height: AppSpacing.lg),
          FormError(errorText),
          SubmitButton(
            key: const Key('change-password'),
            label: l10n.settingsChangePassword,
            busy: busy,
            onPressed: () => _submit(l10n),
          ),
        ],
      ),
    );
  }
}
