import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NewDraftScreen extends StatefulWidget {
  final String? initialTitle;
  final String? initialRecipientUsername;
  final String? initialCustomerName;
  final String? initialCategory;
  final String? jobId;

  const NewDraftScreen({
    super.key,
    this.initialTitle,
    this.initialRecipientUsername,
    this.initialCustomerName,
    this.initialCategory,
    this.jobId,
  });

  @override
  State<NewDraftScreen> createState() => _NewDraftScreenState();
}

class _NewDraftScreenState extends State<NewDraftScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _customerController = TextEditingController();
  final TextEditingController _recipientUsernameController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _termsController = TextEditingController(
    text: "En fazla 2 revize hakkı dahildir. Ödeme %50 başlangıçta, %50 teslimde alınır.",
  );

  String? _selectedCategory;
  String _selectedRevisionLimit = "2";
  bool _isSaving = false;

  final List<String> _categories = [
    "Yazılım Geliştirme",
    "Web Tasarım",
    "Mobil Uygulama",
    "UI/UX Tasarım",
    "E-Ticaret",
    "Danışmanlık",
    "Diğer",
  ];

  final List<String> _revisionOptions = ["1", "2", "3", "Sınırsız"];

  @override
  void initState() {
    super.initState();
    if (widget.initialTitle != null && widget.initialTitle!.isNotEmpty) {
      _titleController.text = widget.initialTitle!;
    }
    if (widget.initialRecipientUsername != null && widget.initialRecipientUsername!.isNotEmpty) {
      _recipientUsernameController.text = widget.initialRecipientUsername!;
    }
    if (widget.initialCustomerName != null && widget.initialCustomerName!.isNotEmpty) {
      _customerController.text = widget.initialCustomerName!;
    }
    if (widget.initialCategory != null && _categories.contains(widget.initialCategory)) {
      _selectedCategory = widget.initialCategory;
    }
  }

  String _normalizeUsername(String raw) {
    return raw.trim().replaceAll('@', '').replaceAll(' ', '').toLowerCase();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        String day = picked.day.toString().padLeft(2, '0');
        String month = picked.month.toString().padLeft(2, '0');
        _dateController.text = "$day.$month.${picked.year}";
      });
    }
  }

  void _showUserPicker() {
    final String uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    const Color darkBlue = Color(0xFF0B2545);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Kayıtlı Kullanıcı Seç",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkBlue),
              ),
              const SizedBox(height: 6),
              const Text(
                "Teklif göndermek istediğiniz kullanıcıyı seçin.",
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('users').snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: darkBlue));
                    }
                    final docs = (snapshot.data?.docs ?? []).where((doc) => doc.id != uid).toList();

                    if (docs.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20.0),
                        child: Text(
                          "Henüz başka kayıtlı kullanıcı görünmüyor. Alıcının kullanıcı adını doğrudan aşağıya yazabilirsiniz.",
                          style: TextStyle(color: Colors.black54),
                        ),
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: docs.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        final name = data['name'] ?? 'Kullanıcı';
                        final username = data['username'] ?? (data['email']?.toString().split('@').first ?? '');
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: darkBlue,
                            child: Text(
                              name.isNotEmpty ? name[0].toUpperCase() : "?",
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text("@$username", style: const TextStyle(color: Color(0xFF60BDB0), fontWeight: FontWeight.w600)),
                          onTap: () {
                            setState(() {
                              _customerController.text = name;
                              _recipientUsernameController.text = username;
                            });
                            Navigator.pop(context);
                          },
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

  Future<void> _saveOffer() async {
    final String title = _titleController.text.trim();
    final String customer = _customerController.text.trim();
    final String recipientUsername = _normalizeUsername(_recipientUsernameController.text);
    final String rawAmount = _amountController.text.trim().replaceAll(',', '.');
    final double amount = double.tryParse(rawAmount) ?? 0.0;

    if (title.isEmpty || customer.isEmpty || recipientUsername.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lütfen teklif başlığı, alıcı adı ve alıcı kullanıcı adını girin.")),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final User? user = FirebaseAuth.instance.currentUser;
      String senderName = (user?.displayName != null && user!.displayName!.trim().isNotEmpty)
          ? user.displayName!
          : (user?.email?.split('@').first ?? 'Gönderici');
      String senderUsername = _normalizeUsername(user?.email?.split('@').first ?? 'kullanici');

      if (user != null) {
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (userDoc.exists) {
          final data = userDoc.data();
          if (data?['username'] != null && data!['username'].toString().isNotEmpty) {
            senderUsername = data['username'].toString();
          }
          if (data?['name'] != null && data!['name'].toString().isNotEmpty) {
            senderName = data['name'].toString();
          }
        }
      }

      await FirebaseFirestore.instance.collection('offers').add({
        'userId': user?.uid ?? '',
        'senderName': senderName,
        'senderUsername': senderUsername,
        'customerName': customer,
        'recipientUsername': recipientUsername,
        'title': title,
        'category': _selectedCategory ?? 'Genel',
        'amount': amount,
        'description': _descriptionController.text.trim(),
        'dueDate': _dateController.text.trim().isEmpty ? 'Belirtilmedi' : _dateController.text.trim(),
        'terms': _termsController.text.trim(),
        'revisionLimit': _selectedRevisionLimit,
        'termsAccepted': false,
        'termsAcceptedAt': null,
        'status': 'Bekliyor',
        'jobId': widget.jobId ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Teklif '@$recipientUsername' kullanıcısına gönderildi!")),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gönderilirken hata oluştu: $e")),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _customerController.dispose();
    _recipientUsernameController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    _dateController.dispose();
    _termsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color darkBlue = Color(0xFF0B2545);
    const Color tealColor = Color(0xFF60BDB0);

    final bool isFromJob = widget.jobId != null && widget.jobId!.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: darkBlue),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isFromJob ? "İlana Teklif Ver" : "Teklif Gönder",
          style: const TextStyle(color: darkBlue, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isFromJob ? "İlan İçin Teklifiniz" : "Yeni Teklif Oluştur",
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: darkBlue),
              ),
              const SizedBox(height: 8),
              Text(
                isFromJob
                    ? "İşveren bilgileri otomatik dolduruldu, kendi fiyat ve teslim detaylarınızı girin."
                    : "Kullanıcı adı üzerinden karşı tarafa canlı teklif gönderin",
                style: const TextStyle(fontSize: 14, color: Colors.black54),
              ),
              const SizedBox(height: 24),

              _buildInputLabel("Teklif Başlığı"),
              _buildTextField(
                controller: _titleController,
                hint: "Örn: Mobil Uygulama Geliştirme",
                maxLength: 100,
              ),
              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildInputLabel("Alıcı Adı / Firma"),
                  if (!isFromJob)
                    GestureDetector(
                      onTap: _showUserPicker,
                      child: const Padding(
                        padding: EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          children: [
                            Icon(Icons.person_search_outlined, size: 16, color: tealColor),
                            SizedBox(width: 4),
                            Text(
                              "Kayıtlı Kullanıcı Seç",
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: tealColor),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              _buildTextField(
                controller: _customerController,
                hint: "Alıcının adını veya firma adını girin",
              ),
              const SizedBox(height: 16),

              _buildInputLabel("Alıcı Kullanıcı Adı"),
              _buildTextField(
                controller: _recipientUsernameController,
                hint: "kullaniciadi",
                prefixText: "@",
              ),
              const SizedBox(height: 16),

              _buildInputLabel("Teklif Tutarı (₺)"),
              _buildTextField(
                controller: _amountController,
                hint: "Örn: 15000",
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 16),

              _buildInputLabel("Kategori"),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _selectedCategory,
                    hint: const Text("Kategori seçin", style: TextStyle(color: Colors.black38, fontSize: 14)),
                    items: _categories.map((String category) {
                      return DropdownMenuItem<String>(
                        value: category,
                        child: Text(category, style: const TextStyle(fontSize: 14, color: darkBlue)),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedCategory = value;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              _buildInputLabel("Açıklama"),
              TextField(
                controller: _descriptionController,
                maxLines: 4,
                maxLength: 500,
                decoration: InputDecoration(
                  hintText: "İş kapsamı ve teslim şartlarını yazın...",
                  hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.black12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.black12),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              _buildInputLabel("Son Teslim Tarihi"),
              TextField(
                controller: _dateController,
                readOnly: true,
                onTap: _selectDate,
                decoration: InputDecoration(
                  hintText: "Tarih Seçiniz",
                  hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
                  suffixIcon: const Icon(Icons.calendar_today_outlined, color: Colors.black45, size: 20),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.black12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.black12),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              _buildInputLabel("Revize Hakkı"),
              Wrap(
                spacing: 8,
                children: _revisionOptions.map((opt) {
                  final bool isSelected = _selectedRevisionLimit == opt;
                  return ChoiceChip(
                    label: Text(opt == "Sınırsız" ? opt : "$opt Revize"),
                    selected: isSelected,
                    selectedColor: darkBlue,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : darkBlue,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    onSelected: (_) {
                      setState(() {
                        _selectedRevisionLimit = opt;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              _buildInputLabel("Sözleşme / Çalışma Şartları"),
              TextField(
                controller: _termsController,
                maxLines: 3,
                maxLength: 300,
                decoration: InputDecoration(
                  hintText: "Ödeme koşulları, teslim ve revize şartları...",
                  hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.black12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: Colors.black12),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveOffer,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tealColor,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : const Text(
                          "Teklifi Gönder",
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(text, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF0B2545))),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    String? prefixText,
    int? maxLength,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      maxLength: maxLength,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        prefixText: prefixText,
        hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Colors.black12)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Colors.black12)),
      ),
    );
  }
}
