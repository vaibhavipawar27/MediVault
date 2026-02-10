import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class ChatbotPage extends StatefulWidget {
  const ChatbotPage({super.key});

  @override
  State<ChatbotPage> createState() => _ChatbotPageState();
}

class _ChatbotPageState extends State<ChatbotPage> with SingleTickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;

  final String _backendChatbotUrl = "http://127.0.0.1:8000/api/chat_with_gemini/";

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
    _messageController.dispose();
    super.dispose();
  }

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();
    setState(() {
      _messages.add(ChatMessage(text: text, isUser: true));
      _isTyping = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        setState(() {
          _messages.add(ChatMessage(text: "Authentication token not found. Please log in again.", isUser: false));
          _isTyping = false;
        });
        return;
      }

      List<Map<String, dynamic>> chatHistory = [];
      const int historyLimit = 5;
      for (int i = (_messages.length - historyLimit).clamp(0, _messages.length); i < _messages.length; i++) {
        chatHistory.add({
          "role": _messages[i].isUser ? "user" : "model",
          "parts": [{"text": _messages[i].text}]
        });
      }

      final payload = {
        "contents": chatHistory,
      };

      final response = await http.post(
        Uri.parse(_backendChatbotUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode(payload),
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['candidates'] != null &&
            result['candidates'].isNotEmpty &&
            result['candidates'][0]['content'] != null &&
            result['candidates'][0]['content']['parts'] != null &&
            result['candidates'][0]['content']['parts'].isNotEmpty) {
          final aiText = result['candidates'][0]['content']['parts'][0]['text'];
          setState(() {
            _messages.add(ChatMessage(text: aiText, isUser: false));
          });
        } else {
          setState(() {
            _messages.add(ChatMessage(text: "AI could not generate a response.", isUser: false));
          });
        }
      } else {
        setState(() {
          _messages.add(ChatMessage(text: "Error: ${response.statusCode} - ${response.reasonPhrase}", isUser: false));
        });
      }
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(text: "Network error: $e", isUser: false));
      });
    } finally {
      setState(() {
        _isTyping = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: Text(
          'AI Chatbot',
          style: AppTextStyles.headline1.copyWith(color: AppColors.primaryTeal),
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
            child: Column(
              children: <Widget>[
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12.0),
                    reverse: false,
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      return _messages[index];
                    },
                  ),
                ),
                if (_isTyping)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'AI is typing...',
                        style: AppTextStyles.bodyText1.copyWith(fontStyle: FontStyle.italic, color: AppColors.darkHintText),
                      ),
                    ),
                  ),
                const Divider(height: 1.0, color: AppColors.darkInputField),
                Container(
                  color: AppColors.darkCard,
                  child: _buildTextComposer(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTextComposer() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
      child: Row(
        children: <Widget>[
          Flexible(
            child: TextField(
              controller: _messageController,
              onSubmitted: (_) => _sendMessage(),
              style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkText),
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.darkInputField,
                hintText: 'Send a message...',
                hintStyle: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: const BoxDecoration(
              color: AppColors.primaryTeal,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.send, color: AppColors.cardLight),
              onPressed: _sendMessage,
            ),
          ),
        ],
      ),
    );
  }
}

class ChatMessage extends StatelessWidget {
  const ChatMessage({
    required this.text,
    required this.isUser,
    super.key,
  });

  final String text;
  final bool isUser;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (!isUser)
            CircleAvatar(
              backgroundColor: AppColors.primaryTeal,
              child: const Icon(Icons.psychology_alt, color: AppColors.cardLight),
            ),
          const SizedBox(width: 8.0),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: isUser ? AppColors.darkInputField : AppColors.darkCard,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(15.0),
                  topRight: const Radius.circular(15.0),
                  bottomLeft: isUser ? const Radius.circular(15.0) : const Radius.circular(0.0),
                  bottomRight: isUser ? const Radius.circular(0.0) : const Radius.circular(15.0),
                ),
                border: Border.all(
                  color: isUser ? AppColors.secondaryPink : AppColors.primaryTeal,
                  width: 1.0,
                ),
              ),
              child: Text(
                text,
                style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkText),
              ),
            ),
          ),
          const SizedBox(width: 8.0),
          if (isUser)
            CircleAvatar(
              backgroundColor: AppColors.secondaryPink,
              child: const Icon(Icons.person, color: AppColors.cardLight),
            ),
        ],
      ),
    );
  }
}