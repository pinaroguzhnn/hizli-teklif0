import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'offer_chat_screen.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

  // Giriş yapan gerçek kullanıcının bilgileri
  final User? _currentUser = FirebaseAuth.instance.currentUser;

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
    List<String> parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts[0].isEmpty) return "?";
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return (parts[0][0] + parts.last[0]).toUpperCase();
  }

  void _showAddCustomerDialog() {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController sectorController = TextEditingController();
    final TextEditingController phoneController = TextEditingController();
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text(
                "Yeni Müşteri Ekle",
                style: TextStyle(color: Color(0xFF0B2545), fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: "Müşteri Adı Soyadı / Firma",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: sectorController,
                    decoration: const InputDecoration(
                      labelText: "Sektör (Örn: Yazılım / E-Ticaret)",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: "Telefon (İsteğe bağlı)",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(context),
                  child: const Text("İptal", style: TextStyle(color: Colors.black54)),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (nameController.text.trim().isEmpty ||
                              sectorController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Lütfen müşteri adı ve sektör girin.")),
                            );
                            return;
                          }

                          setDialogState(() => isSaving = true);

                          try {
                            await FirebaseFirestore.instance.collection('customers').add({
                              'userId': _currentUser?.uid ?? '',
                              'name': nameController.text.trim(),
                              'sector': sectorController.text.trim(),
                              'phone': phoneController.text.trim(),
                              'isPinned': false,
                              'createdAt': FieldValue.serverTimestamp(),
                            });

                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Müşteri buluta kaydedildi!")),
                              );
                            }
                          } catch (e) {
                            setDialogState(() => isSaving = false);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Hata: $e")),
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0B2545),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text("Kaydet", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _togglePin(String docId, bool currentlyPinned, String name) async {
    await FirebaseFirestore.instance.collection('customers').doc(docId).update({
      'isPinned': !currentlyPinned,
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !currentlyPinned ? "$name en üste sabitlendi." : "$name sabitlemesi kaldırıldı.",
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _confirmDeleteCustomer(String docId, String customerName) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          "Müşteriyi Sil",
          style: TextStyle(color: Color(0xFF0B2545), fontWeight: FontWeight.bold),
        ),
        content: Text("$customerName adlı müşteriyi silmek istediğinize emin misiniz?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("Vazgeç", style: TextStyle(color: Colors.black54)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await FirebaseFirestore.instance.collection('customers').doc(docId).delete();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("$customerName silindi.")),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text("Sil", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color darkBlue = Color(0xFF0B2545);
    const Color topBgColor = Color(0xFFF2F5F2);

    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddCustomerDialog,
        backgroundColor: darkBlue,
        icon: const Icon(Icons.person_add, color: Colors.white),
        label: const Text(
          "Müşteri Ekle",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 1. ÜST ALAN
            Container(
              color: topBgColor,
              padding: const EdgeInsets.only(top: 50, left: 24, right: 24, bottom: 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.menu, size: 28, color: darkBlue),
                        onPressed: () {},
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      const Text(
                        "Hızlı Teklif",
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
                  const SizedBox(height: 24),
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
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Merhaba, ${_getUserDisplayName()}!",
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: darkBlue),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _currentUser?.email ?? "Müşteri portföyünü yönet",
                            style: TextStyle(fontSize: 13, color: darkBlue.withValues(alpha: 0.7)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 2. CANLI ARAMA ÇUBUĞU
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.black12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 12),
                  const Icon(Icons.search, color: darkBlue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value.trim().toLowerCase();
                        });
                      },
                      decoration: const InputDecoration(
                        hintText: "Müşteri veya sektör ara...",
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.only(bottom: 4),
                      ),
                    ),
                  ),
                  if (_searchQuery.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.close, size: 18, color: Colors.black54),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = "");
                      },
                    ),
                ],
              ),
            ),

            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26),
              child: Row(
                children: [
                  Icon(Icons.swipe_left_outlined, size: 14, color: Colors.black38),
                  const SizedBox(width: 6),
                  const Text(
                    "Sabitlemek veya silmek için sohbeti sola kaydırın",
                    style: TextStyle(fontSize: 11.5, color: Colors.black45),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 3. FİRESTORE MÜŞTERİ LİSTESİ (Sabitlenenler En Üstte)
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('customers')
                  .where('userId', isEqualTo: _currentUser?.uid ?? '')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(32.0),
                    child: CircularProgressIndicator(color: darkBlue),
                  );
                }

                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Text("Veriler yüklenirken hata oluştu: ${snapshot.error}"),
                  );
                }

                final allDocs = snapshot.data?.docs ?? [];

                final filteredDocs = allDocs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data['name'] ?? '').toString().toLowerCase();
                  final sector = (data['sector'] ?? '').toString().toLowerCase();
                  return name.contains(_searchQuery) || sector.contains(_searchQuery);
                }).toList();

                // Sabitlenenleri en üste sırala
                filteredDocs.sort((a, b) {
                  final bool pinA = ((a.data() as Map<String, dynamic>)['isPinned'] ?? false) == true;
                  final bool pinB = ((b.data() as Map<String, dynamic>)['isPinned'] ?? false) == true;
                  if (pinA == pinB) return 0;
                  return pinA ? -1 : 1;
                });

                if (filteredDocs.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
                    child: Column(
                      children: [
                        Icon(Icons.people_outline, size: 56, color: darkBlue.withValues(alpha: 0.3)),
                        const SizedBox(height: 12),
                        Text(
                          _searchQuery.isEmpty
                              ? "Henüz kayıtlı müşteriniz yok.\nSağ alttaki 'Müşteri Ekle' butonuna basarak ilk müşterinizi oluşturun."
                              : "Aramanızla eşleşen müşteri bulunamadı.",
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.black54, fontSize: 14, height: 1.5),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: filteredDocs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final String name = (data['name'] ?? 'İsimsiz').toString();
                    final String sector = (data['sector'] ?? '').toString();
                    final String phone = (data['phone'] ?? '').toString();
                    final bool isPinned = (data['isPinned'] ?? false) == true;

                    return _SwipeableCustomerCard(
                      key: ValueKey(doc.id),
                      docId: doc.id,
                      name: name,
                      sector: phone.isNotEmpty ? "$sector • $phone" : sector,
                      rawSector: sector,
                      initials: _getInitials(name),
                      isPinned: isPinned,
                      onPin: () => _togglePin(doc.id, isPinned, name),
                      onDelete: () => _confirmDeleteCustomer(doc.id, name),
                    );
                  }).toList(),
                );
              },
            ),

            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }
}

