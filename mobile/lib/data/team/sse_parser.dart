import 'dart:convert';

/// Akıştan okunan tek bir SSE kaydı.
class SseMessage {
  const SseMessage({this.id, required this.event, required this.data});

  final String? id;
  final String event;
  final String data;
}

/// SSE metnini kayıtlara ayırır. Yarım satırları ve yarım kayıtları sonraki
/// parçaya kadar tutar; `:` ile başlayan yorum satırlarını (ping) atar.
class SseParser {
  String _buffer = '';
  String? _id;
  String? _event;
  final List<String> _data = [];

  Iterable<SseMessage> add(String chunk) {
    _buffer += chunk;
    final out = <SseMessage>[];
    var start = 0;
    var i = 0;
    while (i < _buffer.length) {
      final c = _buffer.codeUnitAt(i);
      if (c == 0x0A || c == 0x0D) {
        // Sondaki \r, \r\n çiftinin ilk yarısı olabilir: sonraki parçayı bekle.
        final pendingCr = c == 0x0D && i + 1 >= _buffer.length;
        if (pendingCr) {
          break;
        }
        final line = _buffer.substring(start, i);
        if (c == 0x0D && _buffer.codeUnitAt(i + 1) == 0x0A) i++;
        i++;
        start = i;
        final message = _line(line);
        if (message != null) out.add(message);
      } else {
        i++;
      }
    }
    _buffer = _buffer.substring(start);
    return out;
  }

  SseMessage? _line(String line) {
    if (line.isEmpty) {
      if (_data.isEmpty) {
        _id = null;
        _event = null;
        return null;
      }
      final message = SseMessage(
        id: _id,
        event: _event ?? 'message',
        data: _data.join('\n'),
      );
      _id = null;
      _event = null;
      _data.clear();
      return message;
    }
    if (line.startsWith(':')) return null;
    final colon = line.indexOf(':');
    final field = colon < 0 ? line : line.substring(0, colon);
    var value = colon < 0 ? '' : line.substring(colon + 1);
    if (value.startsWith(' ')) value = value.substring(1);
    switch (field) {
      case 'id':
        _id = value;
      case 'event':
        _event = value;
      case 'data':
        _data.add(value);
    }
    return null;
  }
}

/// Ham baytları UTF-8 olarak çözüp (çok baytlı karakter parça sınırında
/// bölünse de) SSE kayıtlarına çevirir.
Stream<SseMessage> parseSse(Stream<List<int>> bytes) {
  final parser = SseParser();
  return utf8.decoder.bind(bytes).expand(parser.add);
}
