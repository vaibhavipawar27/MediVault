import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

// --- Centralized Color Palette and Theme
class AppColors {
  static const Color primaryTeal = Color(0xFF4DB6AC);
  static const Color secondaryPink = Color(0xFFF48FB1);
  static const Color accentPurple = Color(0xFFBA68C8);
  static const Color backgroundLight = Color(0xFFF8F9FA);
  static const Color textDark = Color(0xFF212529);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color cardShadow = Color(0x33000000);

  // Dark Theme Colors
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

// Main Widget
class PastReportsPage extends StatefulWidget {
  const PastReportsPage({super.key});

  @override
  State<PastReportsPage> createState() => _PastReportsPageState();
}

class _PastReportsPageState extends State<PastReportsPage> {
  Future<List<dynamic>>? _reportsFuture;
  final String _baseUrl = 'http://localhost:8000/api';

  @override
  void initState() {
    super.initState();
    _reportsFuture = _fetchPastReports();
  }

  Future<void> _refreshReports() async {
    setState(() {
      _reportsFuture = _fetchPastReports();
    });
  }

  Future<List<dynamic>> _fetchPastReports() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token == null) throw Exception('Authentication token not found.');

    final response = await http.get(
      Uri.parse('$_baseUrl/reports/'),
      headers: <String, String>{'Authorization': 'Token $token'},
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load reports: ${response.statusCode}');
    }
  }

  Future<void> _viewReport(String reportId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token == null) {
      _showSnack('Authentication token not found.');
      return;
    }

    final response = await http.post(
      Uri.parse('$_baseUrl/generate_download_token/'),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Token $token',
      },
      body: jsonEncode(<String, dynamic>{'report_id': reportId}),
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = jsonDecode(response.body);
      final String? downloadUrl = data['download_url'] as String?;
      if (downloadUrl != null) {
        if (!await launchUrl(Uri.parse(downloadUrl), mode: LaunchMode.externalApplication)) {
          _showSnack('Could not open file.');
        }
      } else {
        _showSnack('Download URL not found.');
      }
    } else {
      _showSnack('Failed to generate link: ${response.statusCode}');
    }
  }

  Future<void> _viewAnalysis(String reportId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token == null) {
      _showSnack('Authentication token not found.');
      return;
    }

    final response = await http.post(
      Uri.parse('$_baseUrl/get_analysis_by_id/'),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
        'Authorization': 'Token $token',
      },
      body: jsonEncode(<String, dynamic>{'report_id': reportId}),
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = jsonDecode(response.body);
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppColors.darkCard,
          title: Text('Analysis Result', style: AppTextStyles.subtitle1.copyWith(color: AppColors.primaryTeal)),
          content: SingleChildScrollView(
            child: Text(
              data['analysis_result'] ?? 'No analysis available.',
              style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkText),
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text('Close', style: AppTextStyles.buttonText.copyWith(color: AppColors.accentPurple)),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
          ],
        ),
      );
    } else {
      _showSnack('Failed to load analysis: ${response.statusCode}');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: Text(
          'Past Reports',
          style: AppTextStyles.headline1.copyWith(fontSize: 24, color: AppColors.darkText),
        ),
        centerTitle: true,
        backgroundColor: AppColors.darkCard,
        elevation: 4,
        iconTheme: const IconThemeData(color: AppColors.darkText),
        actions: [
          IconButton(
            onPressed: _refreshReports,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Reports',
          ),
        ],
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _reportsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: AppColors.primaryTeal));
          } else if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error, size: 60, color: AppColors.secondaryPink),
                    const SizedBox(height: 16),
                    Text(
                      'Error: ${snapshot.error}\nPlease login again.',
                      style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.history, size: 80, color: AppColors.darkHintText),
                  const SizedBox(height: 16),
                  Text(
                    'No past reports found.\nUpload one from the home page!',
                    style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          } else {
            return ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: snapshot.data!.length,
              itemBuilder: (context, index) {
                final report = snapshot.data![index];
                return Card(
                  elevation: 4,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  color: AppColors.darkCard,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report['filename'],
                          style: AppTextStyles.cardTitle.copyWith(color: AppColors.darkText),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Uploaded: ${report['uploaded_at']}',
                          style: AppTextStyles.cardDescription,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () => _viewReport(report['id'].toString()),
                              icon: const Icon(Icons.visibility, color: Colors.white),
                              label: const Text('View File'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.accentPurple,
                                foregroundColor: AppColors.cardLight,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            if (report['has_analysis'])
                              ElevatedButton.icon(
                                onPressed: () => _viewAnalysis(report['id'].toString()),
                                icon: const Icon(Icons.analytics, color: Colors.white),
                                label: const Text('View Analysis'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryTeal,
                                  foregroundColor: AppColors.cardLight,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          }
        },
      ),
    );
  }
}