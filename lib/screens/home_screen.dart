import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/proxy_server.dart';
import '../services/proxy_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ProxyService _proxyService = ProxyService();

  List<ProxyServer> _servers = [];
  ProxyServer? _activeServer;
  String _dataSource = 'loading';
  bool _isLoading = true;
  bool _isPinging = false;

  static const Color _telegramBlue = Color(0xFF24A1DE);
  static const Color _bgDark = Color(0xFF0A101D);
  static const Color _cardDark = Color(0xFF121C30);
  static final Uri _telegramSupportUri = Uri.parse('https://t.me/iq89ss');
  static final Uri _whatsappSupportUri = Uri.parse('https://wa.me/989958140863');

  @override
  void initState() {
    super.initState();
    _loadAndPingServers();
  }

  Future<void> _loadAndPingServers() async {
    setState(() {
      _isLoading = true;
      _isPinging = true;
    });

    final result = await _proxyService.fetchServers();
    if (!mounted) return;

    setState(() {
      _servers = result.servers;
      _dataSource = result.source;
      _isLoading = false;
    });

    final sorted = await _proxyService.pingAndSortServers(_servers);
    if (!mounted) return;

    setState(() {
      _servers = sorted;
      _isPinging = false;
    });
  }

  Future<void> _quickConnectBest() async {
    if (_servers.isEmpty) {
      _showSnack('لا توجد سيرفرات متاحة حالياً. جرّب التحديث.');
      return;
    }

    if (_isPinging) {
      _showSnack('جاري فحص سرعة السيرفرات، انتظر لحظة...');
      return;
    }

    final reachable = _servers.where((s) => s.isReachable).toList();
    final best = reachable.isNotEmpty ? reachable.first : _servers.first;
    await _connectToServer(best);
  }

  Future<void> _connectToServer(ProxyServer server) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.send_rounded, color: _telegramBlue),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'تفعيل البروكسي في تيليجرام',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'السيرفر المختار: ${server.name}',
              style: const TextStyle(
                color: _telegramBlue,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _telegramBlue.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _telegramBlue.withValues(alpha: 0.3)),
              ),
              child: const Text(
                'بعد الضغط على اتصال، ستفتح نافذة تيليجرام، فقط اضغط على زر (اتصال بالبروكسي / Connect Proxy) بالأسفل.',
                style: TextStyle(fontSize: 14, height: 1.6),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: _telegramBlue),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.bolt_rounded, size: 18),
            label: const Text('اتصال الآن'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final launched = await _proxyService.launchProxy(server);
    if (!mounted) return;

    if (launched) {
      setState(() => _activeServer = server);
    } else {
      _showSnack('تعذر فتح تيليجرام. تأكد من تثبيت التطبيق أو المتصفح.');
    }
  }

  void _showAboutSecuritySheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.verified_user_rounded, color: _telegramBlue, size: 28),
                SizedBox(width: 10),
                Text(
                  'حول التطبيق والأمان',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'يعتمد التطبيق حصرياً على بروتوكول MTProto الرسمي المعتمد من شركة تيليجرام لتجاوز الحظر بأمان دون الحاجة إلى VPN يبطئ بقية التطبيقات.',
              style: TextStyle(fontSize: 14, height: 1.7, color: Colors.white70),
            ),
            const SizedBox(height: 12),
            const Text(
              '• الخصوصية الكاملة: التطبيق لا يجمع أي بيانات شخصية ولا يمكنه قراءة أو الوصول إلى محادثاتك أو ملفاتك.\n'
              '• اتصال مباشر: يتم تمرير إعدادات البروكسي مباشرة إلى تطبيق تيليجرام الرسمي.',
              style: TextStyle(fontSize: 13.5, height: 1.7, color: Colors.white70),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _telegramBlue),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('حسناً'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLiveSupportSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.support_agent_rounded, color: _telegramBlue, size: 28),
                  SizedBox(width: 10),
                  Text(
                    'الدعم الفني المباشر',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'اختر وسيلة التواصل المناسبة لك.',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _telegramBlue,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _launchSupportLink(_telegramSupportUri);
                  },
                  icon: const Icon(Icons.send_rounded),
                  label: const Text('تواصل عبر تيليكرام'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    foregroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _launchSupportLink(_whatsappSupportUri);
                  },
                  icon: const Icon(Icons.chat_rounded),
                  label: const Text('تواصل عبر واتساب'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _launchSupportLink(Uri uri) async {
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) return;
      if (!launched) {
        _showSnack('تعذر فتح رابط الدعم. حاول مرة أخرى.');
      }
    } on PlatformException {
      if (mounted) {
        _showSnack('تعذر فتح رابط الدعم. حاول مرة أخرى.');
      }
    }
  }

  void _shareApp() {
    Share.share(
      'تطبيق سلام بروكسي — لفتح وتجاوز حظر تيليجرام بضغطة زر عبر بروكسيات MTProto الرسمية والسريعة!',
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  Color _pingColor(int? ping) {
    if (ping == null) return Colors.white54;
    if (ping < 0) return const Color(0xFFEF4444);
    if (ping <= 180) return const Color(0xFF10B981);
    if (ping <= 400) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  String _sourceLabel() {
    switch (_dataSource) {
      case 'firebase':
        return 'محدّث عبر السحابة';
      case 'cache':
        return 'محفوظ محلياً';
      case 'fallback':
        return 'القائمة الاحتياطية';
      default:
        return 'جاري التحميل...';
    }
  }

  @override
  Widget build(BuildContext context) {
    final onlineCount = _servers.where((s) => s.isReachable).length;
    final bestPing = _servers
        .where((s) => s.isReachable)
        .map((s) => s.pingMs!)
        .fold<int?>(null, (prev, p) => prev == null || p < prev ? p : prev);

    return Scaffold(
      backgroundColor: _bgDark,
      appBar: AppBar(
        backgroundColor: _bgDark,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: _telegramBlue.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.asset(
                  'assets/logo.png',
                  width: 30,
                  height: 30,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'سلام بروكسي',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'تحديث وفحص السرعة',
            onPressed: _isPinging ? null : _loadAndPingServers,
            icon: _isPinging
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: _telegramBlue),
                  )
                : const Icon(Icons.refresh_rounded, color: _telegramBlue),
          ),
          IconButton(
            tooltip: 'مشاركة التطبيق',
            onPressed: _shareApp,
            icon: const Icon(Icons.share_rounded),
          ),
          IconButton(
            tooltip: 'حول التطبيق والأمان',
            onPressed: _showAboutSecuritySheet,
            icon: const Icon(Icons.shield_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: _telegramBlue,
        onRefresh: _loadAndPingServers,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  children: [
                    // بطاقة حالة الاتصال
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _cardDark,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _activeServer != null
                              ? const Color(0xFF10B981).withValues(alpha: 0.5)
                              : _telegramBlue.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _activeServer != null
                                  ? const Color(0xFF10B981)
                                  : _telegramBlue,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _activeServer != null
                                      ? 'متصل بـ: ${_activeServer!.name}'
                                      : 'الحالة: جاهز للاتصال',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'السيرفرات النشطة: $onlineCount / ${_servers.length} • ${_sourceLabel()}'
                                  '${bestPing != null ? ' • أسرع استجابة: $bestPing ms' : ''}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Colors.white60,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 28),

                    // زر الاتصال الدائري الكبير في المنتصف
                    GestureDetector(
                      onTap: _isLoading ? null : _quickConnectBest,
                      child: Container(
                        width: 190,
                        height: 190,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF2AABEE), Color(0xFF1A7AB8)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _telegramBlue.withValues(alpha: 0.35),
                              blurRadius: 28,
                              spreadRadius: 4,
                            ),
                          ],
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                            width: 4,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _isPinging ? Icons.radar_rounded : Icons.bolt_rounded,
                              size: 54,
                              color: Colors.white,
                            ),
                            const SizedBox(height: 8),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 18),
                              child: Text(
                                'اتصال سريع\nبأفضل سيرفر',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'قائمة السيرفرات المتاحة',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        TextButton.icon(
                          onPressed: _shareApp,
                          icon: const Icon(Icons.share_rounded, size: 16),
                          label: const Text('مشاركة التطبيق'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: _telegramBlue),
                ),
              )
            else if (_servers.isEmpty)
              const SliverFillRemaining(
                child: Center(
                  child: Text('لا توجد سيرفرات متاحة حالياً'),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList.separated(
                  itemCount: _servers.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final server = _servers[index];
                    final isConnected = _activeServer?.id == server.id;
                    final pingColor = _pingColor(server.pingMs);

                    final pingText = server.pingMs == null
                        ? 'جاري الفحص...'
                        : server.pingMs! < 0
                            ? 'غير متاح'
                            : '${server.pingMs} ms';

                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: _cardDark,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isConnected
                              ? const Color(0xFF10B981)
                              : Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: pingColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(Icons.public_rounded, color: pingColor, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  server.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: pingColor.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        pingText,
                                        style: TextStyle(
                                          color: pingColor,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      isConnected ? 'متصل' : 'متاح',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isConnected
                                            ? const Color(0xFF10B981)
                                            : Colors.white54,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: isConnected
                                  ? const Color(0xFF10B981)
                                  : _telegramBlue,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => _connectToServer(server),
                            child: Text(isConnected ? 'متصل' : 'تفعيل'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _showLiveSupportSheet,
                    icon: const Icon(Icons.support_agent_rounded),
                    label: const Text('الدعم المباشر'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _telegramBlue,
                      side: BorderSide(color: _telegramBlue.withValues(alpha: 0.5)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
