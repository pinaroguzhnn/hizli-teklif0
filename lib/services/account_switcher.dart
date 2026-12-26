import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../screens/home_screen.dart';

class SavedAccount {
  final String email;
  final String name;
  final String password;

  SavedAccount({
    required this.email,
    required this.name,
    required this.password,
  });

  Map<String, dynamic> toJson() => {
        'email': email,
        'name': name,
        'password': password,
      };

  factory SavedAccount.fromJson(Map<String, dynamic> json) => SavedAccount(
        email: json['email'] ?? '',
        name: json['name'] ?? '',
        password: json['password'] ?? '',
      );
}

class AccountSwitcher {
  static const String _key = 'saved_accounts';

  // Giriş yapıldığında hesabı listeye ekler/günceller
  static Future<void> saveAccount({
    required String email,
    required String name,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final accounts = await getAccounts();

    accounts.removeWhere((a) => a.email.toLowerCase() == email.toLowerCase());
    accounts.insert(0, SavedAccount(email: email, name: name, password: password));

    final encoded = jsonEncode(accounts.map((a) => a.toJson()).toList());
    await prefs.setString(_key, encoded);
  }

  // Kayıtlı tüm hesapları getirir
  static Future<List<SavedAccount>> getAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];

    final List decoded = jsonDecode(raw);
    return decoded.map((e) => SavedAccount.fromJson(e)).toList();
  }

  // Tek tıkla seçili hesaba geçiş yapar
  static Future<void> switchToAccount(SavedAccount account) async {
    await FirebaseAuth.instance.signOut();
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: account.email,
      password: account.password,
    );
  }

  // Listeden hesap siler
  static Future<void> removeAccount(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final accounts = await getAccounts();
    accounts.removeWhere((a) => a.email.toLowerCase() == email.toLowerCase());
    final encoded = jsonEncode(accounts.map((a) => a.toJson()).toList());
    await prefs.setString(_key, encoded);
  }
}

Future<void> showAccountSwitcherSheet(
  BuildContext context,
  VoidCallback onAddAccount,
) async {
  final accounts = await AccountSwitcher.getAccounts();
  final currentEmail = FirebaseAuth.instance.currentUser?.email;

  if (!context.mounted) return;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final double sheetHeight = MediaQuery.of(ctx).size.height * 0.45;
      return SafeArea(
        child: Container(
          constraints: BoxConstraints(
            minHeight: sheetHeight,
            maxHeight: MediaQuery.of(ctx).size.height * 0.75,
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                margin: const EdgeInsets.only(bottom: 18),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                'Hesap Değiştir',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0B2545),
                ),
              ),
              const SizedBox(height: 16),
              if (accounts.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'Henüz kayıtlı başka hesap yok.\nAşağıdan yeni hesap ekleyebilirsiniz.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54, fontSize: 13.5),
                  ),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: accounts.map((acc) {
                      final isActive = acc.email == currentEmail;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        leading: CircleAvatar(
                          radius: 22,
                          backgroundColor: isActive
                              ? const Color(0xFF60BDB0)
                              : const Color(0xFF0B2545),
                          child: Text(
                            acc.name.isNotEmpty ? acc.name[0].toUpperCase() : '?',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          acc.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(acc.email),
                        trailing: isActive
                            ? const Icon(
                                Icons.check_circle,
                                color: Color(0xFF60BDB0),
                              )
                            : null,
                        onTap: () async {
                          Navigator.pop(ctx);
                          if (!isActive) {
                            try {
                              await AccountSwitcher.switchToAccount(acc);
                              if (context.mounted) {
                                Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const HomeScreen(),
                                  ),
                                  (route) => false,
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Hesap değiştirilemedi: $e'),
                                  ),
                                );
                              }
                            }
                          }
                        },
                      );
                    }).toList(),
                  ),
                ),
              const Divider(height: 24),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                leading: const CircleAvatar(
                  radius: 22,
                  backgroundColor: Color(0xFFE8EEF5),
                  child: Icon(Icons.add, color: Color(0xFF0B2545)),
                ),
                title: const Text(
                  'Hesap Ekle',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0B2545),
                    fontSize: 15.5,
                  ),
                ),
                subtitle: const Text('Yeni bir hesapla giriş yap'),
                onTap: () {
                  Navigator.pop(ctx);
                  onAddAccount();
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}
