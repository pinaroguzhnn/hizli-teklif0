import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'new_draft_screen.dart';
import 'offer_chat_screen.dart';

class OffersScreen extends StatefulWidget {
  final bool initialIncomingTab;
  final String initialFilter;

  const OffersScreen({
    super.key,
    this.initialIncomingTab = false,
    this.initialFilter = "Tümü",
  });

  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen> {
  final Color darkBlue = const Color(0xFF0B2545);
  final Color tealColor = const Color(0xFF60BDB0);

  final TextEditingController _searchController = TextEditingController();
  late bool _isIncomingTab;
  String selectedFilter = "Tümü";
  String _searchQuery = "";
  String _myUsername = "";

  final User? _currentUser = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _isIncomingTab = widget.initialIncomingTab;
    selectedFilter = widget.initialFilter;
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

  String _getUserDisplayName() {
    if (_currentUser == null) return "Kullanıcı";
    if (_currentUser.displayName != null && _currentUser.displayName!.trim().isNotEmpty) {
      return _currentUser.displayName!.split(' ').first;
    }
    if (_currentUser.email != null && _currentUser.email!.contains('@')) {
      String raw = _currentUser.email!.split('@').first;
      return raw[0].toUpperCase() + raw.substring(1);
    }
    return "Kullanıcı";
  }

  String _getInitials(String name) {
    List<String> words = name.trim().split(RegExp(r'\s+'));
    if (words.isEmpty || words[0].isEmpty) return "HT";
    if (words.length == 1) return words[0][0].toUpperCase();
    return "${words[0][0]}${words[1][0]}".toUpperCase();
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case "Tamamlandı":
        return const Color(0xFF81C784);
      case "Teslim Edildi":
        return const Color(0xFF90CAF9);
      case "Onaylandı":
        return const Color(0xFFA5D6A7);
      case "Reddedildi":
        return const Color(0xFFFFCDD2);
      case "Bekliyor":
      default:
        return const Color(0xFF94A3B8);
    }
  }

