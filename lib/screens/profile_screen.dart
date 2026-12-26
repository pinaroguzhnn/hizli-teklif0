import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import '../services/account_switcher.dart';
import 'digital_card_screen.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final Color darkBlue = const Color(0xFF0B2545);
  final Color tealColor = const Color(0xFF60BDB0);
  final Color topBgColor = const Color(0xFFF2F5F2);

  final User? _currentUser = FirebaseAuth.instance.currentUser;
  final ImagePicker _picker = ImagePicker();

  String _name = "";
  String _username = "";
  String _bio = "";
  String _phone = "";
  String _title = "";
  String _photoBase64 = "";
  bool _isLoadingProfile = true;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  String _normalizeUsername(String raw) {
    return raw.trim().replaceAll('@', '').replaceAll(' ', '').toLowerCase();
  }

  String _getInitials(String name) {
    List<String> words = name.trim().split(RegExp(r'\s+'));
    if (words.isEmpty || words[0].isEmpty) return "HT";
    if (words.length == 1) return words[0][0].toUpperCase();
    return "${words[0][0]}${words[1][0]}".toUpperCase();
  }

  Uint8List? _decodePhoto(String base64Str) {
    if (base64Str.isEmpty) return null;
    try {
      return base64Decode(base64Str);
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickAndSaveProfilePhoto({VoidCallback? onUpdated}) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 400,
        maxHeight: 400,
        imageQuality: 70,
      );

      if (pickedFile == null) return;

      final Uint8List bytes = await pickedFile.readAsBytes();
      final String base64Image = base64Encode(bytes);

      if (_currentUser != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(_currentUser.uid)
            .set({'photoBase64': base64Image}, SetOptions(merge: true));
      }

      if (mounted) {
        setState(() {
          _photoBase64 = base64Image;
        });
        onUpdated?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profil fotoğrafınız güncellendi!")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Fotoğraf seçilirken hata oluştu: $e")),
        );
      }
    }
  }

  Future<void> _removeProfilePhoto({VoidCallback? onUpdated}) async {
    if (_currentUser != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser.uid)
          .set({'photoBase64': ''}, SetOptions(merge: true));
    }
    if (mounted) {
      setState(() {
        _photoBase64 = "";
      });
      onUpdated?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Profil fotoğrafı kaldırıldı.")),
      );
    }
  }

  Future<void> _loadUserProfile() async {
    if (_currentUser == null) return;

    String fallbackName = (_currentUser.displayName != null && _currentUser.displayName!.trim().isNotEmpty)
        ? _currentUser.displayName!
        : (_currentUser.email?.split('@').first ?? "Kullanıcı");
    String fallbackUsername = _normalizeUsername(_currentUser.email?.split('@').first ?? "kullanici");

    try {
      final docRef = FirebaseFirestore.instance.collection('users').doc(_currentUser.uid);
      final doc = await docRef.get();

      if (doc.exists) {
        final data = doc.data()!;
        if (mounted) {
          setState(() {
            _name = (data['name'] ?? fallbackName).toString();
            _username = (data['username'] ?? fallbackUsername).toString();
            _bio = (data['bio'] ?? '').toString();
            _phone = (data['phone'] ?? '').toString();
            _title = (data['title'] ?? 'Freelancer / İşletme').toString();
            _photoBase64 = (data['photoBase64'] ?? '').toString();
            _isLoadingProfile = false;
          });
        }
      } else {
        await docRef.set({
          'uid': _currentUser.uid,
          'name': fallbackName,
          'username': fallbackUsername,
          'email': (_currentUser.email ?? '').toLowerCase(),
          'bio': '',
          'phone': '',
          'title': 'Freelancer / İşletme',
          'photoBase64': '',
          'createdAt': FieldValue.serverTimestamp(),
        });
        if (mounted) {
          setState(() {
            _name = fallbackName;
            _username = fallbackUsername;
            _title = 'Freelancer / İşletme';
            _isLoadingProfile = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _name = fallbackName;
          _username = fallbackUsername;
          _isLoadingProfile = false;
        });
      }
    }
  }

  void _showEditProfileSheet() {
    final nameCtrl = TextEditingController(text: _name);
    final usernameCtrl = TextEditingController(text: _username);
    final titleCtrl = TextEditingController(text: _title);
    final phoneCtrl = TextEditingController(text: _phone);
    final bioCtrl = TextEditingController(text: _bio);
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final Uint8List? currentPhotoBytes = _decodePhoto(_photoBase64);

            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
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
                          "Profili Düzenle",
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: darkBlue),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: () => _pickAndSaveProfilePhoto(
                              onUpdated: () => setSheetState(() {}),
                            ),
                            child: Stack(
                              children: [
                                CircleAvatar(
                                  radius: 44,
                                  backgroundColor: darkBlue,
                                  backgroundImage: currentPhotoBytes != null
                                      ? MemoryImage(currentPhotoBytes)
                                      : null,
                                  child: currentPhotoBytes == null
                                      ? Text(
                                          _getInitials(_name),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 28,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        )
                                      : null,
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: tealColor,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                    child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              TextButton(
                                onPressed: () => _pickAndSaveProfilePhoto(
                                  onUpdated: () => setSheetState(() {}),
                                ),
                                child: Text(
                                  "Galeriden Fotoğraf Seç",
                                  style: TextStyle(
                                    color: darkBlue,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                              if (currentPhotoBytes != null)
                                TextButton(
                                  onPressed: () => _removeProfilePhoto(
                                    onUpdated: () => setSheetState(() {}),
                                  ),
                                  child: const Text(
                                    "Kaldır",
                                    style: TextStyle(color: Colors.redAccent, fontSize: 13),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: "Ad Soyad",
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: usernameCtrl,
                      decoration: const InputDecoration(
                        labelText: "Kullanıcı Adı",
                        prefixText: "@",
                        prefixIcon: Icon(Icons.alternate_email),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: "Unvan / Uzmanlık (Örn: Mobil Geliştirici)",
                        prefixIcon: Icon(Icons.work_outline),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: "Telefon Numarası",
                        prefixIcon: Icon(Icons.phone_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: bioCtrl,
                      maxLines: 3,
                      maxLength: 150,
                      decoration: const InputDecoration(
                        labelText: "Biyografi / Hakkımda",
                        prefixIcon: Icon(Icons.info_outline),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                final newName = nameCtrl.text.trim();
                                final newUsername = _normalizeUsername(usernameCtrl.text);

                                if (newName.isEmpty || newUsername.length < 3) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text("Ad soyad ve en az 3 karakterli kullanıcı adı girin.")),
                                  );
                                  return;
                                }

                                setSheetState(() => isSaving = true);

                                try {
                                  if (newUsername != _username) {
                                    final check = await FirebaseFirestore.instance
                                        .collection('users')
                                        .where('username', isEqualTo: newUsername)
                                        .limit(1)
                                        .get();

                                    if (check.docs.isNotEmpty) {
                                      setSheetState(() => isSaving = false);
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text("'@$newUsername' kullanıcı adı zaten kullanılıyor.")),
                                        );
                                      }
                                      return;
                                    }
                                  }

                                  await _currentUser?.updateDisplayName(newName);

                                  await FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(_currentUser!.uid)
                                      .set({
                                    'name': newName,
                                    'username': newUsername,
                                    'title': titleCtrl.text.trim(),
                                    'phone': phoneCtrl.text.trim(),
                                    'bio': bioCtrl.text.trim(),
                                  }, SetOptions(merge: true));

                                  if (mounted) {
                                    setState(() {
                                      _name = newName;
                                      _username = newUsername;
                                      _title = titleCtrl.text.trim();
                                      _phone = phoneCtrl.text.trim();
                                      _bio = bioCtrl.text.trim();
                                    });
                                  }

                                  if (context.mounted) {
                                    Navigator.pop(context);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text("Profil bilgileriniz güncellendi!")),
                                    );
                                  }
                                } catch (e) {
                                  setSheetState(() => isSaving = false);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text("Hata: $e")),
                                    );
                                  }
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: darkBlue,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: isSaving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                              )
                            : const Text(
                                "Değişiklikleri Kaydet",
                                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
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

  void _showChangePasswordDialog() {
    final currentPassCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool isUpdating = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text(
                "Şifre Değiştir",
                style: TextStyle(color: darkBlue, fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: currentPassCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: "Mevcut Şifreniz",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newPassCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: "Yeni Şifre (En az 6 karakter)",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirmPassCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: "Yeni Şifre Tekrar",
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isUpdating ? null : () => Navigator.pop(context),
                  child: const Text("İptal", style: TextStyle(color: Colors.black54)),
                ),
                ElevatedButton(
                  onPressed: isUpdating
                      ? null
                      : () async {
                          final currentPass = currentPassCtrl.text.trim();
                          final newPass = newPassCtrl.text.trim();
                          final confirmPass = confirmPassCtrl.text.trim();

                          if (currentPass.isEmpty || newPass.length < 6) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Mevcut şifrenizi ve en az 6 haneli yeni şifrenizi girin.")),
                            );
                            return;
                          }
                          if (newPass != confirmPass) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Yeni şifreler eşleşmiyor.")),
                            );
                            return;
                          }

                          setDialogState(() => isUpdating = true);

                          try {
                            final email = _currentUser?.email ?? '';
                            final cred = EmailAuthProvider.credential(email: email, password: currentPass);
                            await _currentUser?.reauthenticateWithCredential(cred);
                            await _currentUser?.updatePassword(newPass);

                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Şifreniz başarıyla güncellendi!")),
                              );
                            }
                          } on FirebaseAuthException catch (e) {
                            setDialogState(() => isUpdating = false);
                            String msg = "Şifre güncellenemedi.";
                            if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
                              msg = "Mevcut şifreniz hatalı!";
                            } else if (e.code == 'requires-recent-login') {
                              msg = "Güvenlik gereği yeniden giriş yapıp tekrar deneyin.";
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                            }
                          } catch (e) {
                            setDialogState(() => isUpdating = false);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Hata: $e")));
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(backgroundColor: darkBlue),
                  child: isUpdating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text("Güncelle", style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showPrivacyPolicyDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.verified_user_outlined, color: darkBlue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Gizlilik Politikası ve KVKK",
                  style: TextStyle(color: darkBlue, fontWeight: FontWeight.bold, fontSize: 17),
                ),
              ),
            ],
          ),
          content: const SingleChildScrollView(
            child: Text(
              "Hızlı Teklif uygulaması; kişisel verilerinizi, müşteri kayıtlarınızı ve teklif süreçlerinizi 6698 sayılı KVKK kapsamında Google Firebase altyapısında şifrelenmiş olarak saklar. Verileriniz üçüncü taraflarla paylaşılmaz ve dilediğiniz zaman güncelleyebilir veya silebilirsiniz.",
              style: TextStyle(fontSize: 13.5, color: Colors.black87, height: 1.5),
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(backgroundColor: darkBlue),
              child: const Text("Anladım", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _openAccountSwitcher() {
    showAccountSwitcherSheet(context, () {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    });
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final String myUid = _currentUser?.uid ?? '';
    final Uint8List? photoBytes = _decodePhoto(_photoBase64);

    return Scaffold(
      backgroundColor: Colors.white,
      body: _isLoadingProfile
          ? Center(child: CircularProgressIndicator(color: darkBlue))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('offers').snapshots(),
              builder: (context, snapshot) {
                final allDocs = snapshot.data?.docs ?? [];
                int sentCount = 0;
                int receivedCount = 0;
                int approvedCount = 0;

                for (var doc in allDocs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final bool isSender = (data['userId'] ?? '') == myUid;
                  final bool isReceiver = _username.isNotEmpty &&
                      (data['recipientUsername'] ?? '').toString().toLowerCase() == _username;

                  if (isSender) sentCount++;
                  if (isReceiver) receivedCount++;
                  if ((isSender || isReceiver) && (data['status'] ?? '') == 'Onaylandı') {
                    approvedCount++;
                  }
                }

                return SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ÜST BAR
                      Container(
                        color: topBgColor,
                        padding: const EdgeInsets.only(top: 50, left: 24, right: 24, bottom: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _username.isNotEmpty ? "@$_username" : "Profil",
                                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: darkBlue),
                                ),
                                IconButton(
                                  icon: Icon(Icons.edit_outlined, color: darkBlue, size: 26),
                                  onPressed: _showEditProfileSheet,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            Row(
                              children: [
                                GestureDetector(
                                  onTap: () => _pickAndSaveProfilePhoto(),
                                  child: Stack(
                                    children: [
                                      CircleAvatar(
                                        radius: 38,
                                        backgroundColor: darkBlue,
                                        backgroundImage: photoBytes != null ? MemoryImage(photoBytes) : null,
                                        child: photoBytes == null
                                            ? Text(
                                                _getInitials(_name),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 26,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              )
                                            : null,
                                      ),
                                      Positioned(
                                        bottom: 0,
                                        right: 0,
                                        child: Container(
                                          padding: const EdgeInsets.all(5),
                                          decoration: BoxDecoration(
                                            color: tealColor,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.white, width: 2),
                                          ),
                                          child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 20),
                                Expanded(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                                    children: [
                                      _buildInstaStat("$sentCount", "Gönderilen"),
                                      _buildInstaStat("$receivedCount", "Gelen"),
                                      _buildInstaStat("$approvedCount", "Onaylı İş"),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            Text(
                              _name,
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: darkBlue),
                            ),
                            if (_title.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                _title,
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: tealColor),
                              ),
                            ],
                            if (_bio.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                _bio,
                                style: const TextStyle(fontSize: 13, color: Colors.black87, height: 1.3),
                              ),
                            ],
                            const SizedBox(height: 16),

                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 40,
                                    child: OutlinedButton(
                                      onPressed: _showEditProfileSheet,
                                      style: OutlinedButton.styleFrom(
                                        backgroundColor: Colors.white,
                                        side: BorderSide(color: darkBlue.withValues(alpha: 0.3)),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      child: Text(
                                        "Profili Düzenle",
                                        style: TextStyle(color: darkBlue, fontWeight: FontWeight.bold, fontSize: 13.5),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: SizedBox(
                                    height: 40,
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (_) => const DigitalCardScreen()),
                                        );
                                      },
                                      icon: const Icon(Icons.badge_outlined, size: 17, color: Colors.white),
                                      label: const Text(
                                        "Dijital Kartvizit",
                                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: darkBlue,
                                        padding: const EdgeInsets.symmetric(horizontal: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Kişisel Bilgiler",
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: darkBlue),
                            ),
                            const SizedBox(height: 12),
                            _buildInfoTile(Icons.alternate_email, "Kullanıcı Adı", "@$_username", onTap: _showEditProfileSheet),
                            _buildInfoTile(Icons.email_outlined, "E-posta Adresi", _currentUser?.email ?? "-"),
                            _buildInfoTile(
                              Icons.phone_outlined,
                              "Telefon",
                              _phone.isNotEmpty ? _phone : "Eklenmedi (Dokunup ekleyin)",
                              onTap: _showEditProfileSheet,
                            ),

                            const SizedBox(height: 24),
                            Text(
                              "Hesap ve Güvenlik",
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: darkBlue),
                            ),
                            const SizedBox(height: 12),
                            _buildActionTile(
                              icon: Icons.lock_outline,
                              title: "Şifre Değiştir",
                              subtitle: "Hesap şifrenizi güncelleyin",
                              onTap: _showChangePasswordDialog,
                            ),
                            _buildActionTile(
                              icon: Icons.verified_user_outlined,
                              title: "Gizlilik Politikası ve KVKK",
                              subtitle: "Veri güvenliği ve kullanım koşulları",
                              onTap: _showPrivacyPolicyDialog,
                            ),
                            const SizedBox(height: 12),
                            _buildActionTile(
                              icon: Icons.logout,
                              title: "Çıkış Yap",
                              subtitle: "Hesabınızdan güvenli çıkış yapın",
                              iconColor: Colors.redAccent,
                              textColor: Colors.redAccent,
                              onTap: _signOut,
                            ),
                            _buildActionTile(
                              icon: Icons.person_add_alt_1_outlined,
                              title: "Hesap Ekle",
                              subtitle: "Başka bir hesap ekle veya hesap değiştir",
                              iconColor: tealColor,
                              textColor: darkBlue,
                              onTap: _openAccountSwitcher,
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

  Widget _buildInstaStat(String count, String label) {
    return Column(
      children: [
        Text(
          count,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkBlue),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _buildInfoTile(IconData icon, String label, String value, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF9F9F9),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, color: darkBlue, size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
                  const SizedBox(height: 2),
                  Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: darkBlue)),
                ],
              ),
            ),
            if (onTap != null) const Icon(Icons.chevron_right, color: Colors.black38, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? iconColor,
    Color? textColor,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.black12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor ?? darkBlue, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: textColor ?? darkBlue),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: textColor ?? Colors.black38, size: 20),
          ],
        ),
      ),
    );
  }
}
