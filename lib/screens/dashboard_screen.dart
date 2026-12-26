import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/wave_chart.dart';
import 'new_draft_screen.dart';
import 'offers_screen.dart';
import 'offer_chat_screen.dart';
import 'offer_status_detail_screen.dart';
import 'login_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  String _selectedPeriod = "Bu Ay";
  String _myUsername = "";
  String _myName = "";

  final User? _currentUser = FirebaseAuth.instance.currentUser;

  final List<String> _categories = [
    "Yazılım Geliştirme",
    "Web Tasarım",
    "Mobil Uygulama",
    "UI/UX Tasarım",
    "E-Ticaret",
    "Danışmanlık",
    "Diğer",
  ];

  @override
  void initState() {
    super.initState();
    _loadMyProfile();
  }

  Future<void> _loadMyProfile() async {
    if (_currentUser == null) return;
    final String fallbackName =
        (_currentUser.displayName != null && _currentUser.displayName!.trim().isNotEmpty)
            ? _currentUser.displayName!
            : (_currentUser.email?.split('@').first ?? 'Kullanıcı');
    final String fallbackUser = (_currentUser.email ?? 'kullanici').split('@').first.toLowerCase();

    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(_currentUser.uid).get();
      if (doc.exists) {
        final data = doc.data()!;
        if (mounted) {
          setState(() {
            _myName = (data['name'] ?? fallbackName).toString();
            _myUsername = (data['username'] ?? fallbackUser).toString().toLowerCase();
          });
        }
        return;
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _myName = fallbackName;
        _myUsername = fallbackUser;
      });
    }
  }

  String _getFirstName() {
    if (_myName.trim().isNotEmpty) return _myName.trim().split(' ').first;
    final displayName = _currentUser?.displayName;
    if (displayName != null && displayName.trim().isNotEmpty) {
      return displayName.trim().split(' ').first;
    }
    return "Kullanıcı";
  }

  String _formatPrice(dynamic amount) {
    double value = 0.0;
    if (amount is int) value = amount.toDouble();
    if (amount is double) value = amount;
    if (amount is String) value = double.tryParse(amount.replaceAll(',', '.')) ?? 0.0;
    return value == value.roundToDouble() ? value.toInt().toString() : value.toStringAsFixed(2);
  }

  DateTime? _parseDueDate(String raw) {
    final parts = raw.trim().split('.');
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    return DateTime(year, month, day);
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case "Onaylandı":
        return const Color(0xFFDCFCE7);
      case "Reddedildi":
        return const Color(0xFFFEE2E2);
      default:
        return const Color(0xFFF1F5F9);
    }
  }

  Color _getStatusTextColor(String status) {
    switch (status) {
      case "Onaylandı":
        return const Color(0xFF166534);
      case "Reddedildi":
        return const Color(0xFF991B1B);
      default:
        return const Color(0xFF475569);
    }
  }

  void _showAccountSwitcherSheet(BuildContext context, Color darkBlue, Color tealColor) {
    final currentEmail = _currentUser?.email ?? '';
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                "Hesap İşlemleri",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkBlue),
              ),
              const SizedBox(height: 6),
              if (currentEmail.isNotEmpty)
                Text(
                  "Aktif hesap: $currentEmail",
                  style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(sheetContext);
                    await FirebaseAuth.instance.signOut();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (_) => false,
                    );
                  },
                  icon: const Icon(Icons.switch_account_outlined, color: Colors.white),
                  label: const Text(
                    "Başka Hesaba Geç",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tealColor,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickShortcutsDrawer(BuildContext context, Color darkBlue, Color tealColor) {
    final String displayName = _myName.trim().isNotEmpty ? _myName.trim() : _getFirstName();
    final String handle = _myUsername.isNotEmpty ? "@$_myUsername" : (_currentUser?.email ?? "");

    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
              color: darkBlue,
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset('assets/robot.png', fit: BoxFit.contain),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Hızlı Kısayollar",
                          style: TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        if (handle.isNotEmpty)
                          Text(
                            handle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: tealColor, fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(Icons.campaign_outlined, color: darkBlue),
              title: Text("Yeni İlan Yayınla", style: TextStyle(fontWeight: FontWeight.w600, color: darkBlue)),
              onTap: () {
                Navigator.pop(context);
                _showCreateJobSheet();
              },
            ),
            ListTile(
              leading: Icon(Icons.edit_note_outlined, color: tealColor),
              title: Text("Yeni Teklif Taslağı", style: TextStyle(fontWeight: FontWeight.w600, color: darkBlue)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const NewDraftScreen()));
              },
            ),
            ListTile(
              leading: Icon(Icons.request_quote_outlined, color: darkBlue),
              title: Text("Tüm Tekliflerim", style: TextStyle(fontWeight: FontWeight.w600, color: darkBlue)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const OffersScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.check_circle_outline, color: Color(0xFF65A30D)),
              title: Text("Onaylanan İşler", style: TextStyle(fontWeight: FontWeight.w600, color: darkBlue)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const OfferStatusDetailScreen(
                      title: "Onaylanan Teklifler",
                      statusFilter: "Onaylandı",
                      themeColor: Color(0xFF65A30D),
                    ),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.schedule, color: Color(0xFF94A3B8)),
              title: Text("Bekleyen Teklifler", style: TextStyle(fontWeight: FontWeight.w600, color: darkBlue)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const OfferStatusDetailScreen(
                      title: "Bekleyen Teklifler",
                      statusFilter: "Bekliyor",
                      themeColor: Color(0xFF94A3B8),
                    ),
                  ),
                );
              },
            ),
            const Divider(height: 20),
            ListTile(
              leading: Icon(Icons.switch_account_outlined, color: darkBlue),
              title: Text("Hesap Değiştir", style: TextStyle(fontWeight: FontWeight.w600, color: darkBlue)),
              onTap: () {
                Navigator.pop(context);
                _showAccountSwitcherSheet(context, darkBlue, tealColor);
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Color(0xFF991B1B)),
              title: const Text("Çıkış Yap", style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF991B1B))),
              onTap: () async {
                Navigator.pop(context);
                await FirebaseAuth.instance.signOut();
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (_) => false,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showJobProposalsSheet({
    required String jobId,
    required String jobTitle,
    required List<QueryDocumentSnapshot> allOffers,
    required bool isMyJob,
  }) {
    if (!isMyJob) return;

    const Color darkBlue = Color(0xFF0B2545);
    const Color tealColor = Color(0xFF60BDB0);

    final jobOffers = allOffers.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return (data['jobId'] ?? '').toString() == jobId;
    }).toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Teklif Verenler",
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkBlue),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          jobTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.black54),
                    onPressed: () => Navigator.pop(sheetContext),
                  ),
                ],
              ),
              const Divider(height: 16),
              if (jobOffers.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text(
                      "Bu ilana henüz teklif verilmedi.",
                      style: TextStyle(color: Colors.black54, fontSize: 14),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 380),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: jobOffers.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final data = jobOffers[index].data() as Map<String, dynamic>;
                      final String senderName =
                          (data['senderName'] ?? data['senderUsername'] ?? 'Kullanıcı').toString();
                      final String senderUsername = (data['senderUsername'] ?? '').toString();
                      final String amount = _formatPrice(data['amount']);
                      final String status = (data['status'] ?? 'Bekliyor').toString();
                      final String desc = (data['description'] ?? data['message'] ?? '').toString();

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                        leading: CircleAvatar(
                          backgroundColor: tealColor.withValues(alpha: 0.2),
                          child: Text(
                            senderName.isNotEmpty ? senderName[0].toUpperCase() : '?',
                            style: const TextStyle(color: darkBlue, fontWeight: FontWeight.bold),
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                senderName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: darkBlue),
                              ),
                            ),
                            Text(
                              "₺$amount",
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: darkBlue),
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (senderUsername.isNotEmpty)
                              Text(
                                "@$senderUsername",
                                style: const TextStyle(fontSize: 12, color: Colors.black54),
                              ),
                            if (desc.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                desc,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: Colors.black87),
                              ),
                            ],
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: _getStatusColor(status),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                status,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: _getStatusTextColor(status),
                                ),
                              ),
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.pop(sheetContext);
                          Navigator.push(
                            this.context,
                            MaterialPageRoute(builder: (_) => const OffersScreen()),
                          );
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  void _showCreateJobSheet() {
    const Color darkBlue = Color(0xFF0B2545);
    const Color tealColor = Color(0xFF60BDB0);

    final titleCtrl = TextEditingController();
    final budgetCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final dateCtrl = TextEditingController();
    String selectedCategory = _categories.first;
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
                        const Text(
                          "Yeni İlan Yayınla",
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: darkBlue),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                    const Text(
                      "Yayınladığınız iş ilanı ana sayfada Yeni Teklifler altında herkese açık görünür.",
                      style: TextStyle(fontSize: 12.5, color: Colors.black54),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: "İlan Başlığı (Örn: E-Ticaret Sitesi Yapılacak)",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      decoration: const InputDecoration(
                        labelText: "Kategori",
                        border: OutlineInputBorder(),
                      ),
                      items: _categories
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setSheetState(() => selectedCategory = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: budgetCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: "Tahmini Bütçe (₺)",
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
                          initialDate: DateTime.now().add(const Duration(days: 10)),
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
                        labelText: "İş Detayları / Açıklama",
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
                                final budget = double.tryParse(budgetCtrl.text.trim().replaceAll(',', '.')) ?? 0.0;
                                if (title.isEmpty) {
                                  ScaffoldMessenger.of(sheetContext).showSnackBar(
                                    const SnackBar(content: Text("Lütfen ilan başlığını girin.")),
                                  );
                                  return;
                                }

                                setSheetState(() => isSaving = true);
                                try {
                                  await FirebaseFirestore.instance.collection('jobs').add({
                                    'title': title,
                                    'category': selectedCategory,
                                    'budget': budget,
                                    'description': descCtrl.text.trim(),
                                    'deadline': dateCtrl.text.trim().isEmpty ? 'Belirtilmedi' : dateCtrl.text.trim(),
                                    'employerUid': _currentUser?.uid ?? '',
                                    'employerName': _myName.isNotEmpty ? _myName : _getFirstName(),
                                    'employerUsername': _myUsername,
                                    'status': 'Açık',
                                    'createdAt': FieldValue.serverTimestamp(),
                                  });

                                  if (sheetContext.mounted) {
                                    Navigator.pop(sheetContext);
                                    ScaffoldMessenger.of(sheetContext).showSnackBar(
                                      const SnackBar(content: Text("İş ilanı yayınlandı!")),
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
                            : const Icon(Icons.campaign_outlined, color: Colors.white),
                        label: const Text(
                          "İlanı Yayınla",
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

  void _showNotificationsModal(List<QueryDocumentSnapshot> incomingPending) {
    const Color darkBlue = Color(0xFF0B2545);
    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Container(
            width: 480,
            constraints: const BoxConstraints(maxHeight: 520, minHeight: 240),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Bildirimler",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: darkBlue),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.black54),
                      onPressed: () => Navigator.pop(dialogContext),
                    ),
                  ],
                ),
                const Divider(height: 16),
                if (incomingPending.isEmpty)
                  const Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.notifications_off_outlined, size: 48, color: Colors.black26),
                          SizedBox(height: 12),
                          Text(
                            "Bildiriminiz yok.",
                            style: TextStyle(color: Colors.black54, fontSize: 16, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: incomingPending.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final data = incomingPending[index].data() as Map<String, dynamic>;
                        final title = data['title'] ?? 'Teklif';
                        final sender = data['senderUsername'] ?? data['senderName'] ?? 'Kullanıcı';
                        final amount = _formatPrice(data['amount']);
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(vertical: 6),
                          leading: const CircleAvatar(
                            backgroundColor: darkBlue,
                            child: Icon(Icons.notifications_active_outlined, color: Colors.white, size: 20),
                          ),
                          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          subtitle: Text("@$sender • ₺$amount", style: const TextStyle(fontSize: 13)),
                          trailing: const Icon(Icons.chevron_right, color: Colors.black45),
                          onTap: () {
                            Navigator.pop(dialogContext);
                            Navigator.push(
                              this.context,
                              MaterialPageRoute(builder: (_) => const OffersScreen()),
                            );
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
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
    const Color darkBlue = Color(0xFF0B2545);
    const Color tealColor = Color(0xFF60BDB0);

    final String myUid = _currentUser?.uid ?? '';
    final String userName = _getFirstName();
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: _buildQuickShortcutsDrawer(context, darkBlue, tealColor),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('offers').snapshots(),
        builder: (context, offersSnapshot) {
          final allOffers = offersSnapshot.data?.docs ?? [];

          final Map<String, int> jobProposalCounts = {};
          final Set<String> myProposedJobIds = {};
          for (var doc in allOffers) {
            final data = doc.data() as Map<String, dynamic>;
            final String jId = (data['jobId'] ?? '').toString();
            if (jId.isNotEmpty) {
              jobProposalCounts[jId] = (jobProposalCounts[jId] ?? 0) + 1;
              final String senderUid = (data['userId'] ?? '').toString();
              final String senderUser = (data['senderUsername'] ?? '').toString().toLowerCase();
              final bool isMine = (myUid.isNotEmpty && senderUid == myUid) ||
                  (_myUsername.isNotEmpty && senderUser == _myUsername);
              if (isMine) {
                myProposedJobIds.add(jId);
              }
            }
          }

          final myOffers = allOffers.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final String uid = (data['userId'] ?? '').toString();
            final String recipient = (data['recipientUsername'] ?? '').toString().toLowerCase();
            return (uid == myUid) || (_myUsername.isNotEmpty && recipient == _myUsername);
          }).toList();

          myOffers.sort((a, b) {
            final tsA = (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
            final tsB = (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
            final dateA = tsA?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0);
            final dateB = tsB?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0);
            return dateB.compareTo(dateA);
          });

          final incomingPending = myOffers.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final bool isIncoming = _myUsername.isNotEmpty &&
                (data['recipientUsername'] ?? '').toString().toLowerCase() == _myUsername;
            final bool isPending = (data['status'] ?? 'Bekliyor') == 'Bekliyor';
            return isIncoming && isPending;
          }).toList();

          final List<QueryDocumentSnapshot> upcomingDueOffers = [];
          final List<QueryDocumentSnapshot> stalePendingOffers = [];

          for (var doc in myOffers) {
            final data = doc.data() as Map<String, dynamic>;
            final status = (data['status'] ?? 'Bekliyor').toString();

            if (status == 'Onaylandı') {
              final parsedDue = _parseDueDate((data['dueDate'] ?? '').toString());
              if (parsedDue != null) {
                final diffDays = parsedDue.difference(today).inDays;
                if (diffDays <= 1) {
                  upcomingDueOffers.add(doc);
                }
              }
            } else if (status == 'Bekliyor' && (data['userId'] ?? '').toString() == myUid) {
              final ts = data['createdAt'] as Timestamp?;
              if (ts != null && now.difference(ts.toDate()).inDays >= 3) {
                stalePendingOffers.add(doc);
              }
            }
          }

          int totalCount = myOffers.length;
          int approvedCount = 0;
          int pendingCount = 0;
          int rejectedCount = 0;

          for (var doc in myOffers) {
            final status = ((doc.data() as Map<String, dynamic>)['status'] ?? 'Bekliyor').toString();
            if (status == 'Onaylandı') {
              approvedCount++;
            } else if (status == 'Reddedildi') {
              rejectedCount++;
            } else {
              pendingCount++;
            }
          }

          final chartOffers = myOffers.where((doc) {
            if (_selectedPeriod == "Tüm Zamanlar") return true;
            final Timestamp? ts = (doc.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
            if (ts == null) return true;
            final d = ts.toDate();
            return d.year == now.year && d.month == now.month;
          }).toList();

          final int chartCount = chartOffers.length;
          final int chartApproved = chartOffers
              .where((d) => ((d.data() as Map<String, dynamic>)['status'] ?? '') == 'Onaylandı')
              .length;
          final int approvalPct = chartCount > 0 ? ((chartApproved / chartCount) * 100).round() : 0;

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('jobs').snapshots(),
            builder: (context, jobsSnapshot) {
              final allJobs = (jobsSnapshot.data?.docs ?? []).where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                return (data['status'] ?? 'Açık') == 'Açık';
              }).toList();

              allJobs.sort((a, b) {
                final tsA = (a.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
                final tsB = (b.data() as Map<String, dynamic>)['createdAt'] as Timestamp?;
                final dateA = tsA?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0);
                final dateB = tsB?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0);
                return dateB.compareTo(dateA);
              });

              final filteredJobs = _searchQuery.isEmpty
                  ? allJobs
                  : allJobs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final text =
                          "${data['title'] ?? ''} ${data['category'] ?? ''} ${data['employerUsername'] ?? ''}"
                              .toLowerCase();
                      return text.contains(_searchQuery);
                    }).toList();

              return SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Builder(
                            builder: (btnContext) => IconButton(
                              icon: const Icon(Icons.menu, size: 28, color: darkBlue),
                              onPressed: () => Scaffold.of(btnContext).openDrawer(),
                            ),
                          ),
                          const Text(
                            "Hızlı Teklif",
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: darkBlue),
                          ),
                          Stack(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.notifications_none, size: 28, color: darkBlue),
                                onPressed: () => _showNotificationsModal(incomingPending),
                              ),
                              if (incomingPending.isNotEmpty)
                                Positioned(
                                  right: 8,
                                  top: 8,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                    child: Text(
                                      "${incomingPending.length}",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          SizedBox(
                            width: 58,
                            height: 58,
                            child: Image.asset(
                              'assets/robot.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Merhaba, $userName!",
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkBlue),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  pendingCount > 0
                                      ? "Bugün $pendingCount bekleyen teklifin bulunuyor."
                                      : "Toplam $totalCount kayıtlı teklifin bulunuyor.",
                                  style: TextStyle(fontSize: 13, color: Colors.blueGrey.shade600),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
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
                                  hintText: "Ara...",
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
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatCard(
                              "Toplam Teklif",
                              "$totalCount",
                              "Gönderilen ve gelen",
                              Icons.insert_drive_file_outlined,
                              darkBlue,
                              Colors.white,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const OfferStatusDetailScreen(
                                    title: "Tüm Teklifler",
                                    statusFilter: "Tümü",
                                    themeColor: darkBlue,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildStatCard(
                              "Onaylandı",
                              "$approvedCount",
                              "Onaylanan işler",
                              Icons.check_circle_outline,
                              const Color(0xFF65A30D),
                              Colors.white,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const OfferStatusDetailScreen(
                                    title: "Onaylanan Teklifler",
                                    statusFilter: "Onaylandı",
                                    themeColor: Color(0xFF65A30D),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatCard(
                              "Beklemede",
                              "$pendingCount",
                              "Yanıt bekleyenler",
                              Icons.schedule,
                              const Color(0xFF94A3B8),
                              Colors.white,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const OfferStatusDetailScreen(
                                    title: "Bekleyen Teklifler",
                                    statusFilter: "Bekliyor",
                                    themeColor: Color(0xFF94A3B8),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildStatCard(
                              "Reddedildi",
                              "$rejectedCount",
                              "Reddedilen teklifler",
                              Icons.cancel_outlined,
                              const Color(0xFF4A7DAB),
                              Colors.white,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const OfferStatusDetailScreen(
                                    title: "Reddedilen Teklifler",
                                    statusFilter: "Reddedildi",
                                    themeColor: Color(0xFF4A7DAB),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (upcomingDueOffers.isNotEmpty || stalePendingOffers.isNotEmpty) ...[
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            Icon(Icons.alarm_on_outlined, color: Colors.orange.shade800, size: 20),
                            const SizedBox(width: 6),
                            const Text(
                              "Bugünün Hatırlatmaları",
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: darkBlue),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...upcomingDueOffers.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final title = (data['title'] ?? 'Teklif').toString();
                          final dueDate = (data['dueDate'] ?? '').toString();
                          final parsedDue = _parseDueDate(dueDate);
                          final diff = parsedDue?.difference(today).inDays ?? 0;
                          final String dueLabel = diff < 0
                              ? "Teslim tarihi geçti ($dueDate)"
                              : (diff == 0 ? "Son teslim BUGÜN ($dueDate)" : "Yarın teslim ($dueDate)");

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.orange.shade200),
                            ),
                            child: InkWell(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const OffersScreen()),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.warning_amber_rounded, color: Colors.orange.shade800, size: 22),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13.5,
                                            color: Colors.orange.shade900,
                                          ),
                                        ),
                                        Text(
                                          dueLabel,
                                          style: TextStyle(fontSize: 12, color: Colors.orange.shade800),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(Icons.chevron_right, color: Colors.orange.shade800, size: 20),
                                ],
                              ),
                            ),
                          );
                        }),
                        ...stalePendingOffers.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final title = (data['title'] ?? 'Teklif').toString();
                          final recipientName = (data['customerName'] ?? 'Alıcı').toString();
                          final recipientUsername = (data['recipientUsername'] ?? '').toString();

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFBFDBFE)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.schedule_send_outlined, color: Color(0xFF1D4ED8), size: 22),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13.5,
                                          color: darkBlue,
                                        ),
                                      ),
                                      Text(
                                        "3+ gündür yanıt bekleniyor (@$recipientUsername)",
                                        style: const TextStyle(fontSize: 11.5, color: Colors.black54),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => OfferChatScreen(
                                          offerId: doc.id,
                                          offerTitle: title,
                                          counterpartName: recipientName,
                                          counterpartUsername: recipientUsername,
                                          isSender: true,
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text(
                                    "Hatırlat",
                                    style: TextStyle(
                                      color: Color(0xFF1D4ED8),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _showCreateJobSheet,
                          icon: const Icon(Icons.add_box_outlined, size: 20, color: Colors.white),
                          label: const Text(
                            "İlan Yayınla",
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: darkBlue,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Yeni Teklifler",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkBlue),
                          ),
                          Text(
                            "${filteredJobs.length} ilan",
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.blueGrey.shade600,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (filteredJobs.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.black12),
                          ),
                          child: const Column(
                            children: [
                              Icon(Icons.inbox_outlined, size: 36, color: Colors.black38),
                              SizedBox(height: 8),
                              Text(
                                "Henüz açık bir iş ilanı bulunmuyor.",
                                style: TextStyle(color: Colors.black54, fontSize: 13.5, fontWeight: FontWeight.w600),
                              ),
                              SizedBox(height: 4),
                              Text(
                                "Yukarıdaki 'İlan Yayınla' butonunu kullanarak ilk ilanı oluşturabilirsiniz.",
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.black45, fontSize: 12),
                              ),
                            ],
                          ),
                        )
                      else
                        ...filteredJobs.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final String jobId = doc.id;
                          final String title = (data['title'] ?? 'İlan').toString();
                          final String category = (data['category'] ?? 'Genel').toString();
                          final String desc = (data['description'] ?? '').toString();
                          final String deadline = (data['deadline'] ?? 'Belirtilmedi').toString();
                          final String budget = _formatPrice(data['budget']);
                          final String employerName = (data['employerName'] ?? 'İşveren').toString();
                          final String employerUsername = (data['employerUsername'] ?? '').toString();
                          final bool isMyJob = (data['employerUid'] ?? '') == myUid;
                          final bool hasProposed = myProposedJobIds.contains(jobId);
                          final int proposalCount = jobProposalCounts[jobId] ?? 0;

                          return _buildNewJobCard(
                            jobId: jobId,
                            title: title,
                            category: category,
                            desc: desc,
                            deadline: deadline,
                            budget: budget,
                            employerName: employerName,
                            employerUsername: employerUsername,
                            proposalCount: proposalCount,
                            isMyJob: isMyJob,
                            hasProposed: hasProposed,
                            darkBlue: darkBlue,
                            tealColor: tealColor,
                            onProposalsTap: isMyJob
                                ? () => _showJobProposalsSheet(
                                      jobId: jobId,
                                      jobTitle: title,
                                      allOffers: allOffers,
                                      isMyJob: true,
                                    )
                                : null,
                          );
                        }),
                      const SizedBox(height: 28),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "$_selectedPeriod Teklif Grafiği",
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: darkBlue),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.black12),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _selectedPeriod,
                                isDense: true,
                                icon: const Icon(Icons.keyboard_arrow_down, size: 16),
                                style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w600),
                                items: const [
                                  DropdownMenuItem(value: "Bu Ay", child: Text("Bu Ay")),
                                  DropdownMenuItem(value: "Tüm Zamanlar", child: Text("Tüm Zamanlar")),
                                ],
                                onChanged: (val) {
                                  if (val != null) setState(() => _selectedPeriod = val);
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        height: 160,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            const Positioned(
                              bottom: 0,
                              left: 0,
                              right: 0,
                              child: ClipRRect(
                                borderRadius: BorderRadius.only(
                                  bottomLeft: Radius.circular(16),
                                  bottomRight: Radius.circular(16),
                                ),
                                child: WaveChart(color: darkBlue),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(20.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    "Teklif Sayısı",
                                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: darkBlue),
                                  ),
                                  const Spacer(),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        "$chartCount",
                                        style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: darkBlue),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFDCFCE7),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          "%$approvalPct Onay",
                                          style: const TextStyle(
                                            color: Color(0xFF166534),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildNewJobCard({
    required String jobId,
    required String title,
    required String category,
    required String desc,
    required String deadline,
    required String budget,
    required String employerName,
    required String employerUsername,
    required int proposalCount,
    required bool isMyJob,
    required bool hasProposed,
    required Color darkBlue,
    required Color tealColor,
    required VoidCallback? onProposalsTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: tealColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  category,
                  style: TextStyle(color: darkBlue, fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                "₺$budget Bütçe",
                style: TextStyle(color: darkBlue, fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold, color: darkBlue),
          ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              desc,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5, color: Colors.black54, height: 1.4),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.person_outline, size: 15, color: Colors.black45),
              const SizedBox(width: 4),
              Text(
                employerUsername.isNotEmpty ? "@$employerUsername" : employerName,
                style: const TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.calendar_today_outlined, size: 13, color: Colors.black45),
              const SizedBox(width: 4),
              Text(deadline, style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10.0),
            child: Divider(height: 1, color: Colors.black12),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: isMyJob ? onProposalsTap : null,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                  child: Row(
                    children: [
                      Icon(Icons.groups_outlined, size: 18, color: tealColor),
                      const SizedBox(width: 6),
                      Text(
                        "$proposalCount kişi teklif verdi",
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: darkBlue,
                          decoration: (isMyJob && proposalCount > 0)
                              ? TextDecoration.underline
                              : TextDecoration.none,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (isMyJob)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    "Senin İlanın",
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black54),
                  ),
                )
              else if (hasProposed)
                InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const OffersScreen()),
                  ),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle_outline, size: 15, color: Color(0xFF166534)),
                        SizedBox(width: 6),
                        Text(
                          "Teklif Verildi",
                          style: TextStyle(
                            color: Color(0xFF166534),
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => NewDraftScreen(
                          jobId: jobId,
                          initialTitle: title,
                          initialRecipientUsername: employerUsername,
                          initialCustomerName: employerName,
                          initialCategory: category,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.send, size: 14, color: Colors.white),
                  label: const Text(
                    "Teklif Ver",
                    style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tealColor,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    minimumSize: const Size(0, 0),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    String sub,
    IconData icon,
    Color bgColor,
    Color textColor, {
    VoidCallback? onTap,
  }) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: textColor, size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(color: textColor.withValues(alpha: 0.9), fontSize: 13, fontWeight: FontWeight.w500),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, color: textColor.withValues(alpha: 0.6), size: 12),
                ],
              ),
              const SizedBox(height: 12),
              Text(value, style: TextStyle(color: textColor, fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(sub, style: TextStyle(color: textColor.withValues(alpha: 0.7), fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}
