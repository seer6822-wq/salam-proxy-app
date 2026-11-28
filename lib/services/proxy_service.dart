import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/proxy_server.dart';

class ProxyService {
  static const String _cacheKey = 'cached_mtproto_proxies_v1';

  /// قائمة سيرفرات افتراضية محلية (Fallback) تعمل عند تعذر الوصول لـ Firebase
  /// ملاحظة: استبدل بيانات السيرفرات أدناه أو أضف سيرفراتك الفعلية في Firestore مجموعة `proxies`
  static final List<ProxyServer> defaultFallbackProxies = [
    ProxyServer(
      id: 'fallback_ca_1',
      name: 'سيرفر كندا 1 (احتياطي)',
      host: '172.65.119.133',
      port: 25565,
      secret: 'ee104462821249bd7ac519130220c25d0963646e2e79656b74616e65742e636f6d',
      isActive: true,
    ),
    ProxyServer(
      id: 'fallback_nl_1',
      name: 'سيرفر هولندا 1 (احتياطي)',
      host: '89.124.95.185',
      port: 8443,
      secret: 'ee6403877430086085167456439119957338392e3132342e39352e313835',
      isActive: true,
    ),
    ProxyServer(
      id: 'fallback_nl_2',
      name: 'سيرفر هولندا 2 (احتياطي)',
      host: '89.19.217.206',
      port: 443,
      secret: '44f63df50ec68c8fa7d7ea1347ef6ea4',
      isActive: true,
    ),
  ];

  /// جلب السيرفرات من Firestore مع دعم التخزين المحلي والـ Fallback
  Future<({List<ProxyServer> servers, String source})> fetchServers() async {
    if (Firebase.apps.isNotEmpty) {
      try {
        final snapshot = await FirebaseFirestore.instance
            .collection('proxies')
            .where('isActive', isEqualTo: true)
            .get()
            .timeout(const Duration(seconds: 6));

        final remote = snapshot.docs
            .map((doc) => ProxyServer.fromFirestore(doc.id, doc.data()))
            .where((p) => p.host.isNotEmpty && p.secret.isNotEmpty)
            .toList();

        if (remote.isNotEmpty) {
          await _saveCache(remote);
          return (servers: remote, source: 'firebase');
        }
      } catch (_) {
        // الانتقال للكاش المحلي أو القائمة الافتراضية عند تعذر الاتصال بـ Firebase
      }
    }

    final cached = await _loadCache();
    if (cached.isNotEmpty) {
      return (servers: cached, source: 'cache');
    }

    return (servers: List<ProxyServer>.from(defaultFallbackProxies), source: 'fallback');
  }

  Future<void> _saveCache(List<ProxyServer> servers) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(servers.map((e) => e.toJson()).toList());
    await prefs.setString(_cacheKey, encoded);
  }

  Future<List<ProxyServer>> _loadCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => ProxyServer.fromJson(Map<String, dynamic>.from(e as Map)))
          .where((p) => p.isActive && p.host.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// فحص سرعة الاستجابة الفعلي (TCP Socket Ping) بالملي ثانية
  Future<int> measureTcpPing(String host, int port) async {
    final sw = Stopwatch()..start();
    Socket? socket;
    try {
      socket = await Socket.connect(
        host,
        port,
        timeout: const Duration(milliseconds: 2500),
      );
      sw.stop();
      return sw.elapsedMilliseconds;
    } catch (_) {
      return -1;
    } finally {
      socket?.destroy();
    }
  }

  /// فحص جميع السيرفرات وترتيبها من الأسرع إلى الأبطأ
  Future<List<ProxyServer>> pingAndSortServers(List<ProxyServer> servers) async {
    await Future.wait(
      servers.map((server) async {
        server.pingMs = await measureTcpPing(server.host, server.port);
      }),
    );

    final sorted = List<ProxyServer>.from(servers);
    sorted.sort((a, b) {
      final aOk = a.isReachable;
      final bOk = b.isReachable;
      if (aOk && !bOk) return -1;
      if (!aOk && bOk) return 1;
      if (!aOk && !bOk) return 0;
      return (a.pingMs ?? 9999).compareTo(b.pingMs ?? 9999);
    });
    return sorted;
  }

  /// فتح البروكسي في تطبيق تيليجرام الرسمي أو عبر رابط الويب الاحتياطي
  Future<bool> launchProxy(ProxyServer server) async {
    try {
      if (await canLaunchUrl(server.tgUri)) {
        final ok = await launchUrl(
          server.tgUri,
          mode: LaunchMode.externalApplication,
        );
        if (ok) return true;
      }
    } catch (_) {}

    try {
      return await launchUrl(
        server.httpsFallbackUri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}
