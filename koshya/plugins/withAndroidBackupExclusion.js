const {
  withAndroidManifest,
  withDangerousMod,
  createRunOncePlugin,
} = require('expo/config-plugins');
const fs = require('fs');
const path = require('path');

const BACKUP_RULES_NAME = 'koshya_backup_rules';
const EXTRACTION_RULES_NAME = 'koshya_data_extraction_rules';

const FULL_BACKUP_CONTENT_XML = `<?xml version="1.0" encoding="utf-8"?>
<full-backup-content>
  <exclude domain="file" path="SQLite/koshya.db" />
  <exclude domain="file" path="SQLite/koshya.db-wal" />
  <exclude domain="file" path="SQLite/koshya.db-shm" />
  <exclude domain="file" path="SQLite/koshya.db.premigrate" />
  <exclude domain="database" path="koshya.db" />
  <exclude domain="database" path="koshya.db-wal" />
  <exclude domain="database" path="koshya.db-shm" />
  <exclude domain="sharedpref" path="SecureStore" />
</full-backup-content>
`;

const DATA_EXTRACTION_RULES_XML = `<?xml version="1.0" encoding="utf-8"?>
<data-extraction-rules>
  <cloud-backup>
    <exclude domain="file" path="SQLite/koshya.db" />
    <exclude domain="file" path="SQLite/koshya.db-wal" />
    <exclude domain="file" path="SQLite/koshya.db-shm" />
    <exclude domain="file" path="SQLite/koshya.db.premigrate" />
    <exclude domain="database" path="koshya.db" />
    <exclude domain="database" path="koshya.db-wal" />
    <exclude domain="database" path="koshya.db-shm" />
    <exclude domain="sharedpref" path="SecureStore" />
  </cloud-backup>
  <device-transfer>
    <exclude domain="file" path="SQLite/koshya.db" />
    <exclude domain="file" path="SQLite/koshya.db-wal" />
    <exclude domain="file" path="SQLite/koshya.db-shm" />
    <exclude domain="file" path="SQLite/koshya.db.premigrate" />
    <exclude domain="database" path="koshya.db" />
    <exclude domain="database" path="koshya.db-wal" />
    <exclude domain="database" path="koshya.db-shm" />
    <exclude domain="sharedpref" path="SecureStore" />
  </device-transfer>
</data-extraction-rules>
`;

/**
 * Excludes koshya.db, koshya.db-wal, koshya.db-shm, koshya.db.premigrate,
 * and SecureStore preferences from Android Auto Backup (API <= 30 & API >= 31).
 */
function withAndroidBackupExclusion(config) {
  config = withAndroidManifest(config, (cfg) => {
    const application = cfg.modResults.manifest.application?.[0];
    if (application && application.$) {
      application.$['android:allowBackup'] = 'false';
      application.$['android:fullBackupContent'] = `@xml/${BACKUP_RULES_NAME}`;
      application.$['android:dataExtractionRules'] = `@xml/${EXTRACTION_RULES_NAME}`;
    }
    return cfg;
  });

  config = withDangerousMod(config, [
    'android',
    async (cfg) => {
      const xmlDir = path.join(
        cfg.modRequest.platformProjectRoot,
        'app',
        'src',
        'main',
        'res',
        'xml'
      );
      fs.mkdirSync(xmlDir, { recursive: true });
      fs.writeFileSync(
        path.join(xmlDir, `${BACKUP_RULES_NAME}.xml`),
        FULL_BACKUP_CONTENT_XML,
        'utf8'
      );
      fs.writeFileSync(
        path.join(xmlDir, `${EXTRACTION_RULES_NAME}.xml`),
        DATA_EXTRACTION_RULES_XML,
        'utf8'
      );
      return cfg;
    },
  ]);

  return config;
}

module.exports = createRunOncePlugin(
  withAndroidBackupExclusion,
  'with-koshya-android-backup-exclusion',
  '1.0.0'
);
