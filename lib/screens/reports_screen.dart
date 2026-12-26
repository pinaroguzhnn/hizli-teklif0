import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _selectedPeriod = "Bu Ay"; // "Bu Ay" veya "Tüm Zamanlar"
  String _myUsername = "";

  final User? _currentUser = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _loadMyUsername();
  }

  Future<void> _loadMyUsername() async {
    if (_currentUser == null) return;
    String fallback = (_currentUser.email ?? 'kullanici').split('@').first.toLowerCase();

    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(_currentUser.uid).get();
      if (doc.exists && doc.data()?['username'] != null && doc.data()!['username'].toString().isNotEmpty) {
        if (mounted) {
          setState(() => _myUsername = doc.data()!['username'].toString().toLowerCase());
        }
        return;
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _myUsername = fallback);
    }
  }

  double _parseAmount(dynamic raw) {
    if (raw is int) return raw.toDouble();
    if (raw is double) return raw;
    if (raw is String) return double.tryParse(raw.replaceAll(',', '.')) ?? 0.0;
    return 0.0;
  }

  String _formatCurrency(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2);
  }

  String _getInitials(String name) {
    List<String> words = name.trim().split(RegExp(r'\s+'));
    if (words.isEmpty || words[0].isEmpty) return "HT";
    if (words.length == 1) return words[0][0].toUpperCase();
    return "${words[0][0]}${words[1][0]}".toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    const Color darkBlue = Color(0xFF0B2545);
    const Color topBgColor = Color(0xFFF2F5F2);
    const Color tealColor = Color(0xFF60BDB0);

    final String myUid = _currentUser?.uid ?? '';
    final DateTime now = DateTime.now();

    return Scaffold(
      backgroundColor: Colors.white,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('offers').snapshots(),
        builder: (context, snapshot) {
          final allDocs = snapshot.data?.docs ?? [];

          // Sadece kullanıcının gönderdiği veya kendisine gelen teklifleri filtrele
          final myOffers = allDocs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final String uid = (data['userId'] ?? '').toString();
            final String recipient = (data['recipientUsername'] ?? '').toString().toLowerCase();
            final bool isMine = (uid == myUid) || (_myUsername.isNotEmpty && recipient == _myUsername);
            if (!isMine) return false;

            if (_selectedPeriod == "Bu Ay") {
              final Timestamp? ts = data['createdAt'] as Timestamp?;
              if (ts != null) {
                final date = ts.toDate();
                return date.year == now.year && date.month == now.month;
              }
            }
            return true;
          }).toList();

          // İstatistik Hesaplamaları
          int totalCount = myOffers.length;
          int approvedCount = 0;
          int pendingCount = 0;
          int rejectedCount = 0;
          double approvedIncome = 0.0;

          // Kategori bazlı kazanç haritası ("Neyden ne kazandın?")
          final Map<String, double> categoryEarnings = {};
          final Map<String, int> categoryJobCounts = {};

          // Daha önce çalışılan kişiler haritası
          final Map<String, Map<String, dynamic>> workedPeople = {};

          for (var doc in myOffers) {
            final data = doc.data() as Map<String, dynamic>;
            final String status = (data['status'] ?? 'Bekliyor').toString();
            final double amount = _parseAmount(data['amount']);
            final String category = (data['category'] ?? 'Genel').toString();
            final bool isSender = (data['userId'] ?? '') == myUid;

            if (status == "Onaylandı") {
              approvedCount++;
              approvedIncome += amount;
              categoryEarnings[category] = (categoryEarnings[category] ?? 0.0) + amount;
              categoryJobCounts[category] = (categoryJobCounts[category] ?? 0) + 1;
            } else if (status == "Reddedildi") {
              rejectedCount++;
            } else {
              pendingCount++;
            }

            // Karşı tarafı "Daha Önce Çalışılan Kişiler" listesine ekle
            final String otherUsername = isSender
                ? (data['recipientUsername'] ?? '').toString()
                : (data['senderUsername'] ?? '').toString();
            final String otherName = isSender
                ? (data['customerName'] ?? otherUsername).toString()
                : (data['senderName'] ?? otherUsername).toString();

            final String personKey = otherUsername.isNotEmpty ? otherUsername : otherName;
            if (personKey.isNotEmpty) {
              if (!workedPeople.containsKey(personKey)) {
                workedPeople[personKey] = {
                  'name': otherName,
                  'username': otherUsername,
                  'totalOffers': 0,
                  'approvedAmount': 0.0,
                };
              }
              workedPeople[personKey]!['totalOffers'] = (workedPeople[personKey]!['totalOffers'] as int) + 1;
              if (status == "Onaylandı") {
                workedPeople[personKey]!['approvedAmount'] =
                    (workedPeople[personKey]!['approvedAmount'] as double) + amount;
              }
            }
          }

          final int approvalRate = totalCount > 0 ? ((approvedCount / totalCount) * 100).round() : 0;

          // Kategorileri kazanca göre yüksekten düşüğe sırala
          final sortedCategories = categoryEarnings.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          // Çalışılan kişileri işlem hacmine göre sırala
          final peopleList = workedPeople.values.toList()
            ..sort((a, b) => (b['approvedAmount'] as double).compareTo(a['approvedAmount'] as double));

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Üst Başlık Alanı
                Container(
                  color: topBgColor,
                  padding: const EdgeInsets.only(top: 50, left: 24, right: 24, bottom: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const SizedBox(width: 28),
                      const Text(
                        "Raporlar & Kazanç",
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: darkBlue),
                      ),
                      IconButton(
                        icon: const Icon(Icons.notifications_none, size: 28, color: darkBlue),
                        onPressed: () {},
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Dönem Seçici (Bu Ay / Tüm Zamanlar)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black26),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedPeriod,
                            icon: const Icon(Icons.keyboard_arrow_down, color: darkBlue),
                            items: const [
                              DropdownMenuItem(value: "Bu Ay", child: Text("Bu Ay", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                              DropdownMenuItem(value: "Tüm Zamanlar", child: Text("Tüm Zamanlar", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _selectedPeriod = val);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 3'lü Gerçek İstatistik Kartları
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatCard(
                              "Toplam Teklif",
                              Icons.insert_drive_file_outlined,
                              "$totalCount",
                              "$_selectedPeriod\nişlem adedi",
                              darkBlue,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildStatCard(
                              "Onaylanan Gelir",
                              Icons.account_balance_wallet_outlined,
                              "₺${_formatCurrency(approvedIncome)}",
                              "Onaylanan işlerden\nelde edilen kazanç",
                              const Color(0xFF4CAF50),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildStatCard(
                              "Onay Oranı",
                              Icons.check_circle_outline,
                              "%$approvalRate",
                              "$approvedCount onaylı /\n$totalCount toplam teklif",
                              tealColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Dinamik Teklif Durumu Halka Grafiği
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black26),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Teklif Durumu Dağılımı",
                              style: TextStyle(color: darkBlue, fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            const SizedBox(height: 20),
                            if (totalCount == 0)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 24.0),
                                child: Center(
                                  child: Text(
                                    "Bu dönemde henüz teklif verisi bulunmuyor.",
                                    style: TextStyle(color: Colors.black54, fontSize: 13),
                                  ),
                                ),
                              )
                            else
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: [
                                  SizedBox(
                                    width: 140,
                                    height: 140,
                                    child: CustomPaint(
                                      painter: DonutChartPainter(
                                        approved: approvedCount,
                                        pending: pendingCount,
                                        rejected: rejectedCount,
                                      ),
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildLegendRow(const Color(0xFF7CB342), "Onaylandı ($approvedCount)"),
                                      _buildLegendRow(darkBlue, "Bekliyor ($pendingCount)"),
                                      _buildLegendRow(const Color(0xFFE57373), "Reddedildi ($rejectedCount)"),
                                    ],
                                  ),
                                ],
                              ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // KATEGORİ BAZLI KAZANÇ ("NE İŞ YAPTIN, NEYDEN NE KAZANDIN?")
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black26),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.work_outline, color: darkBlue, size: 20),
                                SizedBox(width: 8),
                                Text(
                                  "Kategori Bazlı Kazanç (Ne İş Yaptın?)",
                                  style: TextStyle(color: darkBlue, fontWeight: FontWeight.bold, fontSize: 15.5),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            if (sortedCategories.isEmpty)
                              const Text(
                                "Henüz onaylanmış bir iş kazancınız yok. Teklifler onaylandıkça hangi kategoriden ne kadar kazandığınız burada listelenecek.",
                                style: TextStyle(color: Colors.black54, fontSize: 13, height: 1.4),
                              )
                            else
                              ...sortedCategories.map((entry) {
                                final String catName = entry.key;
                                final double catAmount = entry.value;
                                final int jobCount = categoryJobCounts[catName] ?? 1;
                                final double ratio = approvedIncome > 0 ? (catAmount / approvedIncome) : 0.0;

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 14.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            "$catName ($jobCount iş)",
                                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: darkBlue),
                                          ),
                                          Text(
                                            "₺${_formatCurrency(catAmount)}",
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF4CAF50)),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: LinearProgressIndicator(
                                          value: ratio,
                                          minHeight: 8,
                                          backgroundColor: Colors.grey.shade200,
                                          valueColor: const AlwaysStoppedAnimation<Color>(tealColor),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // DAHA ÖNCE ÇALIŞTIĞIN KİŞİLER
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black26),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.handshake_outlined, color: darkBlue, size: 20),
                                SizedBox(width: 8),
                                Text(
                                  "Daha Önce Çalıştığın Kişiler",
                                  style: TextStyle(color: darkBlue, fontWeight: FontWeight.bold, fontSize: 15.5),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            if (peopleList.isEmpty)
                              const Text(
                                "Henüz karşılıklı teklif alışverişi yaptığınız bir kişi görünmüyor.",
                                style: TextStyle(color: Colors.black54, fontSize: 13),
                              )
                            else
                              ...peopleList.map((person) {
                                final String pName = person['name'] ?? 'Kullanıcı';
                                final String pUser = person['username'] ?? '';
                                final int offersCount = person['totalOffers'] ?? 0;
                                final double pAmount = person['approvedAmount'] ?? 0.0;

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF9F9F9),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: darkBlue,
                                        radius: 20,
                                        child: Text(
                                          _getInitials(pName),
                                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              pName,
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: darkBlue),
                                            ),
                                            Text(
                                              pUser.isNotEmpty ? "@$pUser • $offersCount teklif" : "$offersCount teklif",
                                              style: const TextStyle(fontSize: 12, color: Colors.black54),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            "₺${_formatCurrency(pAmount)}",
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: darkBlue),
                                          ),
                                          const Text(
                                            "Onaylı Hacim",
                                            style: TextStyle(fontSize: 10, color: Colors.black45),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(String title, IconData icon, String value, String subtitle, Color iconColor) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black26),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10.5, color: Colors.black87, fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: iconColor, size: 20),
              const SizedBox(width: 4),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 8.5, color: Colors.black54, height: 1.2),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendRow(Color color, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Colors.black87)),
        ],
      ),
    );
  }
}

