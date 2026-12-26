import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dashboard_screen.dart';
import 'offers_screen.dart';
import 'customers_screen.dart';
import 'reports_screen.dart';
import 'profile_screen.dart';
import '../services/account_switcher.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final Color darkBlue = const Color(0xFF0B2545);

  final List<Widget> _pages = [
    const DashboardScreen(),
    const OffersScreen(),
    const CustomersScreen(),
    const ReportsScreen(),
    const ProfileScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _openAccountSwitcher() {
    showAccountSwitcherSheet(context, () {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    });
  }

  Uint8List? _decodePhoto(String base64Str) {
    if (base64Str.isEmpty) return null;
    try {
      return base64Decode(base64Str);
    } catch (_) {
      return null;
    }
  }

  String _getInitials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.isEmpty || words[0].isEmpty) return "HT";
    if (words.length == 1) return words[0][0].toUpperCase();
    return "${words[0][0]}${words[1][0]}".toUpperCase();
  }

  Widget _buildProfileAvatar({required bool isSelected}) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Icon(isSelected ? Icons.person : Icons.person_outline);
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        String photoBase64 = '';
        String name = user.displayName ?? user.email?.split('@').first ?? 'HT';

        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>?;
          photoBase64 = (data?['photoBase64'] ?? '').toString();
          if (data?['name'] != null && data!['name'].toString().trim().isNotEmpty) {
            name = data['name'].toString();
          }
        }

        final Uint8List? photoBytes = _decodePhoto(photoBase64);

        return GestureDetector(
          onLongPress: _openAccountSwitcher,
          child: Container(
            padding: const EdgeInsets.all(1.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? darkBlue : Colors.transparent,
                width: 1.8,
              ),
            ),
            child: CircleAvatar(
              radius: 12,
              backgroundColor: darkBlue,
              backgroundImage: photoBytes != null ? MemoryImage(photoBytes) : null,
              child: photoBytes == null
                  ? Text(
                      _getInitials(name),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        selectedItemColor: darkBlue,
        unselectedItemColor: Colors.black54,
        onTap: _onItemTapped,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Anasayfa',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.description_outlined),
            activeIcon: Icon(Icons.description),
            label: 'Teklifler',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            activeIcon: Icon(Icons.people),
            label: 'Müşteriler',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.show_chart),
            activeIcon: Icon(Icons.show_chart),
            label: 'Raporlar',
          ),
          BottomNavigationBarItem(
            icon: _buildProfileAvatar(isSelected: false),
            activeIcon: _buildProfileAvatar(isSelected: true),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
