import 'package:flutter_test/flutter_test.dart';
import 'package:iptv/features/channels/data/m3u_parser.dart';

void main() {
  test('按照 EXTINF 和地址的出现顺序线性解析频道', () {
    const content = '''#EXTM3U
#EXTINF:-1 tvg-id="CCTV1" tvg-logo="https://example.com/cctv1.png" group-title="央视",CCTV 1 综合
http://example.com/live/one
#EXTINF:-1 tvg-id="CCTV1" tvg-logo="https://example.com/cctv1.png" group-title="央视",CCTV 1 综合
http://example.com/live/two
''';

    final channels = const M3uParser().parse(content: content);

    expect(channels, hasLength(2));
    expect(channels.first.name, 'CCTV 1 综合');
    expect(channels.first.group, '央视');
    expect(channels.first.logoUrl, 'https://example.com/cctv1.png');
    expect(channels.first.url, 'http://example.com/live/one');
    expect(channels.last.url, 'http://example.com/live/two');
  });

  test('缺失的 EXTINF 属性使用空字符串', () {
    const content = '''#EXTM3U
#EXTINF:-1,测试频道
http://example.com/live
''';

    final channels = const M3uParser().parse(content: content);

    expect(channels, hasLength(1));
    expect(channels.first.tvgId, '');
    expect(channels.first.logoUrl, '');
    expect(channels.first.group, '');
    expect(channels.first.url, 'http://example.com/live');
  });
}
