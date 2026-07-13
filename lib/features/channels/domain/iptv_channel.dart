class IptvSource {
  const IptvSource({required this.url, required this.label});

  final String url;
  final String label;
}

class IptvChannel {
  const IptvChannel({
    required this.id,
    required this.name,
    required this.tvgId,
    required this.logoUrl,
    required this.group,
    required this.sources,
  });

  final String id;
  final String name;
  final String tvgId;
  final String logoUrl;
  final String group;
  final List<IptvSource> sources;

  IptvChannel copyWith({List<IptvSource>? sources}) {
    return IptvChannel(
      id: id,
      name: name,
      tvgId: tvgId,
      logoUrl: logoUrl,
      group: group,
      sources: sources ?? this.sources,
    );
  }
}
