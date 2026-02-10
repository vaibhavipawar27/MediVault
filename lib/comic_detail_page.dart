import 'package:flutter/material.dart';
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

class ComicDetailPage extends StatefulWidget {
  final Map<String, String> comicData;

  const ComicDetailPage({super.key, required this.comicData});

  @override
  State<ComicDetailPage> createState() => _ComicDetailPageState();
}

class _ComicDetailPageState extends State<ComicDetailPage> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Alignment> _animation;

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: Text(
          widget.comicData['title'] ?? 'Comic Detail',
          style: GoogleFonts.pressStart2p(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.secondaryPink,
          ),
          textAlign: TextAlign.center,
        ),
        centerTitle: true,
        backgroundColor: AppColors.darkCard,
        elevation: 4,
        iconTheme: const IconThemeData(color: AppColors.darkText),
      ),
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
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildImageCard(),
                    const SizedBox(height: 24),
                    _buildDescriptionCard(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildImageCard() {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      color: AppColors.darkCard,
      child: Image.asset(
        widget.comicData['imagePath']!,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.broken_image, size: 200, color: Colors.grey),
      ),
    );
  }

  Widget _buildDescriptionCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      color: AppColors.darkCard,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Description',
              style: AppTextStyles.cardTitle.copyWith(color: AppColors.primaryTeal),
            ),
            const SizedBox(height: 8),
            Text(
              widget.comicData['description']!,
              style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkText),
            ),
          ],
        ),
      ),
    );
  }
}