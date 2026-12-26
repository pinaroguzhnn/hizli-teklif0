import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'home_screen.dart';

class EmailRegisterScreen extends StatefulWidget {
  const EmailRegisterScreen({super.key});

  @override
  State<EmailRegisterScreen> createState() => _EmailRegisterScreenState();
}

class _EmailRegisterScreenState extends State<EmailRegisterScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _acceptedPrivacy = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Kullanıcı adını temizleyen yardımcı (@ işaretini kaldırır, küçük harf ve boşluksuz yapar)
  String _normalizeUsername(String raw) {
    return raw.trim().replaceAll('@', '').replaceAll(' ', '').toLowerCase();
  }

  void _showPrivacyPolicyDialog() {
    const Color darkBlue = Color(0xFF0B2545);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.verified_user_outlined, color: darkBlue),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Gizlilik Politikası ve KVKK",
                  style: TextStyle(color: darkBlue, fontWeight: FontWeight.bold, fontSize: 17),
                ),
              ),
            ],
          ),
          content: const SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "1. Veri Sorumlusu ve Amaç",
                  style: TextStyle(fontWeight: FontWeight.bold, color: darkBlue, fontSize: 14),
                ),
                SizedBox(height: 4),
                Text(
                  "Hızlı Teklif uygulaması; freelancer ve işletmelerin müşteri ve teklif süreçlerini dijital ortamda güvenle yönetebilmesi amacıyla kişisel verilerinizi 6698 sayılı KVKK kapsamında işler.",
                  style: TextStyle(fontSize: 13, color: Colors.black87, height: 1.4),
                ),
                SizedBox(height: 12),
                Text(
                  "2. Toplanan Veriler ve Güvenlik",
                  style: TextStyle(fontWeight: FontWeight.bold, color: darkBlue, fontSize: 14),
                ),
                SizedBox(height: 4),
                Text(
                  "Ad-soyad, kullanıcı adı, e-posta adresi, müşteri kayıtları ve teklif içerikleriniz Google Firebase altyapısında şifrelenerek saklanır ve yalnızca sizin kullanıcı kimliğiniz (UID) ile erişilebilir.",
                  style: TextStyle(fontSize: 13, color: Colors.black87, height: 1.4),
                ),
                SizedBox(height: 12),
                Text(
                  "3. Kullanıcı Hakları",
                  style: TextStyle(fontWeight: FontWeight.bold, color: darkBlue, fontSize: 14),
                ),
                SizedBox(height: 4),
                Text(
                  "Kullanıcılar diledikleri zaman uygulama içerisinden müşteri ve teklif kayıtlarını güncelleyebilir, silebilir veya hesaplarını sonlandırabilir.",
                  style: TextStyle(fontSize: 13, color: Colors.black87, height: 1.4),
                ),
              ],
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                setState(() => _acceptedPrivacy = true);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: darkBlue,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text("Okudum, Onaylıyorum", style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _register() async {
    String name = _nameController.text.trim();
    String username = _normalizeUsername(_usernameController.text);
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();
    String confirmPassword = _confirmPasswordController.text.trim();

    if (name.isEmpty || username.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Lütfen tüm alanları doldurun!")),
      );
      return;
    }

    if (username.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Kullanıcı adı en az 3 karakter olmalıdır.")),
      );
      return;
    }

    if (password != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Şifreler birbiriyle eşleşmiyor!")),
      );
      return;
    }

    if (!_acceptedPrivacy) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Devam etmek için Gizlilik Politikası ve KVKK metnini onaylamalısınız."),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Kullanıcı adı daha önce alınmış mı kontrol et
      final existingUsername = await FirebaseFirestore.instance
          .collection('users')
          .where('username', isEqualTo: username)
          .limit(1)
          .get();

      if (existingUsername.docs.isNotEmpty) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("'@$username' kullanıcı adı zaten alınmış, başka bir tane deneyin.")),
          );
        }
        return;
      }

      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await userCredential.user?.updateDisplayName(name);

      if (userCredential.user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userCredential.user!.uid)
            .set({
          'uid': userCredential.user!.uid,
          'name': name,
          'username': username,
          'email': email.toLowerCase(),
          'kvkkAccepted': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Hoş geldin @$username! Kayıt başarılı.")),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      String message = "Kayıt yapılırken bir hata oluştu.";

      if (e.code == 'weak-password') {
        message = "Şifre çok zayıf! Şifreniz en az 6 karakter olmalıdır.";
      } else if (e.code == 'email-already-in-use') {
        message = "Bu e-posta adresi zaten başka bir hesap tarafından kullanılıyor.";
      } else if (e.code == 'invalid-email') {
        message = "Geçersiz bir e-posta adresi girdiniz.";
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Bir sorun oluştu: ${e.toString()}")),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Color darkBlue = const Color(0xFF0B2545);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: darkBlue),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F6F4),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(
                    child: Text(
                      'ht',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        fontStyle: FontStyle.italic,
                        color: darkBlue,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                "Kayıt Ol",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: darkBlue,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                "Bilgilerinizi girerek yeni bir hesap oluşturun.",
                style: TextStyle(fontSize: 14, color: Colors.black54),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _nameController,
                keyboardType: TextInputType.name,
                decoration: const InputDecoration(
                  labelText: "Adınız ve Soyadınız",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  labelText: "Kullanıcı Adınız (Örn: pinaroguzhan)",
                  prefixText: "@",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: "E-posta Adresiniz",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: "Şifreniz",
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_off : Icons.visibility,
                      color: Colors.black54,
                    ),
                    onPressed: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _confirmPasswordController,
                obscureText: _obscureConfirmPassword,
                decoration: InputDecoration(
                  labelText: "Şifrenizi Tekrar Girin",
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirmPassword ? Icons.visibility_off : Icons.visibility,
                      color: Colors.black54,
                    ),
                    onPressed: () {
                      setState(() => _obscureConfirmPassword = !_obscureConfirmPassword);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: _acceptedPrivacy,
                      activeColor: darkBlue,
                      onChanged: (value) {
                        setState(() {
                          _acceptedPrivacy = value ?? false;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: _showPrivacyPolicyDialog,
                      child: RichText(
                        text: TextSpan(
                          style: const TextStyle(fontSize: 12.5, color: Colors.black87, height: 1.4),
                          children: [
                            TextSpan(
                              text: "Gizlilik Politikası ve KVKK Aydınlatma Metni",
                              style: TextStyle(
                                color: darkBlue,
                                fontWeight: FontWeight.bold,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            const TextSpan(text: "'ni okudum, onaylıyorum."),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _register,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: darkBlue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Text(
                          "Kayıt Ol",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}