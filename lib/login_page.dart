import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'package:medivault/home_page.dart';

// --- Centralized Color Palette and Theme
class AppColors {
  static const Color primaryTeal = Color(0xFF4DB6AC);
  static const Color secondaryPink = Color(0xFFF48FB1);
  static const Color accentPurple = Color(0xFFBA68C8);
  static const Color backgroundLight = Color(0xFFF8F9FA);
  static const Color textDark = Color(0xFF212529);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color cardShadow = Color(0x33000000);

  // New Dark Theme Colors
  static const Color darkBackground = Color(0xFF121212);
  static const Color darkCard = Color(0xFF1E1E1E);
  static const Color darkText = Color(0xFFE0E0E0);
  static const Color darkHintText = Color(0xFFB0B0B0);
  static const Color darkInputField = Color(0xFF2C2C2C);
}

class AppTextStyles {
  static final TextStyle headline1 = GoogleFonts.pressStart2p(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: AppColors.darkText,
  );

  static final TextStyle subtitle1 = GoogleFonts.inter(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.darkText,
  );

  static final TextStyle bodyText1 = GoogleFonts.inter(
    fontSize: 16,
    color: AppColors.darkText,
  );

  static final TextStyle buttonText = GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.cardLight,
  );

  static final TextStyle cardTitle = GoogleFonts.inter(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    color: AppColors.darkText,
  );

  static final TextStyle cardDescription = GoogleFonts.inter(
    fontSize: 12,
    color: AppColors.darkHintText,
  );
}
// --- End Color Palette and Theme

enum CatMood { neutral, happy, sad }

class LoginPage extends StatefulWidget {
  final Function(bool) onLoginSuccess;

