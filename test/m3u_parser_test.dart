import 'package:flutter_test/flutter_test.dart';
import 'package:iptv/features/channels/data/m3u_parser.dart';

void main() {
  test('解析频道元数据并仅保留同一频道的第一条地址', () {
    const content = '''#EXTM3U
#EXTINF:-1 tvg-id="CCTV1" tvg-logo="https://example.com/cctv1.png" group-title="央视",CCTV 1 综合
http://example.com/live/one
#EXTINF:-1 tvg-id="CCTV1" tvg-logo="https://example.com/cctv1.png" group-title="央视",CCTV 1 综合
http://example.com/live/two
''';

    final channels = const M3uParser().parse(content: content);

    expect(channels, hasLength(1));
    expect(channels.first.name, 'CCTV 1 综合');
    expect(channels.first.group, '央视');
    expect(channels.first.logoUrl, 'https://example.com/cctv1.png');
    expect(channels.first.url, 'http://example.com/live/one');
  });

  test('忽略注释、无元数据地址和重复频道条目', () {
    const content = '''#EXTM3U
http://example.com/orphan
#EXTINF:-1 group-title="本地",测试频道
#EXTVLCOPT:http-user-agent=IPTV
http://example.com/live
#EXTINF:-1 group-title="本地",测试频道
http://example.com/live
''';

    final channels = const M3uParser().parse(content: content);

    expect(channels, hasLength(1));
    expect(channels.first.tvgId, isEmpty);
    expect(channels.first.url, 'http://example.com/live');
  });
}
