import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';
import 'charity_details_page.dart';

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

class CharityPage extends StatefulWidget {
  const CharityPage({super.key});

  @override
  State<CharityPage> createState() => _CharityPageState();
}

class _CharityPageState extends State<CharityPage> {
  List<dynamic> charities = [];
  bool loading = true;
  String? errorMessage;

  final String _baseUrl = 'http://127.0.0.1:8000/api';

  @override
  void initState() {
    super.initState();
    fetchCharities();
  }

  Future<void> fetchCharities() async {
    try {
      const double lat = 19.0760;
      const double lon = 72.8777;

      final url = Uri.parse("$_baseUrl/nearby-charities/?lat=$lat&lon=$lon");
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        setState(() {
          charities = data["charities"] ?? [];
          loading = false;
        });
      } else {
        setState(() {
          loading = false;
          errorMessage = "Failed to load charities: ${response.statusCode}";
        });
      }
    } catch (e) {
      setState(() {
        loading = false;
        errorMessage = "An error occurred: $e";
      });
    }
  }

  Future<void> _retry() async {
    setState(() {
      loading = true;
      errorMessage = null;
    });
    fetchCharities();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: Text(
          "Nearby Health Charities",
          style: AppTextStyles.headline1.copyWith(color: AppColors.primaryTeal, fontSize: 18),
        ),
        centerTitle: true,
        backgroundColor: AppColors.darkCard,
        elevation: 4,
        iconTheme: const IconThemeData(color: AppColors.darkText),
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: AppColors.primaryTeal))
          : errorMessage != null
              ? _buildErrorView()
              : charities.isEmpty
                  ? _buildEmptyView()
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: charities.length,
                      itemBuilder: (context, index) {
                        final charity = charities[index];
                        return _buildCharityCard(charity);
                      },
                    ),
    );
  }

  Widget _buildCharityCard(dynamic charity) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 4,
      color: AppColors.darkCard,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        title: Text(
          charity["name"] ?? "Unknown",
          style: AppTextStyles.cardTitle.copyWith(color: AppColors.darkText),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (charity["address"] != null)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text(
                  "📍 ${charity["address"]}",
                  style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Text(
                "⭐ ${charity["rating"] ?? 'N/A'}",
                style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios, color: AppColors.accentPurple),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => CharityDetailsPage(
                placeId: charity["place_id"],
                charityName: charity["name"],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error, size: 60, color: AppColors.secondaryPink),
          const SizedBox(height: 10),
          Text(errorMessage ?? "Something went wrong", style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText)),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryTeal),
            onPressed: _retry,
            icon: const Icon(Icons.refresh, color: AppColors.cardLight),
            label: Text("Retry", style: AppTextStyles.buttonText),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.volunteer_activism, size: 80, color: AppColors.darkHintText),
          const SizedBox(height: 10),
          Text(
            "No charities found nearby.",
            style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}