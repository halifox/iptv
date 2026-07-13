class IptvChannel {
  const IptvChannel({
    required this.id,
    required this.name,
    required this.tvgId,
    required this.logoUrl,
    required this.group,
    required this.url,
  });

  final String id;
  final String name;
  final String tvgId;
  final String logoUrl;
  final String group;
  final String url;
}