  String _formatPrice(dynamic amount) {
    double value = 0.0;
    if (amount is int) value = amount.toDouble();
    if (amount is double) value = amount;
    if (amount is String) value = double.tryParse(amount.replaceAll(',', '.')) ?? 0.0;

    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2);
  }

  Future<void> _updateOfferStatus(String docId, String newStatus) async {
    await FirebaseFirestore.instance.collection('offers').doc(docId).update({
      'status': newStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Teklif durumu '$newStatus' olarak güncellendi.")),
      );
    }
  }

  void _showAcceptTermsDialog({
    required String docId,
    required String terms,
    required String revisionLimit,
  }) {
    bool isAccepted = false;
    final String displayTerms = terms.trim().isNotEmpty
        ? terms.trim()
        : "Belirtilen teklif kapsamı, tutar ve teslim süresi çerçevesinde çalışma yapılacaktır.";
    final String displayRev = revisionLimit == "Sınırsız"
        ? "Sınırsız Revize"
        : "$revisionLimit Revize Hakkı";

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  Icon(Icons.assignment_turned_in_outlined, color: darkBlue, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Teklif Şartlarını Onayla",
                      style: TextStyle(color: darkBlue, fontWeight: FontWeight.bold, fontSize: 17),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: tealColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      "Revize Sınırı: $displayRev",
                      style: TextStyle(color: darkBlue, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      displayTerms,
                      style: const TextStyle(fontSize: 13, color: Colors.black87, height: 1.4),
                    ),
                  ),
                  const SizedBox(height: 10),
                  CheckboxListTile(
                    value: isAccepted,
                    onChanged: (val) => setDialogState(() => isAccepted = val ?? false),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    activeColor: const Color(0xFF4CAF50),
                    title: const Text(
                      "Yukarıdaki çalışma şartlarını okudum ve kabul ediyorum.",
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text("Vazgeç", style: TextStyle(color: Colors.black54)),
                ),
                ElevatedButton(
                  onPressed: isAccepted
                      ? () async {
                          Navigator.pop(dialogContext);
                          await FirebaseFirestore.instance
                              .collection('offers')
                              .doc(docId)
                              .update({
                            'status': 'Onaylandı',
                            'termsAccepted': true,
                            'termsAcceptedAt': FieldValue.serverTimestamp(),
                            'updatedAt': FieldValue.serverTimestamp(),
                          });
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Şartlar kabul edildi ve teklif onaylandı!"),
                              ),
                            );
                          }
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    disabledBackgroundColor: Colors.grey.shade300,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text(
                    "Onayla",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteOffer(String docId) async {
    await FirebaseFirestore.instance.collection('offers').doc(docId).delete();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Teklif silindi.")),
      );
    }
  }

  void _showEditOfferSheet({
    required String docId,
    required String currentTitle,
    required String currentAmount,
    required String currentDueDate,
    required String currentDescription,
  }) {
    final titleCtrl = TextEditingController(text: currentTitle);
    final amountCtrl = TextEditingController(text: currentAmount == '0' ? '' : currentAmount);
    final dateCtrl = TextEditingController(text: currentDueDate == 'Belirtilmedi' ? '' : currentDueDate);
    final descCtrl = TextEditingController(text: currentDescription);
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Teklifi Düzenle",
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: darkBlue),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                    const Text(
                      "Teklifiniz henüz beklemede olduğu için fiyat ve detayları güncelleyebilirsiniz.",
                      style: TextStyle(fontSize: 12.5, color: Colors.black54),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: "Teklif Başlığı",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: "Teklif Tutarı (₺)",
                        hintText: "Örn: 2500",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: dateCtrl,
                      readOnly: true,
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: sheetContext,
                          initialDate: DateTime.now().add(const Duration(days: 7)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          final d = picked.day.toString().padLeft(2, '0');
                          final m = picked.month.toString().padLeft(2, '0');
                          dateCtrl.text = "$d.$m.${picked.year}";
                        }
                      },
                      decoration: const InputDecoration(
                        labelText: "Son Teslim Tarihi",
                        suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: "Teklif Açıklaması",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: isSaving
                            ? null
                            : () async {
                                final title = titleCtrl.text.trim();
                                final parsedAmount = double.tryParse(
                                      amountCtrl.text.trim().replaceAll(',', '.'),
                                    ) ??
                                    0.0;

                                if (title.isEmpty) {
                                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                                    const SnackBar(content: Text("Lütfen teklif başlığını girin.")),
                                  );
                                  return;
                                }

                                setSheetState(() => isSaving = true);
                                try {
                                  await FirebaseFirestore.instance
                                      .collection('offers')
                                      .doc(docId)
                                      .update({
                                    'title': title,
                                    'amount': parsedAmount,
                                    'dueDate': dateCtrl.text.trim().isEmpty
                                        ? 'Belirtilmedi'
                                        : dateCtrl.text.trim(),
                                    'description': descCtrl.text.trim(),
                                    'updatedAt': FieldValue.serverTimestamp(),
                                  });

                                  if (sheetContext.mounted) {
                                    Navigator.pop(sheetContext);
                                  }
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text("Teklifiniz güncellendi!")),
                                    );
                                  }
                                } catch (e) {
                                  setSheetState(() => isSaving = false);
                                  if (sheetContext.mounted) {
                                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                                      SnackBar(content: Text("Hata: $e")),
                                    );
                                  }
                                }
                              },
                        icon: isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.save_outlined, color: Colors.white),
                        label: const Text(
                          "Değişiklikleri Kaydet",
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: tealColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showDeliverOfferSheet({
    required String docId,
    required String currentLink,
    required String currentNote,
  }) {
    final linkCtrl = TextEditingController(text: currentLink);
    final noteCtrl = TextEditingController(text: currentNote);
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "İşi Teslim Et",
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: darkBlue),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                    const Text(
                      "Proje linkini (GitHub, Figma, Drive vb.) ve teslim notunuzu yazarak işi karşı tarafa teslim edin.",
                      style: TextStyle(fontSize: 12.5, color: Colors.black54),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: linkCtrl,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: "Teslim Linki (Opsiyonel)",
                        hintText: "https://...",
                        prefixIcon: Icon(Icons.link),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: noteCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: "Teslim Notu",
                        hintText: "Yapılan işlerle ilgili kısa bilgi...",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: isSaving
                            ? null
                            : () async {
                                final link = linkCtrl.text.trim();
                                final note = noteCtrl.text.trim();

                                if (link.isEmpty && note.isEmpty) {
                                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                                    const SnackBar(content: Text("Lütfen en az bir teslim linki veya notu girin.")),
                                  );
                                  return;
                                }

                                setSheetState(() => isSaving = true);
                                try {
                                  await FirebaseFirestore.instance
                                      .collection('offers')
                                      .doc(docId)
                                      .update({
                                    'status': 'Teslim Edildi',
                                    'deliveryLink': link,
                                    'deliveryNote': note,
                                    'deliveredAt': FieldValue.serverTimestamp(),
                                  });

                                  if (sheetContext.mounted) {
                                    Navigator.pop(sheetContext);
                                  }
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text("İş teslim edildi! Karşı tarafın onayı bekleniyor.")),
                                    );
                                  }
                                } catch (e) {
                                  setSheetState(() => isSaving = false);
                                  if (sheetContext.mounted) {
                                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                                      SnackBar(content: Text("Hata: $e")),
                                    );
                                  }
                                }
                              },
                        icon: isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Icon(Icons.task_alt, color: Colors.white),
                        label: const Text(
                          "Teslimi Gönder",
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1976D2),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showRevisionSheet({required String docId}) {
    final revisionCtrl = TextEditingController();
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Revize İste",
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: darkBlue),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(sheetContext),
                      ),
                    ],
                  ),
                  const Text(
                    "Düzenlenmesini istediğiniz noktaları yazın. Teklif tekrar 'Onaylandı' durumuna geçecektir.",
                    style: TextStyle(fontSize: 12.5, color: Colors.black54),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: revisionCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: "Revize Notu",
                      hintText: "Örn: Renk tonlarını koyulaştırabilir misiniz?",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: isSaving
                          ? null
                          : () async {
                              final note = revisionCtrl.text.trim();
                              setSheetState(() => isSaving = true);
                              try {
                                await FirebaseFirestore.instance
                                    .collection('offers')
                                    .doc(docId)
                                    .update({
                                  'status': 'Onaylandı',
                                  'revisionNote': note,
                                  'updatedAt': FieldValue.serverTimestamp(),
                                });

                                if (sheetContext.mounted) {
                                  Navigator.pop(sheetContext);
                                }
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text("Revize talebiniz iletildi.")),
                                  );
                                }
                              } catch (e) {
                                setSheetState(() => isSaving = false);
                                if (sheetContext.mounted) {
                                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                                    SnackBar(content: Text("Hata: $e")),
                                  );
                                }
                              }
                            },
                      icon: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Icon(Icons.replay, color: Colors.white),
                      label: const Text(
                        "Revize Talebini Gönder",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange.shade700,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String myUid = _currentUser?.uid ?? '';

    final query = _isIncomingTab
        ? FirebaseFirestore.instance.collection('offers').where('recipientUsername', isEqualTo: _myUsername)
        : FirebaseFirestore.instance.collection('offers').where('userId', isEqualTo: myUid);

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        final allDocs = snapshot.data?.docs ?? [];

        List<QueryDocumentSnapshot> filteredDocs = allDocs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final String status = (data['status'] ?? 'Bekliyor').toString();
          final String title = (data['title'] ?? '').toString().toLowerCase();
          final String personName = (_isIncomingTab
                  ? "${data['senderName'] ?? ''} ${data['senderUsername'] ?? ''}"
                  : "${data['customerName'] ?? ''} ${data['recipientUsername'] ?? ''}")
              .toLowerCase();

          bool matchesTab = selectedFilter == "Tümü" || status == selectedFilter;
          bool matchesSearch = _searchQuery.isEmpty ||
              title.contains(_searchQuery) ||
              personName.contains(_searchQuery);

          return matchesTab && matchesSearch;
        }).toList();

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Appbar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(icon: Icon(Icons.menu, size: 28, color: darkBlue), onPressed: () {}),
                    Text("Teklifler", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: darkBlue)),
                    const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. Profil Özeti (@kullaniciadi rozeti ile)
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: darkBlue,
                      child: Text(
                        _getInitials(_getUserDisplayName()),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                "Merhaba, ${_getUserDisplayName()}!",
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkBlue),
                              ),
                              if (_myUsername.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: tealColor.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    "@$_myUsername",
                                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: darkBlue),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _isIncomingTab
                                ? "Sana gelen ${allDocs.length} teklif listeleniyor."
                                : "Gönderdiğin ${allDocs.length} teklif listeleniyor.",
                            style: TextStyle(fontSize: 13, color: Colors.blueGrey.shade600),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // 3. ÇİFT TARAFLI ANA SEKME SEÇİCİ (Gönderdiklerim / Bana Gelenler)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2F5F2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isIncomingTab = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: !_isIncomingTab ? darkBlue : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.outbox_outlined,
                                  size: 18,
                                  color: !_isIncomingTab ? Colors.white : darkBlue,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  "Gönderdiklerim",
                                  style: TextStyle(
                                    color: !_isIncomingTab ? Colors.white : darkBlue,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isIncomingTab = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _isIncomingTab ? darkBlue : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.move_to_inbox_outlined,
                                  size: 18,
                                  color: _isIncomingTab ? Colors.white : darkBlue,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  "Bana Gelenler",
                                  style: TextStyle(
                                    color: _isIncomingTab ? Colors.white : darkBlue,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 4. SEKMELERİN HEMEN ALTINDA: ÖZEL TEKLİF GÖNDER BUTONU
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const NewDraftScreen()),
                      );
                    },
                    icon: const Icon(Icons.person_add_alt_1_outlined, size: 20, color: Colors.white),
                    label: const Text(
                      "Özel Teklif Gönder",
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: tealColor,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 5. Arama Kutusu
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search, color: Colors.black45),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
                          decoration: const InputDecoration(
                            hintText: "Teklif veya @kullaniciadi ara...",
                            border: InputBorder.none,
                            hintStyle: TextStyle(color: Colors.black38),
                          ),
                        ),
                      ),
                      if (_searchQuery.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.close, size: 18, color: Colors.black45),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = "");
                          },
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 6. Durum Filtreleri
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip("Tümü"),
                      _buildFilterChip("Bekliyor"),
                      _buildFilterChip("Onaylandı"),
                      _buildFilterChip("Teslim Edildi"),
                      _buildFilterChip("Tamamlandı"),
                      _buildFilterChip("Reddedildi"),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 7. Teklif Kartları
                if (snapshot.connectionState == ConnectionState.waiting)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: CircularProgressIndicator(color: darkBlue),
                    ),
                  )
                else if (filteredDocs.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40.0, horizontal: 16.0),
                      child: Column(
                        children: [
                          Icon(
                            _isIncomingTab ? Icons.inbox_outlined : Icons.outbox_outlined,
                            size: 54,
                            color: darkBlue.withValues(alpha: 0.3),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _isIncomingTab
                                ? "Henüz '@$_myUsername' kullanıcı adına gönderilmiş bir teklif yok."
                                : "Henüz gönderdiğiniz bir teklif yok.\nYukarıdan özel teklif gönderebilirsiniz.",
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.black54, fontSize: 14, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...filteredDocs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final String title = data['title'] ?? 'Teklif';
                    final String dueDate = data['dueDate'] ?? 'Belirtilmedi';
                    final String status = data['status'] ?? 'Bekliyor';
                    final String description = data['description'] ?? '';
                    final String priceText = _formatPrice(data['amount']);
                    final String deliveryLink = (data['deliveryLink'] ?? '').toString();
                    final String deliveryNote = (data['deliveryNote'] ?? '').toString();
                    final String revisionNote = (data['revisionNote'] ?? '').toString();
                    final String terms = (data['terms'] ?? '').toString();
                    final String revisionLimit = (data['revisionLimit'] ?? '2').toString();

                    final String counterpartName = _isIncomingTab
                        ? (data['senderName'] ?? 'Gönderen')
                        : (data['customerName'] ?? 'Alıcı');

                    final String counterpartUsername = _isIncomingTab
                        ? (data['senderUsername'] ?? '').toString()
                        : (data['recipientUsername'] ?? '').toString();

                    final String counterpartSub = _isIncomingTab
                        ? "Gönderen: @$counterpartUsername"
                        : "Alıcı: @$counterpartUsername";

                    return _buildDualOfferCard(
                      docId: doc.id,
                      counterpartName: counterpartName,
                      counterpartSub: counterpartSub,
                      counterpartUsername: counterpartUsername,
                      dueDate: dueDate,
                      status: status,
                      title: title,
                      description: description,
                      priceText: priceText,
                      deliveryLink: deliveryLink,
                      deliveryNote: deliveryNote,
                      revisionNote: revisionNote,
                      terms: terms,
                      revisionLimit: revisionLimit,
                    );
                  }),

                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterChip(String label) {
    bool isSelected = selectedFilter == label;
    return GestureDetector(
      onTap: () => setState(() => selectedFilter = label),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? darkBlue : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black54,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildDualOfferCard({
    required String docId,
    required String counterpartName,
    required String counterpartSub,
    required String counterpartUsername,
    required String dueDate,
    required String status,
    required String title,
    required String description,
    required String priceText,
    required String deliveryLink,
    required String deliveryNote,
    required String revisionNote,
    required String terms,
    required String revisionLimit,
  }) {
    final Color statusColor = _getStatusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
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
            children: [
              CircleAvatar(
                backgroundColor: darkBlue,
                radius: 20,
                child: Text(
                  _getInitials(counterpartName),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(counterpartName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 2),
                    Text(counterpartSub, style: TextStyle(fontSize: 12, color: tealColor, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: statusColor, borderRadius: BorderRadius.circular(6)),
                child: Text(
                  status,
                  style: TextStyle(color: darkBlue, fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const Padding(padding: EdgeInsets.symmetric(vertical: 12.0), child: Divider(height: 1, color: Colors.black12)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.w600, color: darkBlue, fontSize: 14.5),
                ),
              ),
              Text("₺$priceText", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(description, style: const TextStyle(fontSize: 12.5, color: Colors.black54)),
          ],
          const SizedBox(height: 8),
          Text("Son Teslim: $dueDate", style: const TextStyle(fontSize: 12, color: Colors.black45)),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OfferChatScreen(
                      offerId: docId,
                      offerTitle: title,
                      counterpartName: counterpartName,
                      counterpartUsername: counterpartUsername,
                      isSender: !_isIncomingTab,
                    ),
                  ),
                );
              },
              icon: Icon(Icons.chat_bubble_outline, size: 17, color: darkBlue),
              label: Text(
                "Mesajlar",
                style: TextStyle(
                  color: darkBlue,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: darkBlue.withValues(alpha: 0.35)),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),

          if (revisionNote.isNotEmpty && status == "Onaylandı") ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Text(
                "Revize Notu: $revisionNote",
                style: TextStyle(fontSize: 12.5, color: Colors.orange.shade900),
              ),
            ),
          ],

          if (deliveryLink.isNotEmpty || deliveryNote.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFE3F2FD),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF90CAF9)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Teslim Bilgileri",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: darkBlue),
                  ),
                  if (deliveryNote.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(deliveryNote, style: const TextStyle(fontSize: 12.5, color: Colors.black87)),
                  ],
                  if (deliveryLink.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      deliveryLink,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF1565C0),
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],

          if (_isIncomingTab && status == "Bekliyor") ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showAcceptTermsDialog(
                      docId: docId,
                      terms: terms,
                      revisionLimit: revisionLimit,
                    ),
                    icon: const Icon(Icons.check, size: 18, color: Colors.white),
                    label: const Text("Onayla", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _updateOfferStatus(docId, "Reddedildi"),
                    icon: const Icon(Icons.close, size: 18, color: Colors.redAccent),
                    label: const Text("Reddet", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.redAccent),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
          ],

          if (_isIncomingTab && status == "Teslim Edildi") ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _updateOfferStatus(docId, "Tamamlandı"),
                    icon: const Icon(Icons.verified_outlined, size: 18, color: Colors.white),
                    label: const Text("Teslimi Onayla", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D32),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showRevisionSheet(docId: docId),
                    icon: Icon(Icons.replay, size: 18, color: Colors.orange.shade800),
                    label: Text("Revize İste", style: TextStyle(color: Colors.orange.shade800, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.orange.shade800),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
          ],

          if (!_isIncomingTab) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (status == "Onaylandı") ...[
                  ElevatedButton.icon(
                    onPressed: () => _showDeliverOfferSheet(
                      docId: docId,
                      currentLink: deliveryLink,
                      currentNote: deliveryNote,
                    ),
                    icon: const Icon(Icons.task_alt, size: 16, color: Colors.white),
                    label: const Text("İşi Teslim Et", style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1976D2),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      minimumSize: const Size(0, 0),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (status == "Bekliyor") ...[
                  TextButton.icon(
                    onPressed: () => _showEditOfferSheet(
                      docId: docId,
                      currentTitle: title,
                      currentAmount: priceText,
                      currentDueDate: dueDate,
                      currentDescription: description,
                    ),
                    icon: Icon(Icons.edit_outlined, size: 18, color: darkBlue),
                    label: Text("Düzenle", style: TextStyle(color: darkBlue, fontSize: 12.5, fontWeight: FontWeight.w600)),
                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 0)),
                  ),
                  const SizedBox(width: 8),
                ],
                TextButton.icon(
                  onPressed: () => _deleteOffer(docId),
                  icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                  label: const Text("Teklifi Sil", style: TextStyle(color: Colors.redAccent, fontSize: 12.5)),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 0)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
