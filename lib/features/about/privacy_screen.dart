import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:koshya/app/navigation_state.dart';
import 'package:koshya/ui/components/components.dart';
import 'package:koshya/ui/tokens/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Plain-language Privacy & honest limits screen (`More -> Privacy & honest limits`).
///
/// Every claim reflects the verified app code and release APK manifest.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(KoshyaTab.more.routePath);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    final media = MediaQuery.of(context);
    final topPad = math.max(
      KGlassMetrics.screenTopPad,
      media.padding.top + KSpace.md,
    );
    final bottomPad =
        KGlassMetrics.scrollBottomPadTsx + media.viewPadding.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(KSpace.xl, topPad, KSpace.xl, bottomPad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KBackBar(title: 'Privacy', onBack: () => _goBack(context)),
          const SizedBox(height: KSpace.sm),
          Text(
            'What Koshya stores, what it asks Android for, and what it cannot protect against.',
            style: KText.body.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: KSpace.xxl),
          const _PrivacySection(
            iconName: 'shield',
            title: 'Stays on this phone',
            points: [
              'Your accounts, categories, and transactions live only on this phone in an encrypted SQLite database (SQLite3 Multiple Ciphers, chacha20).',
              'Its random 256-bit key is stored in Android Keystore via secure storage, separate from any PIN.',
              'There are no accounts, no Koshya servers, no analytics, no crash-reporting SDKs, no ads, and no INTERNET permission in release builds. Fonts and icons are bundled inside the app.',
              'Basic non-financial settings (your profile name, onboarding status, last backup date, and Hide in recent apps) are kept separately as plain JSON in Koshya\'s private app folder.',
              'Android cloud backup and device-to-device transfer are both disabled (allowBackup="false", dataExtractionRules, and fullBackupContent exclude every storage domain). Use encrypted .koshya backups when moving phones.',
            ],
          ),
          const _PrivacyDivider(),
          const _PrivacySection(
            iconName: 'check',
            title: 'Permissions and why',
            points: [
              'Biometrics (USE_BIOMETRIC, plus legacy USE_FINGERPRINT for older Android): used only if you enable fingerprint or face unlock. Koshya never receives or stores your biometric data.',
              'No broad storage permission: when exporting or restoring a backup, Android\'s system file picker grants access only to the single file you choose.',
              'No INTERNET permission in release builds. (Debug and profile developer builds include it only for Flutter tools.)',
              'No SMS, contacts, camera, microphone, location, or notification permissions.',
            ],
          ),
          const _PrivacyDivider(),
          const _PrivacySection(
            iconName: 'download',
            title: 'Encrypted backups',
            points: [
              'A .koshya backup holds your accounts, categories, all transactions (including soft-deleted and voided records), refund links, legacy keyword hints, pending detections, your profile name, and onboarding status.',
              'It never contains your database key, PIN, PIN hash, or the Hide in recent apps setting.',
              'Encrypted with your passphrase using Argon2id and AES-256-GCM. A forgotten passphrase cannot be recovered.',
              'After you save a backup file, it sits wherever you chose to place it (a folder, cloud drive, or messaging app). That destination\'s own privacy and backup rules apply.',
            ],
          ),
          const _PrivacyDivider(),
          const _PrivacySection(
            iconName: 'lock',
            title: 'App lock & Hide in recent apps',
            points: [
              'App lock helps stop someone holding your unlocked phone from opening Koshya. Hide in recent apps blurs or hides the app-switcher preview and blocks screenshots.',
              'They do not protect against a rooted or compromised phone, system-level malware, or someone watching while Koshya is already unlocked. Keep your phone\'s screen lock enabled.',
              'Your 6-digit PIN is stored only as a salted Argon2id hash in Android Keystore. Repeated wrong PINs add increasing delays (up to 30 minutes) that survive restarts; Koshya never auto-erases your data.',
            ],
          ),
          const _PrivacyDivider(),
          const _PrivacySection(
            iconName: 'trash',
            title: 'What deletes data & forgotten PIN',
            points: [
              'Clearing Koshya\'s app data or uninstalling the app permanently removes the encrypted database, its Keystore key, your app lock, and settings on this phone.',
              'If you forget your PIN and biometrics fail, the only way back in is to clear app data (or reinstall) and restore an encrypted .koshya backup with its passphrase. Restoring replaces current data, and after clearing app data, app lock starts off.',
            ],
          ),
        ],
      ),
    );
  }
}

class _PrivacyDivider extends StatelessWidget {
  const _PrivacyDivider();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(height: KSpace.lg);
  }
}

class _PrivacySection extends StatelessWidget {
  const _PrivacySection({
    required this.iconName,
    required this.title,
    required this.points,
  });

  final String iconName;
  final String title;
  final List<String> points;

  @override
  Widget build(BuildContext context) {
    final p = context.kColors;
    return KGlassControlSurface(
      borderRadius: BorderRadius.circular(KRadius.card),
      padding: const EdgeInsets.all(KSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              KIcon(iconName, size: KSpace.lg, color: p.textSecondary),
              const SizedBox(width: KSpace.sm),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: KText.sectionTitle.copyWith(color: p.ink),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: KSpace.md),
          for (var i = 0; i < points.length; i++) ...[
            if (i > 0) const SizedBox(height: KSpace.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('·', style: KText.body.copyWith(color: p.textSecondary)),
                const SizedBox(width: KSpace.sm),
                Expanded(
                  child: Text(
                    points[i],
                    style: KText.body.copyWith(color: p.textSecondary),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