class DonutChartPainter extends CustomPainter {
  final int approved;
  final int pending;
  final int rejected;

  DonutChartPainter({
    required this.approved,
    required this.pending,
    required this.rejected,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final int total = approved + pending + rejected;
    if (total == 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 34.0;
    final radius = (size.width - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    double startAngle = -pi / 2;

    void drawSlice(int count, Color color, Color textColor) {
      if (count <= 0) return;
      final double sweepAngle = 2 * pi * (count / total);
      paint.color = color;
      canvas.drawArc(rect, startAngle, sweepAngle, false, paint);

      final int pct = ((count / total) * 100).round();
      if (pct >= 8) {
        _drawText(canvas, center, radius, startAngle, sweepAngle, "%$pct", textColor);
      }
      startAngle += sweepAngle;
    }

    drawSlice(approved, const Color(0xFF7CB342), Colors.white);
    drawSlice(pending, const Color(0xFF0B2545), Colors.white);
    drawSlice(rejected, const Color(0xFFE57373), Colors.white);
  }

  void _drawText(Canvas canvas, Offset center, double radius, double startAngle, double sweepAngle, String text, Color textColor) {
    final angle = startAngle + (sweepAngle / 2);
    final x = center.dx + radius * cos(angle);
    final y = center.dy + radius * sin(angle);

    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: textColor, fontSize: 10, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();

    textPainter.paint(
      canvas,
      Offset(x - (textPainter.width / 2), y - (textPainter.height / 2)),
    );
  }

  @override
  bool shouldRepaint(covariant DonutChartPainter oldDelegate) {
    return oldDelegate.approved != approved || oldDelegate.pending != pending || oldDelegate.rejected != rejected;
  }
}