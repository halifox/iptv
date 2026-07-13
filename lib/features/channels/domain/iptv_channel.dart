class IptvChannel {
  const IptvChannel({
    required this.name,
    required this.tvgId,
    required this.logoUrl,
    required this.group,
    required this.url,
  });

  final String name;
  final String tvgId;
  final String logoUrl;
  final String group;
  final String url;
}
