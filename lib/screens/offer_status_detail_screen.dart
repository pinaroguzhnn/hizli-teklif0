import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OfferStatusDetailScreen extends StatefulWidget {
  final String title;
  final String statusFilter; // "Tümü", "Bekliyor", "Onaylandı", "Reddedildi"
  final Color themeColor;

  const OfferStatusDetailScreen({
    super.key,
    required this.title,
    required this.statusFilter,
    required this.themeColor,
  });

  @override
  State<OfferStatusDetailScreen> createState() => _OfferStatusDetailScreenState();
}

class _OfferStatusDetailScreenState extends State<OfferStatusDetailScreen> {
  final String _myUid = FirebaseAuth.instance.currentUser?.uid ?? '';
  String _myUsername = '';
  bool _isLoadingUser = true;

  @override
  void initState() {
    super.initState();
    _loadMyUsername();
  }

  Future<void> _loadMyUsername() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoadingUser = false);
      return;
    }

    String fallback = (user.email ?? 'kullanici').split('@').first.toLowerCase();
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists && doc.data()?['username'] != null && doc.data()!['username'].toString().isNotEmpty) {
        if (mounted) {
          setState(() {
            _myUsername = doc.data()!['username'].toString().toLowerCase();
            _isLoadingUser = false;
          });
        }
        return;
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _myUsername = fallback;
        _isLoadingUser = false;
      });
    }
  }

  String _formatPrice(dynamic amount) {
    double value = 0.0;
    if (amount is int) value = amount.toDouble();
    if (amount is double) value = amount;
    if (amount is String) {
      value = double.tryParse(amount.replaceAll(',', '.')) ?? 0.0;
    }
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    const Color darkBlue = Color(0xFF0B2545);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: widget.themeColor,
        foregroundColor: Colors.white,
        title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: _isLoadingUser
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('offers').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allDocs = snapshot.data?.docs ?? [];
                final filteredDocs = allDocs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final String uid = (data['userId'] ?? '').toString();
                  final String recipientUsername =
                      (data['recipientUsername'] ?? '').toString().toLowerCase();
                  final bool isMine = (uid == _myUid) ||
                      (_myUsername.isNotEmpty && recipientUsername == _myUsername);
                  final String status = (data['status'] ?? 'Bekliyor').toString();

                  if (!isMine) return false;
                  if (widget.statusFilter == "Tümü") return true;
                  return status == widget.statusFilter;
                }).toList();

                if (filteredDocs.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        "${widget.title} kategorisinde henüz teklif bulunmuyor.",
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 15, color: Colors.black54),
                      ),
                    ),
                  );
                }

                double totalAmount = 0;
                for (var doc in filteredDocs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final amt = data['amount'];
                  if (amt is num) {
                    totalAmount += amt.toDouble();
                  } else if (amt is String) {
                    totalAmount += double.tryParse(amt.replaceAll(',', '.')) ?? 0.0;
                  }
                }

                return Column(
                  children: [
                    // Üst Özet Kutusu
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.black12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("Teklif Sayısı", style: TextStyle(fontSize: 12, color: Colors.black54)),
                              Text(
                                "${filteredDocs.length} Adet",
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: darkBlue),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text("Toplam Tutar", style: TextStyle(fontSize: 12, color: Colors.black54)),
                              Text(
                                "₺${_formatPrice(totalAmount)}",
                                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: widget.themeColor),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Detaylı Teklif Listesi
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: filteredDocs.length,
                        itemBuilder: (context, index) {
                          final data = filteredDocs[index].data() as Map<String, dynamic>;
                          final String offerTitle = (data['title'] ?? 'Teklif').toString();
                          final bool isSender = (data['userId'] ?? '') == _myUid;
                          final String personLabel = isSender
                              ? "Alıcı: ${data['customerName'] ?? ''} (@${data['recipientUsername'] ?? ''})"
                              : "Gönderen: ${data['senderName'] ?? ''} (@${data['senderUsername'] ?? ''})";
                          final String dueDate = (data['dueDate'] ?? 'Belirtilmedi').toString();
                          final String status = (data['status'] ?? 'Bekliyor').toString();
                          final String description = (data['description'] ?? '').toString();
                          final String price = _formatPrice(data['amount']);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.black12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        offerTitle,
                                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: darkBlue),
                                      ),
                                    ),
                                    Text(
                                      "₺$price",
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: darkBlue),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(personLabel, style: const TextStyle(fontSize: 13, color: Colors.black87)),
                                if (description.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(description, style: const TextStyle(fontSize: 12.5, color: Colors.black54)),
                                ],
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text("Teslim: $dueDate", style: const TextStyle(fontSize: 12, color: Colors.black45)),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: widget.themeColor.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        status,
                                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: widget.themeColor),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
