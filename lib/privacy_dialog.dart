import 'package:flutter/material.dart';

void showPrivacyPolicyDialog(BuildContext context) {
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
                "Ad-soyad, e-posta adresi, müşteri kayıtları ve teklif içerikleriniz Google Firebase altyapısında şifrelenerek saklanır ve yalnızca sizin kullanıcı kimliğiniz (UID) ile erişilebilir.",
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
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: darkBlue,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text("Okudum, Anladım", style: TextStyle(color: Colors.white)),
          ),
        ],
      );
    },
  );
}