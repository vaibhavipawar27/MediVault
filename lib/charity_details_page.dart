import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:google_fonts/google_fonts.dart';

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
  // Main app title font with a pixelated retro style
  static final TextStyle headline1 = GoogleFonts.pressStart2p(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: AppColors.darkText,
  );

  // General subtitle for sections
  static final TextStyle subtitle1 = GoogleFonts.inter(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.darkText,
  );

  // Standard body text
  static final TextStyle bodyText1 = GoogleFonts.inter(
    fontSize: 16,
    color: AppColors.darkText,
  );

  // Button text style
  static final TextStyle buttonText = GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.cardLight,
  );

  // Title for feature cards
  static final TextStyle cardTitle = GoogleFonts.inter(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    color: AppColors.darkText,
  );

  // Description for feature cards
  static final TextStyle cardDescription = GoogleFonts.inter(
    fontSize: 12,
    color: AppColors.darkHintText,
  );
}
// --- End Color Palette and Theme

class CharityDetailsPage extends StatefulWidget {
  final String placeId;
  final String charityName;

  const CharityDetailsPage({
    super.key,
    required this.placeId,
    required this.charityName,
  });

  @override
  State<CharityDetailsPage> createState() => _CharityDetailsPageState();
}

class _CharityDetailsPageState extends State<CharityDetailsPage> {
  Map<String, dynamic>? details;
  bool loading = true;
  final String _baseUrl = 'http://127.0.0.1:8000/api';

  @override
  void initState() {
    super.initState();
    fetchDetails();
  }

  Future<void> fetchDetails() async {
    final url = Uri.parse("$_baseUrl/charity-details/${widget.placeId}/?name=${Uri.encodeComponent(widget.charityName)}");
    final response = await http.get(url);

    if (response.statusCode == 200) {
      setState(() {
        details = json.decode(response.body);
        loading = false;
      });
    } else {
      setState(() {
        loading = false;
      });
    }
  }

  Future<void> _launchWebsite(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: Text(
          details?["name"] ?? widget.charityName,
          style: AppTextStyles.subtitle1.copyWith(color: AppColors.primaryTeal),
        ),
        centerTitle: true,
        backgroundColor: AppColors.darkCard,
        elevation: 4,
        iconTheme: const IconThemeData(color: AppColors.darkText),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primaryTeal))
          : details == null
              ? Center(
                  child: Text(
                    "Details not available",
                    style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        details!["name"] ?? "Unknown",
                        style: AppTextStyles.headline1.copyWith(fontSize: 24, color: AppColors.primaryTeal),
                      ),
                      const SizedBox(height: 16),
                      if (details!["about"] != null)
                        Card(
                          color: AppColors.darkCard,
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              details!["about"],
                              style: AppTextStyles.bodyText1.copyWith(fontStyle: FontStyle.italic, color: AppColors.darkText),
                            ),
                          ),
                        ),
                      const SizedBox(height: 20),
                      Text(
  "📍 Address: ${details!["formatted_address"] ?? details!["address"] ?? "N/A"}",
  style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkText),
),
const SizedBox(height: 8),
Text(
  "📞 Phone: ${details!["formatted_phone_number"] ?? details!["phone"] ?? "N/A"}",
  style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkText),
),
                      const SizedBox(height: 8),
                      Text(
                        "⭐ Rating: ${details!["rating"] ?? "N/A"}",
                        style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkText),
                      ),
                      const SizedBox(height: 20),
                      if (details!["website"] != null)
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryTeal,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          ),
                          onPressed: () => _launchWebsite(details!["website"]),
                          icon: const Icon(Icons.public, color: AppColors.cardLight),
                          label: Text(
                            "Visit Website",
                            style: AppTextStyles.buttonText,
                          ),
                        ),
                      const SizedBox(height: 20),
                      if (details!["reviews"] != null &&
                          (details!["reviews"] as List).isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "User Reviews",
                              style: AppTextStyles.subtitle1.copyWith(color: AppColors.accentPurple),
                            ),
                            const SizedBox(height: 12),
                            ...List.generate(
                              (details!["reviews"] as List).length,
                              (index) {
                                final review = (details!["reviews"] as List)[index];
                                return Card(
                                  margin: const EdgeInsets.symmetric(vertical: 6),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  elevation: 2,
                                  color: AppColors.darkCard,
                                  child: ListTile(
                                    title: Text(
                                      review["author_name"] ?? "Anonymous",
                                      style: AppTextStyles.cardTitle.copyWith(color: AppColors.darkText),
                                    ),
                                    subtitle: Text(
                                      review["text"] ?? "No review text",
                                      style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
    );
  }
}