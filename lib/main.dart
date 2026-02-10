import 'package:flutter/material.dart';
import 'package:medivault/home_page.dart';
import 'package:medivault/games_page.dart';
import 'package:medivault/charity_page.dart';
import 'package:medivault/doctors_page.dart';
import 'package:medivault/login_page.dart';
import 'package:medivault/past_reports_page.dart'; // Import the new page
import 'package:medivault/chatbot_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MediVaultApp());
}

class MediVaultApp extends StatefulWidget {
  const MediVaultApp({super.key});

  @override
  State<MediVaultApp> createState() => _MediVaultAppState();
}

class _MediVaultAppState extends State<MediVaultApp> {
  bool _isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkLoginStatus();
  }

  void _checkLoginStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    setState(() {
      _isLoggedIn = token != null;
    });
  }

  void _updateLoginStatus(bool status) {
    setState(() {
      _isLoggedIn = status;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MediVault',
      theme: ThemeData(
        primarySwatch: Colors.teal,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'Inter',
        scaffoldBackgroundColor: Colors.grey.shade50,
      ),
      home: _isLoggedIn
          ?  HomePage()
          : LoginPage(onLoginSuccess: _updateLoginStatus),
      routes: {
        '/home': (context) =>  HomePage(),
        '/games': (context) => const GamesPage(),
        '/charity': (context) => const CharityPage(),
        '/doctors': (context) => const DoctorsPage(),
        '/chatbot': (context) => const ChatbotPage(),
        '/past_reports': (context) => const PastReportsPage(),
      },
    );
  }
}
