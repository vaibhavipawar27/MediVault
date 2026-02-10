import 'dart:html' as html;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:http_parser/http_parser.dart';
import 'package:medivault/login_page.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:medivault/past_reports_page.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:medivault/comics_page.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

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


class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  bool _isProcessing = false;
  String? _processMessage;
  String? _analysisResult;
  String? _analysisId;
  List<String> _detectedTests = [];
  List<String> _selectedTests = [];

  final String _baseUrl = 'http://localhost:8000/api';

  late AnimationController _animationController;
  late Animation<Alignment> _animation;

  bool _showCelebrate = false;

  final Set<int> _pressedCards = <int>{};

  @override
  void initState() {
    super.initState();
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
    _animationController.dispose();
    super.dispose();
  }

  void _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => LoginPage(onLoginSuccess: (status) {})),
      (Route<dynamic> route) => false,
    );
  }

  Future<void> _pickAndProcessReport() async {
    setState(() {
      _isProcessing = true;
      _processMessage = null;
      _analysisResult = null;
      _analysisId = null;
      _detectedTests = [];
      _selectedTests = [];
    });

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        withData: true,
      );

      if (result != null && result.files.single.bytes != null) {
        PlatformFile file = result.files.single;
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('auth_token');
        if (token == null) {
          setState(() {
            _processMessage = 'Authentication token not found. Please log in again.';
            _isProcessing = false;
          });
          return;
        }

        final request = http.MultipartRequest(
          'POST',
          Uri.parse('$_baseUrl/analyze_report/'),
        );
        request.headers['Authorization'] = 'Token $token';
        request.files.add(http.MultipartFile.fromBytes(
          'report_file',
          file.bytes!,
          filename: file.name,
          contentType: MediaType('application', 'octet-stream'),
        ));

        final response = await request.send();
        final responseBody = await response.stream.bytesToString();

        if (response.statusCode == 200) {
          final Map data = jsonDecode(responseBody);
          setState(() {
            _processMessage = data['message'];
            _analysisId = data['analysis_id'];
            _detectedTests = List<String>.from(data['detected_tests'] ?? []);
            _analysisResult = null;
          });

          if (_detectedTests.isEmpty) {
            _showNoTestsDialog();
          } else {
            _showTestSelectionDialog(_analysisId!, _detectedTests);
          }
        } else {
          setState(() {
            _processMessage =
                'Failed to process report: ${response.statusCode} - ${response.reasonPhrase}\nDetails: $responseBody';
          });
        }
      } else {
        setState(() {
          _processMessage = 'No file selected or file is empty.';
        });
      }
    } catch (e) {
      setState(() {
        _processMessage = 'Error picking or processing file: $e';
      });
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  void _showNoTestsDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppColors.darkCard,
          title: Text('No Tests Detected', style: AppTextStyles.subtitle1.copyWith(color: AppColors.darkText)),
          content: Text('No specific tests were detected in the report. Please try uploading a clearer PDF or image.',
              style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkText)),
          actions: [
            TextButton(
              child: Text('OK', style: AppTextStyles.buttonText.copyWith(color: AppColors.primaryTeal)),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  void _showTestSelectionDialog(String analysisId, List<String> detectedTests) {
    List<String> tempSelectedTests = [];

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setStateInDialog) {
            return AlertDialog(
              backgroundColor: AppColors.darkCard,
              title: Text(
                'Select Tests to Analyze',
                style: AppTextStyles.subtitle1.copyWith(color: AppColors.darkText),
              ),
              content: detectedTests.isNotEmpty
                  ? SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: detectedTests.map((testName) {
                          return CheckboxListTile(
                            title: Text(testName, style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkText)),
                            value: tempSelectedTests.contains(testName),
                            onChanged: (bool? value) {
                              setStateInDialog(() {
                                if (value == true) {
                                  tempSelectedTests.add(testName);
                                } else {
                                  tempSelectedTests.remove(testName);
                                }
                              });
                            },
                            checkColor: AppColors.darkText,
                            activeColor: AppColors.primaryTeal,
                          );
                        }).toList(),
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text('No tests detected. Please try a clearer scan.',
                          style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkText)),
                    ),
              actions: [
                TextButton(
                  child: Text('Cancel', style: AppTextStyles.buttonText.copyWith(color: AppColors.accentPurple)),
                  onPressed: () {
                    Navigator.of(context).pop();
                    setState(() {
                      _analysisResult = null;
                      _processMessage = 'Report processed, but no tests selected.';
                    });
                  },
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryTeal),
                  child: Text('Analyze Selected', style: AppTextStyles.buttonText.copyWith(color: AppColors.darkText)),
                  onPressed: () {
                    Navigator.of(context).pop();
                    _getAnalysisForSelectedTests(analysisId, tempSelectedTests);
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _getAnalysisForSelectedTests(String analysisId, List<String> selectedTests) async {
    if (selectedTests.isEmpty) {
      setState(() {
        _processMessage = 'No tests selected for analysis.';
      });
      return;
    }

    setState(() {
      _isProcessing = true;
      _analysisResult = null;
      _processMessage = 'Getting analysis for selected tests...';
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) {
        setState(() {
          _processMessage = 'Authentication token not found. Please log in again.';
          _isProcessing = false;
        });
        return;
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/analyze_report/get_analysis_by_id/'),
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          'Authorization': 'Token $token',
        },
        body: jsonEncode({
          'report_id': analysisId,
          'selected_tests': selectedTests,
        }),
      );

      if (response.statusCode == 200) {
        final Map data = jsonDecode(response.body);
        setState(() {
          _analysisResult = data['analysis_result'];
          _processMessage = 'Analysis complete!';
          _triggerCelebrate();
        });
      } else {
        setState(() {
          _processMessage =
              'Failed to get analysis: ${response.statusCode} - ${response.reasonPhrase}\nDetails: ${response.body}';
        });
      }
    } catch (e) {
      setState(() {
        _processMessage = 'Error getting analysis: $e';
      });
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  void _triggerCelebrate() {
    _showCelebrate = true;
    setState(() {});
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() {
          _showCelebrate = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final body = AnimatedBuilder(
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
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(28.0),
                    margin: const EdgeInsets.only(bottom: 30),
                    decoration: BoxDecoration(
                      color: AppColors.darkCard,
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.cardShadow.withOpacity(0.5),
                          spreadRadius: 3,
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Your Personal Health Companion',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.pressStart2p(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryTeal,
                          ),
                        ),
                        const SizedBox(height: 25),
                        _buildScanReportCard().animate().fadeIn(duration: 400.ms).slideY(begin: 0.08, end: 0),
                      ],
                    ),
                  ),
                  Text(
                    'Explore More Health Features!',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.pressStart2p(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.accentPurple,
                    ),
                  ).animate().fadeIn(duration: 500.ms).slide(begin: const Offset(0, 0.5)),
                  const SizedBox(height: 25),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: MasonryGridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 25,
                      mainAxisSpacing: 25,
                      itemCount: 7,
                      itemBuilder: (context, index) {
                        switch (index) {
                          case 0:
                            return _buildFeatureCard(
                              context,
                              title: 'Health Games',
                              description: 'Engage your mind with fun and challenging health-themed games.',
                              icon: Icons.gamepad,
                              iconColor: AppColors.secondaryPink,
                              onTap: () {
                                Navigator.pushNamed(context, '/games');
                              },
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(30),
                                bottomRight: Radius.circular(30),
                              ),
                              cardIndex: 0,
                            );
                          case 1:
                            return _buildFeatureCard(
                              context,
                              title: 'Charity Drop',
                              description: 'Find and support health-related charities in your area.',
                              icon: Icons.volunteer_activism,
                              iconColor: AppColors.primaryTeal,
                              onTap: () {
                                Navigator.pushNamed(context, '/charity');
                              },
                              borderRadius: const BorderRadius.only(
                                topRight: Radius.circular(30),
                                bottomLeft: Radius.circular(30),
                              ),
                              cardIndex: 1,
                            );
                          case 2:
                            return _buildFeatureCard(
                              context,
                              title: 'Doctors Nearby',
                              description: 'Locate and get information about doctors and clinics near you.',
                              icon: Icons.local_hospital,
                              iconColor: AppColors.accentPurple,
                              onTap: () {
                                Navigator.pushNamed(context, '/doctors');
                              },
                              borderRadius: const BorderRadius.only(
                                bottomLeft: Radius.circular(30),
                                topRight: Radius.circular(30),
                              ),
                              cardIndex: 2,
                            );
                          case 3:
                            return _buildFeatureCard(
                              context,
                              title: 'Daily Health Tips',
                              description: 'Get personalized daily health advice to stay healthy.',
                              icon: Icons.lightbulb,
                              iconColor: Colors.amber.shade700,
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Daily Health Tips coming soon!')),
                                );
                              },
                              borderRadius: const BorderRadius.only(
                                bottomRight: Radius.circular(30),
                                topLeft: Radius.circular(30),
                              ),
                              cardIndex: 3,
                            );
                          case 4:
                            return _buildFeatureCard(
                              context,
                              title: 'Past Reports',
                              description: 'View your previously scanned blood reports and analyses.',
                              icon: Icons.history,
                              iconColor: Colors.blueGrey.shade400,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const PastReportsPage()),
                                );
                              },
                              borderRadius: const BorderRadius.all(Radius.circular(20)),
                              cardIndex: 4,
                            );
                          case 5:
                            return _buildFeatureCard(
                              context,
                              title: 'AI Chatbot',
                              description: 'Ask health-related questions to an AI assistant.',
                              icon: Icons.chat,
                              iconColor: AppColors.primaryTeal,
                              onTap: () {
                                Navigator.pushNamed(context, '/chatbot');
                              },
                              borderRadius: const BorderRadius.all(Radius.circular(20)),
                              cardIndex: 5,
                            );
                          case 6:
                            return _buildFeatureCard(
                              context,
                              title: 'Weekly Comics',
                              description: 'Enjoy beautiful and educational health comics every week.',
                              icon: Icons.auto_stories,
                              iconColor: AppColors.secondaryPink,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const ComicPage()),
                                );
                              },
                              borderRadius: const BorderRadius.all(Radius.circular(20)),
                              cardIndex: 6,
                            );
                          default:
                            return const SizedBox.shrink();
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 30),
                  // New About Us section
                  Text(
                    'About MediVault',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.pressStart2p(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryTeal,
                    ),
                  ).animate().fadeIn(duration: 500.ms).slide(begin: const Offset(0, 0.5)),
                  const SizedBox(height: 25),
                  _buildAboutSection(),
                ],
              ),
            ),
          ),
        );
      },
    );
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: Text(
          'MediVault',
          style: GoogleFonts.pressStart2p(
            fontWeight: FontWeight.bold,
            color: AppColors.darkText,
            fontSize: 28,
          ),
        ),
        centerTitle: true,
        backgroundColor: AppColors.darkCard,
        elevation: 4,
        iconTheme: IconThemeData(color: AppColors.darkText),
        actions: [
          IconButton(
            icon: Icon(Icons.logout, color: AppColors.darkText),
            onPressed: () => _logout(context),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Stack(
        children: [
          body,
          if (_showCelebrate) _buildCelebrateOverlay(),
        ],
      ),
    );
  }

  Widget _buildScanReportCard() {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      color: AppColors.darkCard,
      child: InkWell(
        onTap: _pickAndProcessReport,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30.0, vertical: 25.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                Icons.document_scanner,
                size: 70,
                color: AppColors.primaryTeal,
              ).animate().fadeIn(duration: 300.ms).scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1)),
              const SizedBox(height: 15),
              Text(
                'Scan Blood Report',
                style: GoogleFonts.pressStart2p(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.darkText,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Upload your blood reports (Image or PDF) for AI-powered analysis and insights.',
                textAlign: TextAlign.center,
                style: AppTextStyles.cardDescription,
              ),
              if (_isProcessing) ...[
                const SizedBox(height: 15),
                CircularProgressIndicator(
                  color: AppColors.primaryTeal,
                ).animate().fadeIn(duration: 300.ms),
                const SizedBox(height: 8),
                Text(
                  _processMessage ?? 'Processing...',
                  style: AppTextStyles.bodyText1,
                  textAlign: TextAlign.center,
                ).animate().fadeIn(duration: 300.ms),
              ],
              if (!_isProcessing && _processMessage != null) ...[
                const SizedBox(height: 15),
                Text(
                  _processMessage!,
                  style: AppTextStyles.bodyText1.copyWith(
                    color: _processMessage!.contains('Error')
                        ? Colors.red.shade400
                        : (_processMessage!.toLowerCase().contains('complete')
                            ? Colors.green.shade400
                            : AppColors.darkText),
                  ),
                  textAlign: TextAlign.center,
                ).animate().fadeIn(duration: 250.ms),
              ],
              if (_analysisResult != null) ...[
                const SizedBox(height: 15),
                Card(
                  color: AppColors.darkInputField,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(15.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Analysis Result:',
                          style: AppTextStyles.cardTitle.copyWith(color: AppColors.primaryTeal),
                        ),
                        const SizedBox(height: 8),
                        MarkdownBody(
                          data: _analysisResult!,
                          styleSheet: MarkdownStyleSheet(
                            p: TextStyle(
                              color: AppColors.darkText,
                              fontSize: 16,
                            ),
                            h1: TextStyle(color: AppColors.primaryTeal, fontWeight: FontWeight.bold, fontSize: 24),
                            h2: TextStyle(color: AppColors.darkText, fontWeight: FontWeight.bold, fontSize: 20),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _analysisResult = null;
                                _processMessage = null;
                              });
                            },
                            icon: Icon(Icons.clear, color: AppColors.darkText),
                            label: Text('Clear', style: TextStyle(color: AppColors.darkText)),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.darkText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureCard(
      BuildContext context, {
        required String title,
        required String description,
        required IconData icon,
        required Color iconColor,
        required VoidCallback onTap,
        required BorderRadius borderRadius,
        required int cardIndex,
      }) {
    final bool isPressed = _pressedCards.contains(cardIndex);

    return GestureDetector(
      onTapDown: (_) {
        setState(() => _pressedCards.add(cardIndex));
      },
      onTapCancel: () {
        setState(() => _pressedCards.remove(cardIndex));
      },
      onTapUp: (_) {
        setState(() => _pressedCards.remove(cardIndex));
        onTap();
      },
      child: AnimatedScale(
        scale: isPressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Card(
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius,
          ),
          color: AppColors.darkCard,
          child: Padding(
            padding: const EdgeInsets.all(15.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 50, color: iconColor).animate().fadeIn(duration: 300.ms),
                const SizedBox(height: 10),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.cardTitle.copyWith(color: AppColors.darkText),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.cardDescription,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAboutSection() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Card(
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            color: AppColors.darkCard,
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'About MediVault',
                    style: AppTextStyles.subtitle1.copyWith(color: AppColors.primaryTeal),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'MediVault is your all-in-one health companion, powered by AI to provide you with personalized insights and tools. From analyzing your blood reports to connecting with nearby doctors and engaging in health-themed games, we are here to empower your health journey.',
                    style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Contact Us',
                    style: AppTextStyles.subtitle1.copyWith(color: AppColors.accentPurple),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
  leading: const Icon(Icons.email, color: AppColors.secondaryPink),
  title: Text(
    'support_medivault@gmail.com',
    style: AppTextStyles.bodyText1.copyWith(
      color: AppColors.darkText,
    ),
  ),
),


                  ListTile(
                    leading: const Icon(Icons.info, color: AppColors.primaryTeal),
                    title: Text(
                      '',
                      style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkText),
                    ),
                    onTap: () {
                      // Handle navigation to an "About Us" page or show a dialog
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCelebrateOverlay() {
  return IgnorePointer(
    ignoring: true,
    child: AnimatedOpacity(
      opacity: _showCelebrate ? 1 : 0,
      duration: const Duration(milliseconds: 200),
      child: const SizedBox.expand(),
    ),
  );
}
}