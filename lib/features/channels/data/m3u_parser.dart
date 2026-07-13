import 'package:iptv/features/channels/domain/iptv_channel.dart';

class M3uParser {
  const M3uParser();

  List<IptvChannel> parse({required String content}) {
    final lines = content.split(RegExp(r'\r?\n'));
    final channels = <IptvChannel>[];

    for (var index = 0; index < lines.length; index++) {
      final metadata = lines[index].trim();
      if (!metadata.startsWith('#EXTINF:')) {
        continue;
      }

      final attributes = parseAttributes(line: metadata);
      channels.add(
        IptvChannel(
          id: index.toString(),
          name: parseDisplayName(line: metadata),
          tvgId: attributes['tvg-id'] ?? '',
          logoUrl: attributes['tvg-logo'] ?? '',
          group: attributes['group-title'] ?? '',
          url: lines[index + 1].trim(),
        ),
      );
    }

    return List.unmodifiable(channels);
  }

  Map<String, String> parseAttributes({required String line}) {
    final result = <String, String>{};
    final expression = RegExp(r'''([\w-]+)=(?:"([^"]*)"|([^,\s]+))''');
    for (final match in expression.allMatches(line)) {
      result[match.group(1) ?? ''] = match.group(2) ?? match.group(3) ?? '';
    }
    return result;
  }

  String parseDisplayName({required String line}) {
    var insideQuotes = false;
    for (var index = 0; index < line.length; index++) {
      final character = line[index];
      if (character == '"') {
        insideQuotes = !insideQuotes;
      } else if (character == ',' && !insideQuotes) {
        return line.substring(index + 1);
      }
    }
    return '';
  }
}
