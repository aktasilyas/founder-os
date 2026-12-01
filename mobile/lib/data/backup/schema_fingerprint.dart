import 'dart:convert';

import 'package:founder_os/data/backup/sha256.dart';

/// Şema kimliği (YEDEK-T1). `sqlite_master` satırları yalnız veri olarak
/// okunur; tür, ad, tablo ve SQL metni sıralanıp özetlenir. SQLite'ın iç
/// nesneleri (`sqlite_sequence`, istatistik tabloları, SQL'siz otomatik
/// dizinler) dışarıda kalır; `sqlite_` adlı başka her nesne parmak izine girer
/// ve tabloda olmadığı için reddedilir.
String schemaFingerprint(Iterable<Map<String, Object?>> masterRows) {
  final entries = <String>[];
  for (final r in masterRows) {
    final type = '${r['type']}';
    final name = '${r['name']}';
    final sql = r['sql'];
    if (_isInternal(type, name, sql)) continue;
    entries.add(
      [
        type,
        name,
        '${r['tbl_name']}',
        sql == null ? '\u0002' : '$sql',
      ].join('\u0000'),
    );
  }
  entries.sort();
  return sha256Hex(utf8.encode(entries.join('\u0001')));
}

bool _isInternal(String type, String name, Object? sql) =>
    (type == 'table' && _internalTables.contains(name)) ||
    (type == 'index' && sql == null && name.startsWith('sqlite_autoindex_'));

const _internalTables = {
  'sqlite_sequence',
  'sqlite_stat1',
  'sqlite_stat2',
  'sqlite_stat3',
  'sqlite_stat4',
};

/// Kabul kümesi: her sürüm için, o sürüme temiz kurulumla ya da daha eski bir
/// sürümden gerçek geçiş adımlarıyla varılan şemaların parmak izleri. Koruma
/// testi (`schema_fingerprint_test.dart`, Y14) bu tabloyu her koşuda üretilmiş
/// şemalardan ve geçiş adımlarından yeniden üretir; şema değişip tablo
/// güncellenmezse kırılır. Her sürümde temiz kurulum ve geçişle varılan şema
/// aynı parmak izini verir (SQLite `IF NOT EXISTS`i saklamaz).
const acceptedSchemaFingerprints = <int, Set<String>>{
  1: {'3411f85ab01887545d088a62a8409d102795c8471027fced970f75629664f1d8'},
  2: {'bc50a9646ae2f74a925e003dab821ad7cd1a5a994422f89d50e2e24e40cf967e'},
  3: {'f3686e3e415377bf2a8bef3ab37d50c29e739f8e5176b7cac43cd44a4597ab5b'},
  4: {'b351beac6afcc9af7e46e07bcbbdb3e2844a4a52efe2ed5ae526016f2bc47c12'},
  5: {'cb93220be50f45332b372bf256f21b7310fc9acd48616bdaad1c06e7fef21702'},
};
