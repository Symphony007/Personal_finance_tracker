import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

bool _koshyaLicensesRegistered = false;

/// Registers the bundled font licences (SIL OFL 1.1) with Flutter's
/// [LicenseRegistry] so they appear inside the About screen's licence viewer.
///
/// Safe to call multiple times (registers once per process).
void registerKoshyaLicenses() {
  if (_koshyaLicensesRegistered) return;
  _koshyaLicensesRegistered = true;
  LicenseRegistry.addLicense(() async* {
    final geist = await rootBundle.loadString(
      'assets/fonts/licenses/Geist-OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(const <String>['Geist'], geist);

    final instrumentSerif = await rootBundle.loadString(
      'assets/fonts/licenses/InstrumentSerif-OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(const <String>[
      'Instrument Serif',
    ], instrumentSerif);
  });
}

/// Resets the registration guard for unit tests.
@visibleForTesting
void resetKoshyaLicensesGuardForTesting() {
  _koshyaLicensesRegistered = false;
}