class _SwipeableCustomerCard extends StatefulWidget {
  final String docId;
  final String name;
  final String sector;
  final String rawSector;
  final String initials;
  final bool isPinned;
  final VoidCallback onPin;
  final VoidCallback onDelete;

  const _SwipeableCustomerCard({
    super.key,
    required this.docId,
    required this.name,
    required this.sector,
    required this.rawSector,
    required this.initials,
    required this.isPinned,
    required this.onPin,
    required this.onDelete,
  });

  @override
  State<_SwipeableCustomerCard> createState() => _SwipeableCustomerCardState();
}

class _SwipeableCustomerCardState extends State<_SwipeableCustomerCard> {
  double _dragOffset = 0.0;
  static const double _actionWidth = 148.0; // Sabitle (74) + Sil (74)

  void _openChat() {
    if (_dragOffset != 0) {
      setState(() => _dragOffset = 0);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OfferChatScreen(
          offerId: "customer_${widget.docId}",
          offerTitle: widget.rawSector.isNotEmpty ? widget.rawSector : "Müşteri Sohbeti",
          counterpartName: widget.name,
          counterpartUsername: widget.name.toLowerCase().replaceAll(' ', ''),
          isSender: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color darkBlue = Color(0xFF0B2545);
    const Color tealColor = Color(0xFF60BDB0);

    return Container(
      margin: const EdgeInsets.only(bottom: 12, left: 24, right: 24),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
      ),
      child: Stack(
        children: [
          // Arka Plan Aksiyon Butonları (Sabitle + Sil)
          Positioned.fill(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() => _dragOffset = 0);
                    widget.onPin();
                  },
                  child: Container(
                    width: 74,
                    color: tealColor,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          widget.isPinned ? Icons.push_pin_outlined : Icons.push_pin,
                          color: Colors.white,
                          size: 22,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.isPinned ? "Kaldır" : "Sabitle",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    setState(() => _dragOffset = 0);
                    widget.onDelete();
                  },
                  child: Container(
                    width: 74,
                    color: Colors.redAccent,
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.delete_outline, color: Colors.white, size: 22),
                        SizedBox(height: 4),
                        Text(
                          "Sil",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Ön Plan Müşteri Kartı (Sola Kaydırılabilir)
          GestureDetector(
            onHorizontalDragUpdate: (details) {
              setState(() {
                _dragOffset = (_dragOffset + details.delta.dx).clamp(-_actionWidth, 0.0);
              });
            },
            onHorizontalDragEnd: (details) {
              setState(() {
                if (_dragOffset < -_actionWidth / 2) {
                  _dragOffset = -_actionWidth;
                } else {
                  _dragOffset = 0.0;
                }
              });
            },
            onTap: _openChat,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              transform: Matrix4.translationValues(_dragOffset, 0, 0),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: widget.isPinned ? const Color(0xFFF0F9F8) : const Color(0xFFF9F9F9),
                border: widget.isPinned
                    ? Border.all(color: tealColor.withValues(alpha: 0.45))
                    : Border.all(color: Colors.transparent),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: darkBlue,
                    radius: 24,
                    child: Text(
                      widget.initials,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (widget.isPinned) ...[
                              Icon(Icons.push_pin, size: 14, color: tealColor),
                              const SizedBox(width: 4),
                            ],
                            Expanded(
                              child: Text(
                                widget.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: darkBlue,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.sector,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.black54, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chat_bubble_outline, color: darkBlue, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
