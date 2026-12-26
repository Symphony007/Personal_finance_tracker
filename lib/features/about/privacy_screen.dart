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
              'Your accounts, categories, transactions, and legacy keyword hints / pending detections tables live only on this phone in an encrypted SQLite database (SQLite3 Multiple Ciphers, chacha20). Encrypted safety copies (.bak) may be kept temporarily during recovery or future upgrades.',
              'Its random 256-bit key is encrypted inside Android SharedPreferences using a key protected by Android Keystore (separate from any PIN, with resetOnError disabled so transient errors fail closed instead of wiping keys).',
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
              'Intro video playback (ACCESS_NETWORK_STATE, WAKE_LOCK): added automatically by Android\'s Media3 video player library used to play the bundled intro video. Koshya makes no network requests and has no INTERNET permission in release builds.',
              'No broad storage permission: when exporting or restoring a backup, Android\'s system file picker grants access only to the single file you choose. Temporary encrypted cache copies created by the picker are cleared after reading on a best-effort basis.',
              'No INTERNET permission in release builds. (Debug and profile developer builds include it only for Flutter tools.)',
              'No SMS, contacts, camera, microphone, location, or notification permissions.',
            ],
          ),
          const _PrivacyDivider(),
          const _PrivacySection(
            iconName: 'download',
            title: 'Encrypted backups',
            points: [
              'A .koshya backup holds your accounts, categories, all transactions (including soft-deleted and voided records), refund links, legacy keyword hints, pending detections, your profile name, onboarding status, and a legacy "appearance": "dark" field for v1 compatibility. Restoring marks onboarding complete.',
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
              'App lock is off by default and locks on cold start and after 30 seconds in the background. Hide in recent apps is also off by default; when turned on, it hides the app-switcher preview and blocks screenshots.',
              'Biometric unlock uses Android\'s biometric prompt (including Class 2 / weak face or fingerprint on phones that offer it) to gate the app screen rather than decrypting the database key directly.',
              'They do not protect against a rooted or compromised phone, system-level malware, or someone watching while Koshya is already unlocked. Keep your phone\'s screen lock enabled.',
              'Your 6-digit PIN is stored only as a salted Argon2id hash wrapped by Android Keystore inside SharedPreferences. Repeated wrong PINs add increasing delays (up to 30 minutes); Koshya uses a monotonic clock in-session and persists delays across restarts (note: across a full reboot, timing relies on the device clock). Koshya never auto-erases your data.',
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
