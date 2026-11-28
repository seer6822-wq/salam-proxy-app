class ProxyServer {
  final String id;
  final String name;
  final String host;
  final int port;
  final String secret;
  final bool isActive;
  int? pingMs; // null = لم يُفحص بعد، -1 = تعذر الوصول

  ProxyServer({
    required this.id,
    required this.name,
    required this.host,
    required this.port,
    required this.secret,
    required this.isActive,
    this.pingMs,
  });

  bool get isReachable => pingMs != null && pingMs! >= 0;

  Uri get tgUri => Uri.parse(
        'tg://proxy?server=${Uri.encodeComponent(host)}&port=$port&secret=${Uri.encodeComponent(secret)}',
      );

  Uri get httpsFallbackUri => Uri.parse(
        'https://t.me/proxy?server=${Uri.encodeComponent(host)}&port=$port&secret=${Uri.encodeComponent(secret)}',
      );

  factory ProxyServer.fromFirestore(String id, Map<String, dynamic> data) {
    return ProxyServer(
      id: id,
      name: (data['name'] ?? 'سيرفر غير مسمى').toString(),
      host: (data['host'] ?? '').toString().trim(),
      port: (data['port'] is int)
          ? data['port'] as int
          : int.tryParse(data['port']?.toString() ?? '443') ?? 443,
      secret: (data['secret'] ?? '').toString().trim(),
      isActive: data['isActive'] is bool ? data['isActive'] as bool : true,
    );
  }

  factory ProxyServer.fromJson(Map<String, dynamic> json) {
    return ProxyServer(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      host: (json['host'] ?? '').toString(),
      port: (json['port'] is int)
          ? json['port'] as int
          : int.tryParse(json['port']?.toString() ?? '443') ?? 443,
      secret: (json['secret'] ?? '').toString(),
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
      pingMs: json['pingMs'] as int?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'host': host,
        'port': port,
        'secret': secret,
        'isActive': isActive,
        'pingMs': pingMs,
      };
}
