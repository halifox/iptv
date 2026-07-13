import 'package:iptv/features/channels/domain/iptv_channel.dart';

class M3uParser {
  const M3uParser();

  List<IptvChannel> parse({required String content}) {
    final channelsById = <String, IptvChannel>{};
    Map<String, String>? pendingAttributes;
    String? pendingName;

    for (final rawLine in content.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty) {
        continue;
      }

      if (line.startsWith('#EXTINF:')) {
        pendingAttributes = parseAttributes(line: line);
        pendingName = parseDisplayName(line: line);
        continue;
      }

      if (line.startsWith('#')) {
        continue;
      }

      if (pendingAttributes == null) {
        continue;
      }

      final attributes = pendingAttributes;
      final tvgId = attributes['tvg-id']?.trim() ?? '';
      final name = pendingName?.trim().isNotEmpty == true
          ? pendingName!.trim()
          : (tvgId.isEmpty ? '未命名频道' : tvgId);
      final group = attributes['group-title']?.trim().isNotEmpty == true
          ? attributes['group-title']!.trim()
          : '其他';
      final idPart = tvgId.isEmpty ? name : tvgId;
      final id = '$group::$idPart';
      final existing = channelsById[id];
      final duplicate = existing?.sources.any((source) => source.url == line);

      if (existing == null) {
        channelsById[id] = IptvChannel(
          id: id,
          name: name,
          tvgId: tvgId,
          logoUrl: attributes['tvg-logo']?.trim() ?? '',
          group: group,
          sources: [IptvSource(url: line, label: '线路 1')],
        );
      } else if (duplicate != true) {
        channelsById[id] = existing.copyWith(
          sources: [
            ...existing.sources,
            IptvSource(url: line, label: '线路 ${existing.sources.length + 1}'),
          ],
        );
      }

      pendingAttributes = null;
      pendingName = null;
    }

    return List.unmodifiable(channelsById.values);
  }

  Map<String, String> parseAttributes({required String line}) {
    final result = <String, String>{};
    final expression = RegExp(r'''([\w-]+)=(?:"([^"]*)"|([^,\s]+))''');
    for (final match in expression.allMatches(line)) {
      result[match.group(1)!] = match.group(2) ?? match.group(3) ?? '';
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
