import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

// Yapıştırılan ya da paylaşılan metinden araştırma dosyası JSON'unu çıkarır.
// Metin ya düz JSON'dur ya da ajanın tüm yanıtıdır (açıklama + ```json
// bloğu + sonrası); ikinci durumda ilk blok alınır.

/// İçe alma sınırı: 1 MB, UTF-8 bayt olarak (web `fos` ile aynı).
const int maxBriefBytes = 1024 * 1024;

@immutable
sealed class Extraction {
  const Extraction();
}

final class Extracted extends Extraction {
  const Extracted(this.json);

  final Object? json;

  @override
  bool operator ==(Object other) =>
      other is Extracted &&
      const DeepCollectionEquality().equals(other.json, json);

  @override
  int get hashCode => const DeepCollectionEquality().hash(json);

  @override
  String toString() => 'Extracted($json)';
}

final class EmptyInput extends Extraction {
  const EmptyInput();

  @override
  bool operator ==(Object other) => other is EmptyInput;

  @override
  int get hashCode => (EmptyInput).hashCode;

  @override
  String toString() => 'EmptyInput()';
}

final class TooLarge extends Extraction {
  const TooLarge();

  @override
  bool operator ==(Object other) => other is TooLarge;

  @override
  int get hashCode => (TooLarge).hashCode;

  @override
  String toString() => 'TooLarge()';
}

final class NoJsonBlock extends Extraction {
  const NoJsonBlock();

  @override
  bool operator ==(Object other) => other is NoJsonBlock;

  @override
  int get hashCode => (NoJsonBlock).hashCode;

  @override
  String toString() => 'NoJsonBlock()';
}

final class InvalidJson extends Extraction {
  const InvalidJson();

  @override
  bool operator ==(Object other) => other is InvalidJson;

  @override
  int get hashCode => (InvalidJson).hashCode;

  @override
  String toString() => 'InvalidJson()';
}

const _bom = '﻿';

/// İlk ```json bloğu (büyük/küçük harf duyarsız); `jsonc` gibi etiketler
/// eşleşmez. Grup 1 bloğun içidir.
final _jsonBlock = RegExp(
  r'```json(?![A-Za-z0-9_])[^\n]*\n(.*?)```',
  caseSensitive: false,
  dotAll: true,
);

/// Sıra: BOM atılır → bayt sınırı → boş metin → düz JSON ya da ilk blok.
Extraction extractBriefJson(String raw) {
  // Windows PowerShell 5.1 UTF-8 dosyaları BOM ile yazar.
  final text = raw.startsWith(_bom) ? raw.substring(1) : raw;
  if (utf8.encode(text).length > maxBriefBytes) return const TooLarge();
  final trimmed = text.trim();
  if (trimmed.isEmpty) return const EmptyInput();
  final String source;
  if (trimmed.startsWith('{')) {
    source = trimmed;
  } else {
    final match = _jsonBlock.firstMatch(trimmed);
    if (match == null) return const NoJsonBlock();
    source = match.group(1)!;
  }
  try {
    return Extracted(jsonDecode(source));
  } on FormatException {
    return const InvalidJson();
  }
}
