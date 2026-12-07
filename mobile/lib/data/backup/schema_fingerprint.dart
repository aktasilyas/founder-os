import 'dart:convert';
import 'dart:typed_data';

import 'package:founder_os/data/backup/sha256.dart';

/// Şema kimliği (YEDEK-T1). `sqlite_master` satırları yalnız veri olarak
/// okunur; tür, ad, tablo ve SQL metni sıralanıp özetlenir. SQLite'ın iç
/// nesneleri (`sqlite_sequence`, istatistik tabloları, SQL'siz otomatik
/// dizinler) dışarıda kalır; `sqlite_` adlı başka her nesne parmak izine girer
/// ve tabloda olmadığı için reddedilir.
///
/// Kodlama belirsizlik taşımaz: her alan ve her kayıt uzunluk önekiyle yazılır
/// (8 bayt, büyük uçlu), SQL'siz nesne ayrı bir etiketle. Böylece bir nesnenin
/// SQL metnine gömülen ayraç ya da kayıt başka bir nesnenin yokluğunu
/// gizleyemez.
String schemaFingerprint(Iterable<Map<String, Object?>> masterRows) {
  final entries = <List<int>>[];
  for (final r in masterRows) {
    final type = '${r['type']}';
    final name = '${r['name']}';
    final sql = r['sql'];
    if (_isInternal(type, name, sql)) continue;
    final e = BytesBuilder(copy: false);
    _field(e, type);
    _field(e, name);
    _field(e, '${r['tbl_name']}');
    if (sql == null) {
      e.addByte(0);
    } else {
      e.addByte(1);
      _field(e, '$sql');
    }
    entries.add(e.takeBytes());
  }
  entries.sort(_compareBytes);
  final out = BytesBuilder(copy: false);
  _length(out, entries.length);
  for (final e in entries) {
    _length(out, e.length);
    out.add(e);
  }
  return sha256Hex(out.takeBytes());
}

void _field(BytesBuilder b, String value) {
  final bytes = utf8.encode(value);
  _length(b, bytes.length);
  b.add(bytes);
}

void _length(BytesBuilder b, int n) {
  for (var shift = 56; shift >= 0; shift -= 8) {
    b.addByte((n >> shift) & 0xff);
  }
}

int _compareBytes(List<int> a, List<int> b) {
  final n = a.length < b.length ? a.length : b.length;
  for (var i = 0; i < n; i++) {
    if (a[i] != b[i]) return a[i] - b[i];
  }
  return a.length - b.length;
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
  1: {'221b71d0b2e9bba43b35a148376f6996892a046459501ce362dd63edd63d49e5'},
  2: {'85e54a1fa280750b4c63f04d208afe5cf73559dee867eb00a7d2846d5cbd65e5'},
  3: {'98f1483099548dbf65c9d17fe415c6bbc1774b5f2497f10d0ef6dc2033bd15bd'},
  4: {'580e2aa4fcbcaf9a85a13822b013ce28e697f68619908920450ca7b51b2fe130'},
  5: {'96763440be67c95dfd34e8e948e7e2dd63abac11c0db326c4d148f60a2d86c1b'},
};