  const LoginPage({super.key, required this.onLoginSuccess});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with SingleTickerProviderStateMixin {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String? _errorMessage;
  CatMood _catMood = CatMood.happy;

  final String _apiBaseUrl = 'http://localhost:8000/api';

  Timer? _catMoodTimer;

  late AnimationController _animationController;
  late Animation<Alignment> _animation;

  @override
  void initState() {
    super.initState();
    _usernameController.addListener(_onTyping);
    _passwordController.addListener(_onTyping);

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 15),
    )..repeat(reverse: true);
    _animation = Tween<Alignment>(
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOutQuad,
    ));
  }

  @override
  void dispose() {
    _usernameController.removeListener(_onTyping);
    _passwordController.removeListener(_onTyping);
    _usernameController.dispose();
    _passwordController.dispose();
    _catMoodTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  void _onTyping() {
    if (_catMood == CatMood.happy && (_usernameController.text.isNotEmpty || _passwordController.text.isNotEmpty)) {
      _updateCatMood(CatMood.neutral);
    }
  }

  void _updateCatMood(CatMood mood) {
    setState(() {
      _catMood = mood;
    });
    _catMoodTimer?.cancel();
    if (mood != CatMood.neutral) {
      _catMoodTimer = Timer(const Duration(seconds: 3), () {
        if (_usernameController.text.isEmpty && _passwordController.text.isEmpty) {
          setState(() {
            _catMood = CatMood.neutral;
          });
        }
      });
    }
  }

  String _getCatImageUrl() {
    switch (_catMood) {
      case CatMood.happy:
        return 'assets/happycat.png';
      case CatMood.sad:
        return 'assets/sadcat.png';
      case CatMood.neutral:
      default:
        return 'assets/neutralcat.png';
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) {
      _updateCatMood(CatMood.sad);
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _catMood = CatMood.neutral;
    });

    final String username = _usernameController.text;
    final String password = _passwordController.text;

    try {
      final response = await http.post(
        Uri.parse('$_apiBaseUrl/login/'),
        headers: <String, String>{
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(<String, String>{
          'username': username,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(response.body);
        final String token = responseData['token'];

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', token);

        _updateCatMood(CatMood.happy);
        widget.onLoginSuccess(true);

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const HomePage()),
          (Route<dynamic> route) => false,
        );
      } else {
        final Map<String, dynamic> errorData = jsonDecode(response.body);
        setState(() {
          _errorMessage = errorData['detail'] ?? 'Login failed. Please try again.';
        });
        _updateCatMood(CatMood.sad);
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'An error occurred: $e';
      });
      _updateCatMood(CatMood.sad);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) {
      _updateCatMood(CatMood.sad);
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _catMood = CatMood.neutral;
    });

    final String username = _usernameController.text;
    final String password = _passwordController.text;

    try {
      final response = await http.post(
        Uri.parse('$_apiBaseUrl/register/'),
        headers: <String, String>{
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode(<String, String>{
          'username': username,
          'password': password,
        }),
      );

      if (response.statusCode == 201) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Registration successful! Please log in.')),
          );
        }
        _updateCatMood(CatMood.happy);
        _usernameController.clear();
        _passwordController.clear();
      } else {
        final Map<String, dynamic> errorData = jsonDecode(response.body);
        setState(() {
          _errorMessage = errorData['username']?.first ??
              errorData['password']?.first ??
              errorData['detail'] ??
              'Registration failed.';
        });
        _updateCatMood(CatMood.sad);
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'An error occurred: $e';
      });
      _updateCatMood(CatMood.sad);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: _animation.value,
                end: Alignment.topRight,
                colors: [
                  Colors.grey.shade900,
                  Colors.indigo.shade900,
                  Colors.teal.shade900,
                ],
              ),
            ),
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Card(
                    elevation: 8,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    color: AppColors.darkCard,
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(75),
                              child: Image.asset(
                                _getCatImageUrl(),
                                width: 150,
                                height: 150,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(Icons.error, size: 100, color: Colors.red),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Welcome to MediVault',
                              style: AppTextStyles.headline1.copyWith(color: AppColors.primaryTeal),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            TextFormField(
                              controller: _usernameController,
                              onChanged: (text) => _onTyping(),
                              style: const TextStyle(color: AppColors.darkText),
                              decoration: InputDecoration(
                                labelText: 'Username',
                                labelStyle: const TextStyle(color: AppColors.darkHintText),
                                hintText: 'Enter your username',
                                hintStyle: const TextStyle(color: AppColors.darkHintText),
                                prefixIcon: Icon(Icons.person, color: AppColors.accentPurple),
                                filled: true,
                                fillColor: AppColors.darkInputField,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: AppColors.primaryTeal),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: AppColors.primaryTeal, width: 2),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter your username';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _passwordController,
                              onChanged: (text) => _onTyping(),
                              obscureText: true,
                              style: const TextStyle(color: AppColors.darkText),
                              decoration: InputDecoration(
                                labelText: 'Password',
                                labelStyle: const TextStyle(color: AppColors.darkHintText),
                                hintText: 'Enter your password',
                                hintStyle: const TextStyle(color: AppColors.darkHintText),
                                prefixIcon: Icon(Icons.lock, color: AppColors.secondaryPink),
                                filled: true,
                                fillColor: AppColors.darkInputField,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: AppColors.primaryTeal),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: AppColors.primaryTeal, width: 2),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter your password';
                                }
                                if (value.length < 6) {
                                  return 'Password must be at least 6 characters long';
                                }
                                return null;
                              },
                            ),
                            if (_errorMessage != null) ...[
                              const SizedBox(height: 16),
                              Text(
                                _errorMessage!,
                                style: AppTextStyles.bodyText1.copyWith(color: Colors.red.shade400),
                                textAlign: TextAlign.center,
                              ),
                            ],
                            const SizedBox(height: 24),
                            _isLoading
                                ? CircularProgressIndicator(color: AppColors.primaryTeal)
                                : Column(
                                    children: [
                                      ElevatedButton(
                                        onPressed: _login,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.primaryTeal,
                                          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          elevation: 5,
                                        ),
                                        child: Text(
                                          'Login',
                                          style: AppTextStyles.buttonText.copyWith(color: AppColors.darkText),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      OutlinedButton(
                                        onPressed: _register,
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.accentPurple,
                                          side: BorderSide(color: AppColors.accentPurple, width: 2),
                                          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                        ),
                                        child: Text(
                                          'Register',
                                          style: AppTextStyles.buttonText.copyWith(color: AppColors.accentPurple),
                                        ),
                                      ),
                                    ],
                                  ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}