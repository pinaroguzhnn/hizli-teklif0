import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DigitalCardScreen extends StatefulWidget {
  const DigitalCardScreen({super.key});

  @override
  State<DigitalCardScreen> createState() => _DigitalCardScreenState();
}

class _DigitalCardScreenState extends State<DigitalCardScreen> {
  static const Color _darkBlue = Color(0xFF0B2545);
  static const Color _tealColor = Color(0xFF60BDB0);

  final User? _currentUser = FirebaseAuth.instance.currentUser;

  String _name = "";
  String _username = "";
  String _title = "Freelancer / Uzman";
  String _email = "";
  String _phone = "";
  String _city = "Türkiye";
  String _bio = "";
  bool _loadingProfile = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = _currentUser;
    if (user == null) {
      if (mounted) setState(() => _loadingProfile = false);
      return;
    }

    final fallbackName = (user.displayName != null && user.displayName!.trim().isNotEmpty)
        ? user.displayName!.trim()
        : (user.email?.split('@').first ?? 'Kullanıcı');
    final fallbackUsername = (user.email ?? 'kullanici').split('@').first.toLowerCase();

    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final data = doc.data() ?? {};
      if (mounted) {
        setState(() {
          _name = (data['name'] ?? fallbackName).toString();
          _username = (data['username'] ?? fallbackUsername).toString().toLowerCase();
          _title = (data['title'] ?? data['role'] ?? 'Freelancer / Danışman').toString();
          _email = (data['email'] ?? user.email ?? '').toString();
          _phone = (data['phone'] ?? '').toString();
          _city = (data['city'] ?? 'Türkiye').toString();
          _bio = (data['bio'] ?? '').toString();
          _loadingProfile = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _name = fallbackName;
          _username = fallbackUsername;
          _email = user.email ?? '';
          _loadingProfile = false;
        });
      }
    }
  }

  String _formatPrice(dynamic amount) {
    double value = 0.0;
    if (amount is int) value = amount.toDouble();
    if (amount is double) value = amount;
    if (amount is String) value = double.tryParse(amount.replaceAll(',', '.')) ?? 0.0;
    return value == value.roundToDouble() ? value.toInt().toString() : value.toStringAsFixed(0);
  }

  void _copyShareSummary({
    required int totalOffers,
    required int approvedCount,
    required String topCategory,
  }) {
    final summary = [
      'Hızlı Teklif — Dijital Kartvizit',
      if (_name.isNotEmpty) 'Ad Soyad: $_name',
      if (_username.isNotEmpty) 'Kullanıcı: @$_username',
      'Uzmanlık: $_title',
      'İş Özeti: $approvedCount onaylı iş / $totalOffers teklif',
      if (topCategory.isNotEmpty) 'Öne Çıkan Alan: $topCategory',
      if (_email.isNotEmpty) 'E-posta: $_email',
    ].join('\n');

    Clipboard.setData(ClipboardData(text: summary));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Kartvizit ve iş özeti panoya kopyalandı.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String myUid = _currentUser?.uid ?? '';
    final String displayName = _name.trim().isNotEmpty ? _name.trim() : 'Kullanıcı';
    final String handle = _username.trim().isNotEmpty ? '@${_username.trim()}' : '@kullanici';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: _darkBlue,
        title: const Text(
          'Dijital Kartvizitim',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
        ),
      ),
      body: _loadingProfile
          ? const Center(child: CircularProgressIndicator(color: _darkBlue))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('offers').snapshots(),
              builder: (context, snapshot) {
                final docs = snapshot.data?.docs ?? [];

                final userOffers = docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final String uid = (data['userId'] ?? '').toString();
                  final String senderUid = (data['senderUid'] ?? '').toString();
                  final String recipient = (data['recipientUsername'] ?? '').toString().toLowerCase();
                  final String sender = (data['senderUsername'] ?? '').toString().toLowerCase();

                  final bool uidMatch = myUid.isNotEmpty && (uid == myUid || senderUid == myUid);
                  final bool userMatch = _username.isNotEmpty && (recipient == _username || sender == _username);
                  return uidMatch || userMatch;
                }).toList();

                int totalOffers = userOffers.length;
                int approvedCount = 0;
                double approvedVolume = 0.0;
                final Map<String, int> categoryTotal = {};
                final Map<String, int> categoryApproved = {};

                for (final doc in userOffers) {
                  final data = doc.data() as Map<String, dynamic>;
                  final String status = (data['status'] ?? 'Bekliyor').toString();
                  final String rawCat = (data['category'] ?? '').toString().trim();
                  final String category = rawCat.isEmpty ? 'Diğer' : rawCat;

                  categoryTotal[category] = (categoryTotal[category] ?? 0) + 1;

                  if (status == 'Onaylandı') {
                    approvedCount++;
                    categoryApproved[category] = (categoryApproved[category] ?? 0) + 1;

                    final amt = data['amount'];
                    if (amt is int) approvedVolume += amt.toDouble();
                    if (amt is double) approvedVolume += amt;
                    if (amt is String) {
                      approvedVolume += double.tryParse(amt.replaceAll(',', '.')) ?? 0.0;
                    }
                  }
                }

                final int approvalRate = totalOffers > 0 ? ((approvedCount / totalOffers) * 100).round() : 0;

                final sortedCategories = categoryTotal.entries.toList()
                  ..sort((a, b) {
                    final appA = categoryApproved[a.key] ?? 0;
                    final appB = categoryApproved[b.key] ?? 0;
                    if (appB != appA) return appB.compareTo(appA);
                    return b.value.compareTo(a.value);
                  });

                final String topCategory = sortedCategories.isNotEmpty ? sortedCategories.first.key : '';

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Ana Kartvizit Kartı
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_darkBlue, Color(0xFF163A63)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: _darkBlue.withValues(alpha: 0.22),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 58,
                                  height: 58,
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Image.asset('assets/robot.png', fit: BoxFit.contain),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        displayName,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        handle,
                                        style: const TextStyle(color: _tealColor, fontSize: 13.5, fontWeight: FontWeight.w600),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _title,
                                        style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (_bio.trim().isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Text(
                                _bio.trim(),
                                style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                              ),
                            ],
                            const SizedBox(height: 16),
                            const Divider(color: Colors.white24, height: 1),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                if (_email.isNotEmpty)
                                  _buildMetaChip(Icons.mail_outline, _email),
                                if (_phone.isNotEmpty)
                                  _buildMetaChip(Icons.phone_outlined, _phone),
                                _buildMetaChip(Icons.location_on_outlined, _city),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Uygulama İçi İş Özeti Başlığı
                      const Text(
                        'Uygulama İçi İş Özeti',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _darkBlue),
                      ),
                      const SizedBox(height: 10),

                      Row(
                        children: [
                          Expanded(
                            child: _buildMetricBox(
                              label: 'Onaylanan İş',
                              value: '$approvedCount',
                              accent: const Color(0xFF166534),
                              bg: const Color(0xFFDCFCE7),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildMetricBox(
                              label: 'Toplam Teklif',
                              value: '$totalOffers',
                              accent: _darkBlue,
                              bg: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildMetricBox(
                              label: 'Onay Oranı',
                              value: '%$approvalRate',
                              accent: const Color(0xFF0F766E),
                              bg: const Color(0xFFE6FFFA),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.black12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Onaylanan İş Hacmi',
                              style: TextStyle(color: Colors.black54, fontSize: 13.5, fontWeight: FontWeight.w500),
                            ),
                            Text(
                              '₺${_formatPrice(approvedVolume)}',
                              style: const TextStyle(color: _darkBlue, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Alan / Kategori Kırılımı
                      const Text(
                        'Aktif Alanlar ve İş Geçmişi',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _darkBlue),
                      ),
                      const SizedBox(height: 10),

                      if (sortedCategories.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.black12),
                          ),
                          child: const Text(
                            'Henüz kategori bazlı teklif veya onaylanmış iş kaydı bulunmuyor.',
                            style: TextStyle(color: Colors.black54, fontSize: 13.5),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.black12),
                          ),
                          child: Column(
                            children: sortedCategories.map((entry) {
                              final String catName = entry.key;
                              final int catTotal = entry.value;
                              final int catApproved = categoryApproved[catName] ?? 0;
                              final double ratio = totalOffers > 0 ? (catTotal / totalOffers) : 0.0;

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            catName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                              color: _darkBlue,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '$catApproved onaylı • $catTotal teklif',
                                          style: const TextStyle(fontSize: 12, color: Colors.black54),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        value: ratio.clamp(0.05, 1.0),
                                        minHeight: 7,
                                        backgroundColor: const Color(0xFFE2E8F0),
                                        valueColor: const AlwaysStoppedAnimation<Color>(_tealColor),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      const SizedBox(height: 22),

                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: () => _copyShareSummary(
                            totalOffers: totalOffers,
                            approvedCount: approvedCount,
                            topCategory: topCategory,
                          ),
                          icon: const Icon(Icons.copy_outlined, color: Colors.white, size: 18),
                          label: const Text(
                            'Kartvizit ve İş Özetini Kopyala',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _darkBlue,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildMetaChip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: _tealColor),
        const SizedBox(width: 5),
        Text(text, style: const TextStyle(color: Colors.white, fontSize: 12)),
      ],
    );
  }

  Widget _buildMetricBox({
    required String label,
    required String value,
    required Color accent,
    required Color bg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: accent),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, color: Colors.black54, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
