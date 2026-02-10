import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:just_audio/just_audio.dart';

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
  color: Colors.black54,
 );
}
// --- End Color Palette and Theme

// ==================== SOUND PLAYER ====================
// This class manages sound effects for the game.
class SoundPlayer {
 static final AudioPlayer _player = AudioPlayer();

 static Future<void> init() async {
  // No pre-loading of assets is necessary, as they are set on demand.
 }

 static void playCorrect() async {
  try {
   await _player.stop();
   await _player.setAsset('assets/correct.mp3');
   await _player.seek(Duration.zero);
   await _player.play();
  } catch (e) {
   debugPrint('Error playing correct audio: $e');
  }
 }

 static void playIncorrect() async {
  try {
   await _player.stop();
   await _player.setAsset('assets/incorrect.mp3');
   await _player.seek(Duration.zero);
   await _player.play();
  } catch (e) {
   debugPrint('Error playing incorrect audio: $e');
  }
 }

 static void playComplete() async {
  try {
   await _player.stop();
   await _player.setAsset('assets/complete.mp3');
   await _player.seek(Duration.zero);
   await _player.play();
  } catch (e) {
   debugPrint('Error playing complete audio: $e');
  }
 }
}

// ==================== SCORE STORAGE + POSTGRESQL SYNC ====================
// This class handles all API calls and local storage for the scoreboard.
class ScoreStorage {
 static const String apiUrl = 'http://localhost:8000/api';
 static const String storageKey = 'game_scores';
 static const String playerNameKey = 'player_name';

 static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();
 static String? _authToken;

 static Future<void> loadAuthToken() async {
  _authToken = await _secureStorage.read(key: 'auth_token');
 }

 static Future<void> setPlayerName(String name) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(playerNameKey, name);
 }

 static Future<String> getPlayerName() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString(playerNameKey) ?? '';
 }

  // 🐛 FIX: Removed the local SharedPreferences score storage logic.
  // The score is now sent directly to the backend.
 static Future<void> saveScore(String gameType, int xp) async {
  await syncToBackend(gameType, xp);
 }

 static Future<bool> syncToBackend(String gameType, int xp) async {
  await loadAuthToken();
  if (_authToken == null || _authToken!.isEmpty) {
   debugPrint('Auth token is not available. Cannot sync score.');
   return false;
  }

  try {
   final response = await http.post(
    Uri.parse('$apiUrl/scores/'),
    headers: {
     'Content-Type': 'application/json',
     'Authorization': 'Token $_authToken',
    },
    body: jsonEncode({
     'gameType': gameType,
     'xp': xp,
    }),
   );

   return response.statusCode == 201;
  } catch (e) {
   debugPrint('Backend sync failed: $e');
   return false;
  }
 }

 static Future<Map<String, int>> getBackendGameScores() async {
  await loadAuthToken();
  if (_authToken == null || _authToken!.isEmpty) {
   debugPrint('Auth token is not available. Cannot fetch leaderboard.');
   return {
    'Word Scramble': 0,
    'Easy Crossword': 0,
    'Medium Crossword': 0,
    'Hard Crossword': 0,
    'Total': 0,
   };
  }

  try {
   final response = await http.get(
    Uri.parse('$apiUrl/scores/get/'),
    headers: {
     'Authorization': 'Token $_authToken',
    },
   );

   if (response.statusCode == 200) {
    final Map<String, dynamic> data = jsonDecode(response.body);
    return data.cast<String, int>();
   }
   return {};
  } catch (e) {
   debugPrint('Error fetching backend leaderboard: $e');
   return {};
  }
 }

 static Future<List<Map<String, dynamic>>> getGlobalLeaderboard() async {
  await loadAuthToken();
  if (_authToken == null || _authToken!.isEmpty) {
   debugPrint('Auth token is not available. Cannot fetch global leaderboard.');
   return [];
  }

  try {
   final response = await http.get(
    Uri.parse('$apiUrl/global-leaderboard/'),
    headers: {
     'Authorization': 'Token $_authToken',
    },
   );

   if (response.statusCode == 200) {
    List<dynamic> data = jsonDecode(response.body);
    return data.cast<Map<String, dynamic>>();
   } else {
    debugPrint('Failed to fetch global leaderboard: ${response.statusCode}');
    return [];
   }
  } catch (e) {
   debugPrint('Error fetching global leaderboard: $e');
   return [];
  }
 }

 static Future<int> getTotalXp() async {
  final scores = await getBackendGameScores();
  return scores['Total'] ?? 0;
 }
}

// ==================== MAIN GAMES PAGE ====================
class GamesPage extends StatefulWidget {
 const GamesPage({Key? key}) : super(key: key);

 @override
 State<GamesPage> createState() => _GamesPageState();
}

class _GamesPageState extends State<GamesPage> with SingleTickerProviderStateMixin {
 late TabController _tabController;
 int totalXp = 0;
 int streak = 0;

 @override
 void initState() {
  super.initState();
  _tabController = TabController(length: 4, vsync: this);
  SoundPlayer.init();
  _loadTotalXp();
 }

 @override
 void dispose() {
  _tabController.dispose();
  super.dispose();
 }

 Future<void> _loadTotalXp() async {
  final xp = await ScoreStorage.getTotalXp();
  setState(() {
   totalXp = xp;
  });
 }

 String _getLevel(int xp) {
  if (xp >= 1000) return 'Expert';
  if (xp >= 500) return 'Advanced';
  if (xp >= 200) return 'Intermediate';
  if (xp >= 50) return 'Novice';
  return 'Beginner';
 }

 Future<void> addXp(String gameType, int points) async {
  await ScoreStorage.saveScore(gameType, points);
  await _loadTotalXp();
 }

 void updateStreak(bool correct) {
  setState(() {
   streak = correct ? streak + 1 : 0;
  });
 }

 @override
 Widget build(BuildContext context) {
  final currentLevel = _getLevel(totalXp);

  return Scaffold(
   backgroundColor: AppColors.darkBackground,
   appBar: AppBar(
    title: Text(
     "Health Games",
     style: GoogleFonts.pressStart2p(
      color: AppColors.primaryTeal,
      fontWeight: FontWeight.bold,
      fontSize: 24,
     ),
    ),
    centerTitle: true,
    backgroundColor: AppColors.darkCard,
    elevation: 4,
    actions: [
     Padding(
      padding: const EdgeInsets.only(right: 16.0),
      child: Row(
       children: [
        Column(
         mainAxisAlignment: MainAxisAlignment.center,
         crossAxisAlignment: CrossAxisAlignment.end,
         children: [
          Text(
           currentLevel,
           style: GoogleFonts.inter(
            color: Colors.white70,
            fontWeight: FontWeight.bold,
            fontSize: 12,
           ),
          ),
          Row(
           children: [
            Icon(Icons.star, color: Colors.amber.shade700, size: 18),
            const SizedBox(width: 4),
            Text(
             '$totalXp',
             style: GoogleFonts.inter(
              fontWeight: FontWeight.bold,
              color: AppColors.darkText,
              fontSize: 16,
             ),
            ),
           ],
          ),
         ],
        ),
        const SizedBox(width: 16),
        Icon(Icons.local_fire_department, color: Colors.red.shade300, size: 24),
        const SizedBox(width: 4),
        Text(
         '$streak',
         style: GoogleFonts.inter(
          fontWeight: FontWeight.bold,
          color: AppColors.darkText,
          fontSize: 16,
         ),
        ),
       ],
      ),
     ),
    ],
    bottom: TabBar(
     controller: _tabController,
     labelColor: AppColors.primaryTeal,
     unselectedLabelColor: Colors.grey.shade600,
     indicatorColor: AppColors.primaryTeal,
     isScrollable: true,
     labelStyle: GoogleFonts.inter(fontWeight: FontWeight.bold),
     unselectedLabelStyle: GoogleFonts.inter(fontWeight: FontWeight.normal),
     tabs: const [
      Tab(icon: Icon(Icons.shuffle), text: "Word Scramble"),
      Tab(icon: Icon(Icons.grid_4x4), text: "Crossword"),
      Tab(icon: Icon(Icons.quiz), text: "Quiz"),
      Tab(icon: Icon(Icons.leaderboard), text: "Scoreboard"),
     ],
    ),
   ),
   body: TabBarView(
    controller: _tabController,
    children: [
     WordScrambleGame(onXpEarned: addXp, onStreakUpdate: updateStreak),
     CrosswordGame(onXpEarned: addXp, onStreakUpdate: updateStreak),
     QuizGame(onXpEarned: addXp, onStreakUpdate: updateStreak),
     const ScoreboardTab(),
    ],
   ),
  );
 }
}

// ==================== SCOREBOARD TAB ====================
// This widget displays the user's personal scores and the global leaderboard.
class ScoreboardTab extends StatefulWidget {
 const ScoreboardTab({Key? key}) : super(key: key);

 @override
 State<ScoreboardTab> createState() => _ScoreboardTabState();
}

class _ScoreboardTabState extends State<ScoreboardTab> with SingleTickerProviderStateMixin {
 Map<String, int> gameScores = {};
 List<Map<String, dynamic>> websiteLeaderboard = [];
 bool isLoading = true;
 bool hasError = false; // State variable for error handling
 late TabController _tabController;
 String playerName = '';
 final TextEditingController _nameController = TextEditingController();

 @override
 void initState() {
  super.initState();
  _tabController = TabController(length: 2, vsync: this);
  _loadData();
 }

 @override
 void dispose() {
  _tabController.dispose();
  _nameController.dispose();
  super.dispose();
 }

 // Fetches all data: personal scores, leaderboard, and player name.
 Future<void> _loadData() async {
  setState(() {
   isLoading = true;
   hasError = false; // Reset error state on new load attempt
  });

  try {
   // Load the auth token from secure storage before making any API calls
   await ScoreStorage.loadAuthToken();

   // Attempt to load all data from the backend.
   final scores = await ScoreStorage.getBackendGameScores();
   final leaderboard = await ScoreStorage.getGlobalLeaderboard();
   final name = await ScoreStorage.getPlayerName();

   // Update the state with the fetched data.
   setState(() {
    gameScores = scores;
    websiteLeaderboard = leaderboard;
    playerName = name;
   });
  } catch (e) {
   debugPrint('Error in _loadData: $e');
   setState(() {
    hasError = true;
   });
  } finally {
   setState(() {
    isLoading = false;
   });
  }
 }

 // This widget handles the error state, showing a message and a retry button.
 Widget _buildErrorWidget() {
  return Center(
   child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
     Icon(Icons.error_outline, size: 64, color: AppColors.secondaryPink),
     const SizedBox(height: 16),
     Text(
      'Failed to load scores. Please check your internet connection and try again.',
      textAlign: TextAlign.center,
      style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
     ),
     const SizedBox(height: 16),
     ElevatedButton(
      onPressed: _loadData,
      style: ElevatedButton.styleFrom(
       backgroundColor: AppColors.primaryTeal,
       foregroundColor: AppColors.cardLight,
      ),
      child: const Text('Retry'),
     ),
    ],
   ),
  );
 }

 // The main build method for the widget.
 @override
 Widget build(BuildContext context) {
  return Column(
   children: [
    Container(
     padding: const EdgeInsets.all(16),
     color: AppColors.darkCard,
     child: Row(
      children: [
       Icon(Icons.person, color: AppColors.primaryTeal),
       const SizedBox(width: 8),
       Text(
        playerName.isEmpty ? 'No name set' : 'Player: $playerName',
        style: GoogleFonts.inter(
         fontWeight: FontWeight.bold,
         color: AppColors.darkText,
        ),
       ),
       const Spacer(),
       ElevatedButton.icon(
        onPressed: () async {
         await _showPlayerNameDialog();
         _loadData();
        },
        icon: const Icon(Icons.edit, size: 16),
        label: const Text('Change Name'),
        style: ElevatedButton.styleFrom(
         backgroundColor: AppColors.accentPurple,
         foregroundColor: AppColors.cardLight,
         padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
       ),
      ],
     ),
    ),

    TabBar(
     controller: _tabController,
     labelColor: AppColors.primaryTeal,
     unselectedLabelColor: AppColors.darkHintText,
     indicatorColor: AppColors.primaryTeal,
     tabs: const [
      Tab(icon: Icon(Icons.person), text: "My Scores"),
      Tab(icon: Icon(Icons.leaderboard), text: "Global Leaderboard"),
     ],
    ),

    Expanded(
     child: isLoading
       ? Center(child: CircularProgressIndicator(color: AppColors.primaryTeal))
       : hasError
         ? _buildErrorWidget()
         : TabBarView(
           controller: _tabController,
           children: [
            _buildMyScoresTab(),
            _buildGlobalLeaderboardTab(),
           ],
          ),
    ),
   ],
  );
 }

 // Builds the tab for displaying the user's personal scores.
 Widget _buildMyScoresTab() {
  return Padding(
   padding: const EdgeInsets.all(16.0),
   child: Column(
    children: [
     Card(
      elevation: 8,
      color: AppColors.darkCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
       padding: const EdgeInsets.all(24.0),
       child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
         Icon(Icons.emoji_events, size: 48, color: Colors.amber.shade700),
         const SizedBox(width: 16),
         Column(
          children: [
           Text(
            'Total Score',
            style: AppTextStyles.cardTitle.copyWith(color: AppColors.primaryTeal),
           ),
           Text(
            '${gameScores['Total'] ?? 0} XP',
            style: GoogleFonts.pressStart2p(
             fontSize: 24,
             fontWeight: FontWeight.bold,
             color: AppColors.darkText,
            ),
           ),
          ],
         ),
        ],
       ),
      ),
     ),
     const SizedBox(height: 24),

     Text(
      'Game Scores',
      style: AppTextStyles.cardTitle.copyWith(color: AppColors.primaryTeal),
     ),
     const SizedBox(height: 16),

     Expanded(
      child: ListView(
       children: [
        _buildScoreCard('Word Scramble', gameScores['Word Scramble'] ?? 0, Icons.shuffle, AppColors.secondaryPink),
        _buildScoreCard('Easy Crossword', gameScores['Easy Crossword'] ?? 0, Icons.grid_4x4, AppColors.primaryTeal),
        _buildScoreCard('Medium Crossword', gameScores['Medium Crossword'] ?? 0, Icons.grid_4x4, AppColors.accentPurple),
        _buildScoreCard('Hard Crossword', gameScores['Hard Crossword'] ?? 0, Icons.grid_4x4, Colors.red.shade400),
       ],
      ),
     ),

     ElevatedButton.icon(
      onPressed: _loadData,
      icon: const Icon(Icons.refresh),
      label: const Text('Refresh Scores'),
      style: ElevatedButton.styleFrom(
       backgroundColor: AppColors.primaryTeal,
       foregroundColor: AppColors.cardLight,
       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
     ),
    ],
   ),
  );
 }

 // Builds the tab for displaying the global leaderboard.
 Widget _buildGlobalLeaderboardTab() {
  return RefreshIndicator(
   onRefresh: _loadData,
   color: AppColors.primaryTeal,
   backgroundColor: AppColors.darkBackground,
   child: websiteLeaderboard.isEmpty && !hasError
     ? Center(
       child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
         Icon(Icons.leaderboard, size: 64, color: AppColors.darkHintText),
         const SizedBox(height: 16),
         Text(
          'No leaderboard data',
          style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
         ),
         if (playerName.isEmpty)
          Padding(
           padding: const EdgeInsets.only(top: 8),
           child: Text(
            'Set your player name first!',
            style: AppTextStyles.bodyText1.copyWith(color: Colors.orange.shade400),
           ),
          ),
        ],
       ),
      )
     : ListView.builder(
       padding: const EdgeInsets.all(16),
       itemCount: websiteLeaderboard.length,
       itemBuilder: (context, index) {
        final entry = websiteLeaderboard[index];
        final isCurrentPlayer = entry['user'] == playerName;

        return Card(
         elevation: isCurrentPlayer ? 8 : 2,
         color: isCurrentPlayer ? AppColors.darkInputField : AppColors.darkCard,
         margin: const EdgeInsets.only(bottom: 8),
         child: ListTile(
          leading: CircleAvatar(
           backgroundColor: index < 3
             ? [Colors.amber.shade700, Colors.grey.shade400, Colors.brown.shade400][index]
             : isCurrentPlayer
               ? AppColors.primaryTeal
               : AppColors.accentPurple,
           child: Text(
            '${index + 1}',
            style: GoogleFonts.pressStart2p(
             color: AppColors.cardLight,
             fontWeight: FontWeight.bold,
             fontSize: 12,
            ),
           ),
          ),
          title: Row(
           children: [
            Expanded(
             child: Text(
              entry['user'] ?? 'Unknown',
              style: GoogleFonts.inter(
               fontWeight: isCurrentPlayer ? FontWeight.bold : FontWeight.normal,
               color: isCurrentPlayer ? AppColors.primaryTeal : AppColors.darkText,
              ),
             ),
            ),
            if (isCurrentPlayer)
             const Icon(Icons.person, color: AppColors.primaryTeal, size: 20),
           ],
          ),
          trailing: Text(
           '${entry['total_xp']} XP',
           style: GoogleFonts.pressStart2p(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryTeal,
           ),
          ),
         ),
        );
       },
      ),
  );
 }

 // Helper widget to build individual score cards.
 Widget _buildScoreCard(String gameName, int score, IconData icon, Color color) {
  return Card(
   elevation: 4,
   margin: const EdgeInsets.only(bottom: 12),
   color: AppColors.darkInputField,
   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
   child: ListTile(
    leading: CircleAvatar(
     backgroundColor: color.withOpacity(0.2),
     child: Icon(icon, color: color),
    ),
    title: Text(
     gameName,
     style: AppTextStyles.cardTitle.copyWith(color: AppColors.darkText),
    ),
    trailing: Text(
     '$score XP',
     style: AppTextStyles.subtitle1.copyWith(
      fontSize: 18,
      color: score >= 0 ? Colors.green.shade400 : Colors.red.shade400,
     ),
    ),
   ),
  );
 }

 // Shows a dialog for the user to change their player name.
 Future<void> _showPlayerNameDialog() async {
  String currentName = await ScoreStorage.getPlayerName();
  _nameController.text = currentName;

  return showDialog<void>(
   context: context,
   barrierDismissible: false,
   builder: (BuildContext context) {
    return AlertDialog(
     backgroundColor: AppColors.darkCard,
     title: Text('Player Name', style: AppTextStyles.cardTitle.copyWith(color: AppColors.primaryTeal)),
     content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
       Text('Enter your name for the leaderboard:', style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkText)),
       const SizedBox(height: 16),
       TextField(
        onChanged: (value) {}, // Value is handled by controller
        style: const TextStyle(color: AppColors.darkText),
        decoration: InputDecoration(
         hintText: 'Your name',
         hintStyle: const TextStyle(color: AppColors.darkHintText),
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
        controller: _nameController,
        autofocus: true,
       ),
      ],
     ),
     actions: [
      TextButton(
       onPressed: () async {
        if (_nameController.text.trim().isNotEmpty) {
         await ScoreStorage.setPlayerName(_nameController.text.trim());
         Navigator.of(context).pop();
        }
       },
       child: Text('Save', style: AppTextStyles.buttonText.copyWith(color: AppColors.accentPurple)),
      ),
     ],
    );
   },
  );
 }
}

// ==================== WORD SCRAMBLE GAME ====================
class WordScrambleGame extends StatefulWidget {
 final Function(String, int) onXpEarned;
 final Function(bool) onStreakUpdate;

 const WordScrambleGame({
  Key? key,
  required this.onXpEarned,
  required this.onStreakUpdate,
 }) : super(key: key);

 @override
 State<WordScrambleGame> createState() => _WordScrambleGameState();
}

class _WordScrambleGameState extends State<WordScrambleGame> {
 final List<Map<String, String>> healthWords = [
  {'word': 'VITAMIN', 'hint': 'Essential nutrients for health'},
  {'word': 'EXERCISE', 'hint': 'Physical activity for fitness'},
  {'word': 'NUTRITION', 'hint': 'Science of food and health'},
  {'word': 'WELLNESS', 'hint': 'State of being healthy'},
  {'word': 'IMMUNITY', 'hint': 'Body\'s defense system'},
  {'word': 'HYGIENE', 'hint': 'Cleanliness practices'},
  {'word': 'MEDICINE', 'hint': 'Treatment for illness'},
  {'word': 'THERAPY', 'hint': 'Treatment method'},
  {'word': 'HOSPITAL', 'hint': 'Medical care facility'},
  {'word': 'PHARMACY', 'hint': 'Medicine dispensary'},
  {'word': 'DIABETES', 'hint': 'Blood sugar disorder'},
  {'word': 'CHOLESTEROL', 'hint': 'Blood fat substance'},
  {'word': 'ANTIBIOTICS', 'hint': 'Infection fighting drugs'},
  {'word': 'VACCINATION', 'hint': 'Disease prevention shot'},
  {'word': 'METABOLISM', 'hint': 'Body\'s energy process'},
  {'word': 'CARDIOLOGY', 'hint': 'Heart medicine study'},
  {'word': 'NEUROLOGY', 'hint': 'Brain and nerve study'},
  {'word': 'ORTHOPEDIC', 'hint': 'Bone and joint medicine'},
  {'word': 'DERMATOLOGY', 'hint': 'Skin medicine study'},
  {'word': 'PSYCHIATRY', 'hint': 'Mental health medicine'},
 ];

 int currentIndex = 0;
 String scrambledWord = '';
 String feedback = '';
 final TextEditingController controller = TextEditingController();
 int solvedCount = 0;
 bool hasUsedHint = false;

 @override
 void initState() {
  super.initState();
  healthWords.shuffle();
  _scrambleCurrentWord();
 }

 void _scrambleCurrentWord() {
  if (currentIndex >= healthWords.length) return;
  final word = healthWords[currentIndex]['word']!;
  List<String> chars = word.split('');
  chars.shuffle();
  scrambledWord = chars.join();

  while (scrambledWord == word && word.length > 1) {
   chars.shuffle();
   scrambledWord = chars.join();
  }
  controller.clear();
  feedback = '';
  hasUsedHint = false;
  setState(() {});
 }

 void _checkAnswer() {
  if (currentIndex >= healthWords.length) return;

  final guess = controller.text.trim().toUpperCase();
  final correct = guess == healthWords[currentIndex]['word'];

  if (correct) {
   int points = 15;
   if (hasUsedHint) {
    points -= 5;
   }

   widget.onXpEarned('Word Scramble', points);
   widget.onStreakUpdate(true);

   setState(() {
    feedback = hasUsedHint
      ? '✅ Correct! +$points XP (Hint used: -5 XP)'
      : '✅ Correct! +$points XP';
    solvedCount++;
   });
   SoundPlayer.playCorrect();

   Future.delayed(const Duration(milliseconds: 1500), () {
    currentIndex++;
    _scrambleCurrentWord();
   });
  } else {
   widget.onStreakUpdate(false);
   SoundPlayer.playIncorrect();
   setState(() {
    feedback = '❌ Try again!';
   });
  }
 }

 void _showHint() {
  if (!hasUsedHint) {
   hasUsedHint = true;
   setState(() {
    feedback = '💡 Hint: ${healthWords[currentIndex]['hint']} (This will reduce XP by 5)';
   });
  }
 }

 @override
 Widget build(BuildContext context) {
  final isCompleted = currentIndex >= healthWords.length;

  return Padding(
   padding: const EdgeInsets.all(16.0),
   child: Center(
    child: Card(
     elevation: 8,
     color: AppColors.darkCard,
     shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
     child: Padding(
      padding: const EdgeInsets.all(24.0),
      child: ConstrainedBox(
       constraints: const BoxConstraints(maxWidth: 400),
       child: isCompleted ? _buildCompletionWidget() : _buildGameWidget(),
      ),
     ),
    ),
   ),
  );
 }

 Widget _buildCompletionWidget() {
  return Column(
   mainAxisSize: MainAxisSize.min,
   children: [
    Icon(Icons.celebration, size: 64, color: AppColors.secondaryPink),
    const SizedBox(height: 16),
    Text(
     'Congratulations!',
     style: AppTextStyles.headline1.copyWith(color: AppColors.primaryTeal),
     textAlign: TextAlign.center,
    ),
    const SizedBox(height: 8),
    Text(
     'You completed all $solvedCount words!',
     style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkText),
     textAlign: TextAlign.center,
    ),
    const SizedBox(height: 24),
    ElevatedButton(
     onPressed: () {
      setState(() {
       currentIndex = 0;
       solvedCount = 0;
       healthWords.shuffle();
       _scrambleCurrentWord();
      });
     },
     style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primaryTeal,
      foregroundColor: AppColors.cardLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
     ),
     child: Text('Play Again', style: AppTextStyles.buttonText),
    ),
   ],
  );
 }

 Widget _buildGameWidget() {
  return Column(
   mainAxisSize: MainAxisSize.min,
   children: [
    Text(
     'Word Scramble',
     style: AppTextStyles.headline1.copyWith(color: AppColors.primaryTeal),
     textAlign: TextAlign.center,
    ),
    const SizedBox(height: 8),
    Text(
     'Progress: ${currentIndex + 1}/${healthWords.length}',
     style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
    ),
    if (hasUsedHint)
     Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
       color: Colors.orange.shade800.withOpacity(0.2),
       borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
       'Hint Used (-5 XP)',
       style: GoogleFonts.inter(
        color: Colors.orange.shade400,
        fontSize: 12,
        fontWeight: FontWeight.bold,
       ),
      ),
     ),
    const SizedBox(height: 24),
    Container(
     padding: const EdgeInsets.all(20),
     decoration: BoxDecoration(
      color: AppColors.darkInputField,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.accentPurple),
     ),
     child: Text(
      scrambledWord,
      style: GoogleFonts.pressStart2p(
       fontSize: 32,
       fontWeight: FontWeight.bold,
       color: AppColors.secondaryPink,
       letterSpacing: 4,
      ),
     ),
    ),
    const SizedBox(height: 24),
    TextField(
     controller: controller,
     onSubmitted: (_) => _checkAnswer(),
     textAlign: TextAlign.center,
     style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.darkText),
     decoration: InputDecoration(
      hintText: 'Enter the unscrambled word',
      hintStyle: TextStyle(color: AppColors.darkHintText),
      fillColor: AppColors.darkInputField,
      filled: true,
      border: OutlineInputBorder(
       borderRadius: BorderRadius.circular(12),
       borderSide: BorderSide(color: AppColors.primaryTeal),
      ),
      focusedBorder: OutlineInputBorder(
       borderRadius: BorderRadius.circular(12),
       borderSide: BorderSide(color: AppColors.primaryTeal, width: 2),
      ),
     ),
     textCapitalization: TextCapitalization.characters,
    ),
    const SizedBox(height: 16),
    Row(
     mainAxisAlignment: MainAxisAlignment.center,
     children: [
      ElevatedButton.icon(
       onPressed: _checkAnswer,
       icon: const Icon(Icons.check),
       label: Text('Check', style: AppTextStyles.buttonText.copyWith(color: AppColors.darkText)),
       style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryTeal,
        foregroundColor: AppColors.cardLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
       ),
      ),
      const SizedBox(width: 12),
      OutlinedButton.icon(
       onPressed: hasUsedHint ? null : _showHint,
       icon: const Icon(Icons.lightbulb_outline),
       label: Text('Hint', style: AppTextStyles.buttonText.copyWith(color: AppColors.accentPurple)),
       style: OutlinedButton.styleFrom(
        foregroundColor: hasUsedHint ? AppColors.darkHintText : AppColors.accentPurple,
        side: BorderSide(color: hasUsedHint ? AppColors.darkHintText.withOpacity(0.5) : AppColors.accentPurple),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
       ),
      ),
     ],
    ),
    const SizedBox(height: 16),
    if (feedback.isNotEmpty)
     AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Container(
       key: ValueKey<String>(feedback),
       padding: const EdgeInsets.all(12),
       decoration: BoxDecoration(
        color: feedback.startsWith('✅')
          ? Colors.green.shade700.withOpacity(0.2)
          : feedback.startsWith('❌')
            ? Colors.red.shade700.withOpacity(0.2)
            : AppColors.darkInputField,
        borderRadius: BorderRadius.circular(8),
       ),
       child: Text(
        feedback,
        style: GoogleFonts.inter(
         fontWeight: FontWeight.w600,
         color: feedback.startsWith('✅')
           ? Colors.green.shade400
           : feedback.startsWith('❌')
             ? Colors.red.shade400
             : AppColors.secondaryPink,
        ),
        textAlign: TextAlign.center,
       ),
      ),
     ),
   ],
  );
 }
}

// ==================== CROSSWORD GAME ====================
class CrosswordGame extends StatefulWidget {
 final Function(String, int) onXpEarned;
 final Function(bool) onStreakUpdate;

 const CrosswordGame({
  Key? key,
  required this.onXpEarned,
  required this.onStreakUpdate,
 }) : super(key: key);

 @override
 State<CrosswordGame> createState() => _CrosswordGameState();
}

class _CrosswordGameState extends State<CrosswordGame> {
 String currentLevel = 'Easy';
 int currentPuzzleIndex = 0;

 final Map<String, List<CrosswordPuzzle>> puzzles = {
  'Easy': [
   CrosswordPuzzle(
    rows: 5, cols: 5,
    grid: [
     ['H', 'E', 'A', 'R', 'T'],
     [' ', 'Y', ' ', 'I', ' '],
     ['L', 'U', 'N', 'G', 'S'],
     [' ', 'N', ' ', 'S', ' '],
     ['B', 'O', 'N', 'E', 'S'],
    ],
    entries: [
     CrosswordEntry(1, 'Pumps blood', true, 0, 0, 5),
     CrosswordEntry(2, 'Breathing organs', true, 2, 0, 5),
     CrosswordEntry(3, 'Skeleton parts', true, 4, 0, 5),
     CrosswordEntry(4, 'Healthy lifestyle', false, 0, 1, 4),
     CrosswordEntry(5, 'Body parts at risk', false, 0, 3, 4),
    ],
   ),
   CrosswordPuzzle(
    rows: 5, cols: 5,
    grid: [
     ['B', 'R', 'A', 'I', 'N'],
     [' ', 'I', ' ', 'R', ' '],
     ['S', 'K', 'I', 'N', ' '],
     [' ', 'D', ' ', ' ', ' '],
     ['E', 'Y', 'E', 'S', ' '],
    ],
    entries: [
     CrosswordEntry(1, 'Controls thinking', true, 0, 0, 5),
     CrosswordEntry(2, 'Body covering', true, 2, 0, 4),
     CrosswordEntry(3, 'Organs for sight', true, 4, 0, 4),
     CrosswordEntry(4, 'Organ system', false, 0, 1, 4),
     CrosswordEntry(5, 'What we breathe', false, 0, 3, 3),
    ],
   ),
   CrosswordPuzzle(
    rows: 5, cols: 5,
    grid: [
     ['F', 'O', 'O', 'D', ' '],
     [' ', 'R', ' ', 'I', ' '],
     ['M', 'I', 'L', 'K', ' '],
     [' ', 'C', ' ', ' ', ' '],
     ['E', 'A', 'T', ' ', ' '],
    ],
    entries: [
     CrosswordEntry(1, 'What we consume', true, 0, 0, 4),
     CrosswordEntry(2, 'Dairy drink', true, 2, 0, 4),
     CrosswordEntry(3, 'Consume food', true, 4, 0, 3),
     CrosswordEntry(4, 'Citrus fruit', false, 0, 1, 4),
     CrosswordEntry(5, 'Food plan', false, 0, 3, 4),
    ],
   ),
   CrosswordPuzzle(
    rows: 5, cols: 5,
    grid: [
     ['S', 'L', 'E', 'E', 'P'],
     [' ', 'E', ' ', 'A', ' '],
     ['R', 'S', 'T', ' ', ' '],
     [' ', 'T', ' ', ' ', ' '],
     ['W', 'A', 'L', 'K', ' '],
    ],
    entries: [
     CrosswordEntry(1, 'Night rest', true, 0, 0, 5),
     CrosswordEntry(2, 'Take a break', true, 2, 0, 3),
     CrosswordEntry(3, 'Move on foot', true, 4, 0, 4),
     CrosswordEntry(4, 'Not most', false, 0, 1, 4),
     CrosswordEntry(5, 'Consume food', false, 0, 3, 2),
    ],
   ),
   CrosswordPuzzle(
    rows: 5, cols: 5,
    grid: [
     ['D', 'R', 'U', 'G', 'S'],
     [' ', 'E', ' ', 'E', ' '],
     ['M', 'E', 'D', 'S', ' '],
     [' ', 'D', ' ', 'T', ' '],
     ['N', 'U', 'R', 'S', 'E'],
    ],
    entries: [
     CrosswordEntry(1, 'Medicine', true, 0, 0, 5),
     CrosswordEntry(2, 'Medicine short', true, 2, 0, 4),
     CrosswordEntry(3, 'Healthcare worker', true, 4, 0, 5),
     CrosswordEntry(4, 'Medicine', false, 0, 1, 4),
     CrosswordEntry(5, 'Medical test', false, 0, 3, 4),
    ],
   ),
  ],
  'Medium': [
   CrosswordPuzzle(
    rows: 7, cols: 7,
    grid: [
     ['V', 'I', 'T', 'A', 'M', 'I', 'N'],
     [' ', 'N', ' ', 'N', ' ', 'M', ' '],
     ['C', 'A', 'L', 'C', 'I', 'U', 'M'],
     [' ', 'L', ' ', 'I', ' ', 'N', ' '],
     ['P', 'R', 'O', 'T', 'E', 'I', 'N'],
     [' ', 'O', ' ', 'B', ' ', 'T', ' '],
     ['F', 'I', 'B', 'E', 'R', 'Y', ' '],
    ],
    entries: [
     CrosswordEntry(1, 'Essential nutrients', true, 0, 0, 7),
     CrosswordEntry(2, 'Bone mineral', true, 2, 0, 7),
     CrosswordEntry(3, 'Muscle builder', true, 4, 0, 7),
     CrosswordEntry(4, 'Digestive aid', true, 6, 0, 6),
     CrosswordEntry(5, 'Mineral', false, 0, 1, 7),
     CrosswordEntry(6, 'Immune system', false, 0, 5, 7),
    ],
   ),
   CrosswordPuzzle(
    rows: 7, cols: 7,
    grid: [
     ['H', 'E', 'A', 'L', 'T', 'H', 'Y'],
     [' ', 'X', ' ', 'I', ' ', 'E', ' '],
     ['D', 'E', 'R', 'C', 'I', 'S', 'E'],
     [' ', 'R', ' ', 'E', ' ', 'S', ' '],
     ['F', 'C', 'I', 'T', 'N', 'E', 'S'],
     [' ', 'I', ' ', ' ', ' ', 'S', ' '],
     ['W', 'S', 'E', 'L', 'L', 'N', 'S'],
    ],
    entries: [
     CrosswordEntry(1, 'Good condition', true, 0, 0, 7),
     CrosswordEntry(2, 'Physical activity', true, 2, 0, 7),
     CrosswordEntry(3, 'Body condition', true, 4, 0, 7),
     CrosswordEntry(4, 'Good health', true, 6, 0, 7),
     CrosswordEntry(5, 'Activity', false, 0, 1, 7),
     CrosswordEntry(6, 'Wellness', false, 0, 5, 7),
    ],
   ),
   CrosswordPuzzle(
    rows: 7, cols: 7,
    grid: [
     ['I', 'M', 'M', 'U', 'N', 'E', ' '],
     [' ', 'E', ' ', 'T', ' ', 'X', ' '],
     ['D', 'D', 'I', 'R', 'I', 'C', 'L'],
     [' ', 'I', ' ', 'I', ' ', 'I', ' '],
     ['T', 'C', 'I', 'N', 'E', 'S', 'E'],
     [' ', 'I', ' ', ' ', ' ', 'E', ' '],
     ['H', 'N', 'E', 'A', 'L', 'T', 'H'],
    ],
    entries: [
     CrosswordEntry(1, 'Body defense', true, 0, 0, 6),
     CrosswordEntry(2, 'Health care', true, 2, 0, 7),
     CrosswordEntry(3, 'Treatment', true, 4, 0, 7),
     CrosswordEntry(4, 'Well being', true, 6, 0, 7),
     CrosswordEntry(5, 'Treatment', false, 0, 1, 7),
     CrosswordEntry(6, 'Activity', false, 0, 5, 7),
    ],
   ),
   CrosswordPuzzle(
    rows: 7, cols: 7,
    grid: [
     ['T', 'H', 'E', 'R', 'A', 'P', 'Y'],
     [' ', 'O', ' ', 'E', ' ', 'H', ' '],
     ['C', 'S', 'P', 'I', 'T', 'A', 'L'],
     [' ', 'P', ' ', 'T', ' ', 'R', ' '],
     ['N', 'I', 'T', 'A', 'L', 'M', 'A'],
     [' ', 'T', ' ', ' ', ' ', 'A', ' '],
     ['D', 'A', 'L', 'C', 'U', 'C', 'Y'],
    ],
    entries: [
     CrosswordEntry(1, 'Treatment method', true, 0, 0, 7),
     CrosswordEntry(2, 'Medical facility', true, 2, 0, 7),
     CrosswordEntry(3, 'Healthcare', true, 4, 0, 7),
     CrosswordEntry(4, 'Medicine place', true, 6, 0, 7),
     CrosswordEntry(5, 'Medical center', false, 0, 1, 7),
     CrosswordEntry(6, 'Drug store', false, 0, 5, 7),
    ],
   ),
   CrosswordPuzzle(
    rows: 7, cols: 7,
    grid: [
     ['W', 'E', 'L', 'L', 'N', 'E', 'S'],
     [' ', 'N', ' ', 'I', ' ', 'X', ' '],
     ['F', 'E', 'R', 'G', 'Y', 'E', 'R'],
     [' ', 'R', ' ', 'Y', ' ', 'R', ' '],
     ['S', 'G', 'Y', 'M', 'N', 'C', 'I'],
     [' ', 'Y', ' ', ' ', ' ', 'I', ' '],
     ['H', 'E', 'A', 'L', 'T', 'S', 'E'],
    ],
    entries: [
     CrosswordEntry(1, 'Good health', true, 0, 0, 7),
     CrosswordEntry(2, 'Body power', true, 2, 0, 7),
     CrosswordEntry(3, 'Exercise place', true, 4, 0, 7),
     CrosswordEntry(4, 'Wellness', true, 6, 0, 7),
     CrosswordEntry(5, 'Power', false, 0, 1, 7),
     CrosswordEntry(6, 'Activity', false, 0, 5, 7),
    ],
   ),
  ],
  'Hard': [
   CrosswordPuzzle(
    rows: 9, cols: 9,
    grid: [
     ['C', 'A', 'R', 'D', 'I', 'O', 'L', 'O', 'G'],
     [' ', 'N', ' ', 'I', ' ', 'N', ' ', 'G', ' '],
     ['P', 'A', 'T', 'H', 'O', 'L', 'O', 'G', 'Y'],
     [' ', 'T', ' ', 'A', ' ', 'O', ' ', 'Y', ' '],
     ['N', 'O', 'M', 'Y', ' ', 'G', ' ', ' ', ' '],
     [' ', 'M', ' ', ' ', ' ', 'Y', ' ', ' ', ' '],
     ['P', 'Y', 'S', 'I', 'O', 'L', 'O', 'G', 'Y'],
     [' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '],
     ['B', 'I', 'O', 'L', 'O', 'G', 'Y', ' ', ' '],
    ],
    entries: [
     CrosswordEntry(1, 'Heart medicine study', true, 0, 0, 9),
     CrosswordEntry(2, 'Disease study', true, 2, 0, 9),
     CrosswordEntry(3, 'Body function study', true, 6, 0, 9),
     CrosswordEntry(4, 'Life science', true, 8, 0, 7),
     CrosswordEntry(5, 'Body structure', false, 0, 1, 9),
     CrosswordEntry(6, 'Study suffix', false, 0, 8, 9),
    ],
   ),
   CrosswordPuzzle(
    rows: 9, cols: 9,
    grid: [
     ['N', 'E', 'U', 'R', 'O', 'L', 'O', 'G', 'Y'],
     [' ', 'N', ' ', 'E', ' ', 'U', ' ', 'E', ' '],
     ['P', 'D', 'O', 'F', 'L', 'N', 'G', 'N', 'S'],
     [' ', 'O', ' ', 'L', ' ', 'G', ' ', 'E', ' '],
     ['I', 'G', 'R', 'E', 'X', 'S', ' ', 'T', ' '],
     [' ', 'R', ' ', ' ', ' ', ' ', ' ', 'I', ' '],
     ['P', 'I', 'N', 'S', 'U', 'L', 'I', 'N', ' '],
     [' ', ' ', ' ', ' ', ' ', ' ', ' ', ' ', ' '],
     ['B', 'R', 'A', 'I', 'N', 'S', 'T', 'E', 'M'],
    ],
    entries: [
     CrosswordEntry(1, 'Brain science', true, 0, 0, 9),
     CrosswordEntry(2, 'Body systems', true, 2, 0, 9),
     CrosswordEntry(3, 'Reflex control', true, 4, 0, 6),
     CrosswordEntry(4, 'Blood sugar hormone', true, 6, 0, 7),
     CrosswordEntry(5, 'Control center', true, 8, 0, 9),
     CrosswordEntry(6, 'Medicine study', false, 0, 1, 9),
    ],
   ),
   CrosswordPuzzle(
    rows: 9, cols: 9,
    grid: [
     ['D', 'I', 'G', 'E', 'S', 'T', 'I', 'V', 'E'],
     [' ', 'N', ' ', 'N', ' ', 'O', ' ', 'I', ' '],
     ['G', 'T', 'E', 'S', 'T', 'I', 'N', 'E', 'S'],
     [' ', 'E', ' ', 'T', ' ', 'M', ' ', 'T', ' '],
     ['L', 'S', 'T', 'O', 'M', 'A', 'C', 'H', ' '],
     [' ', 'T', ' ', ' ', ' ', 'C', ' ', ' ', ' '],
     ['P', 'I', 'N', 'E', 'A', 'L', ' ', ' ', ' '],
     [' ', 'N', ' ', ' ', ' ', ' ', ' ', ' ', ' '],
     ['E', 'E', 'S', 'O', 'P', 'H', 'A', 'G', 'U'],
    ],
    entries: [
     CrosswordEntry(1, 'Food processing', true, 0, 0, 9),
     CrosswordEntry(2, 'Bowel system', true, 2, 0, 9),
     CrosswordEntry(3, 'Food organ', true, 4, 0, 7),
     CrosswordEntry(4, 'Body gland', true, 6, 0, 6),
     CrosswordEntry(5, 'Food tube', true, 8, 0, 9),
     CrosswordEntry(6, 'Internal organs', false, 0, 1, 9),
    ],
   ),
   CrosswordPuzzle(
    rows: 9, cols: 9,
    grid: [
     ['R', 'E', 'S', 'P', 'I', 'R', 'A', 'T', 'O'],
     [' ', 'N', ' ', 'U', ' ', 'E', ' ', 'R', ' '],
     ['B', 'D', 'O', 'L', 'M', 'S', 'P', 'A', 'C'],
     [' ', 'O', ' ', 'M', ' ', 'P', ' ', 'C', ' '],
     ['A', 'C', 'R', 'O', 'N', 'A', 'R', 'Y', ' '],
     [' ', 'R', ' ', 'N', ' ', 'I', ' ', ' ', ' '],
     ['C', 'I', 'R', 'A', 'R', 'Y', ' ', ' ', ' '],
     [' ', 'N', ' ', ' ', ' ', ' ', ' ', ' ', ' '],
     ['V', 'E', 'N', 'T', 'I', 'L', 'A', 'T', 'O'],
    ],
    entries: [
     CrosswordEntry(1, 'Breathing system', true, 0, 0, 9),
     CrosswordEntry(2, 'Lung system', true, 2, 0, 9),
     CrosswordEntry(3, 'Heart artery', true, 4, 0, 8),
     CrosswordEntry(4, 'Blood vessel', true, 6, 0, 7),
     CrosswordEntry(5, 'Air machine', true, 8, 0, 9),
     CrosswordEntry(6, 'Medical care', false, 0, 1, 9),
    ],
   ),
   CrosswordPuzzle(
    rows: 9, cols: 9,
    grid: [
     ['I', 'M', 'M', 'U', 'N', 'O', 'L', 'O', 'G'],
     [' ', 'E', ' ', 'N', ' ', 'N', ' ', 'G', ' '],
     ['A', 'D', 'I', 'T', 'I', 'C', 'O', 'L', 'Y'],
     [' ', 'I', ' ', 'I', ' ', 'O', ' ', 'O', ' '],
     ['V', 'C', 'A', 'B', 'O', 'D', 'Y', ' ', ' '],
     [' ', 'I', ' ', 'O', ' ', 'Y', ' ', ' ', ' '],
     ['I', 'N', 'F', 'D', 'Y', ' ', ' ', ' ', ' '],
     [' ', 'E', ' ', ' ', ' ', ' ', ' ', ' ', ' '],
     ['R', 'S', 'I', 'S', 'T', 'A', 'N', 'C', 'E'],
    ],
    entries: [
     CrosswordEntry(1, 'Immune study', true, 0, 0, 9),
     CrosswordEntry(2, 'Disease fighters', true, 2, 0, 9),
     CrosswordEntry(3, 'Defense system', true, 4, 0, 7),
     CrosswordEntry(4, 'Disease defense', true, 6, 0, 4),
     CrosswordEntry(5, 'Body defense', true, 8, 0, 9),
     CrosswordEntry(6, 'Medical science', false, 0, 1, 9),
    ],
   ),
  ],
 };

 @override
 Widget build(BuildContext context) {
  final currentPuzzles = puzzles[currentLevel]!;
  final puzzle = currentPuzzles[currentPuzzleIndex];

  return Padding(
   padding: const EdgeInsets.all(16.0),
   child: Column(
    children: [
     Card(
      color: AppColors.darkCard,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
       padding: const EdgeInsets.all(16),
       child: Row(
        children: [
         Text(
          'Level: ',
          style: AppTextStyles.bodyText1.copyWith(fontWeight: FontWeight.bold),
         ),
         ...['Easy', 'Medium', 'Hard'].map((level) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
           label: Text(level, style: GoogleFonts.inter(fontSize: 14)),
           selected: currentLevel == level,
           onSelected: (selected) {
            if (selected) {
             setState(() {
              currentLevel = level;
              currentPuzzleIndex = 0;
             });
            }
           },
           selectedColor: AppColors.primaryTeal.withOpacity(0.4),
           backgroundColor: AppColors.darkInputField,
           labelStyle: TextStyle(
            color: currentLevel == level
              ? AppColors.primaryTeal
              : AppColors.darkHintText,
            fontWeight: FontWeight.w600,
           ),
          ),
         )),
         const Spacer(),
         IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppColors.darkText),
          onPressed: currentPuzzleIndex > 0
            ? () => setState(() => currentPuzzleIndex--)
            : null,
         ),
         Text('${currentPuzzleIndex + 1}/${currentPuzzles.length}', style: AppTextStyles.bodyText1),
         IconButton(
          icon: const Icon(Icons.arrow_forward_ios, color: AppColors.darkText),
          onPressed: currentPuzzleIndex < currentPuzzles.length - 1
            ? () => setState(() => currentPuzzleIndex++)
            : null,
         ),
        ],
       ),
      ),
     ),
     const SizedBox(height: 16),
     Expanded(
      child: CrosswordBoard(
       puzzle: puzzle,
       level: currentLevel,
       onXpEarned: widget.onXpEarned,
       onStreakUpdate: widget.onStreakUpdate,
      ),
     ),
    ],
   ),
  );
 }
}

// ==================== CROSSWORD DATA MODELS ====================
class CrosswordPuzzle {
 final int rows;
 final int cols;
 final List<List<String>> grid;
 final List<CrosswordEntry> entries;

 CrosswordPuzzle({
  required this.rows,
  required this.cols,
  required this.grid,
  required this.entries,
 });
}

class CrosswordEntry {
 final int number;
 final String clue;
 final bool isAcross;
 final int row;
 final int col;
 final int length;

 CrosswordEntry(this.number, this.clue, this.isAcross, this.row, this.col, this.length);
}

// ==================== CROSSWORD BOARD ====================
class CrosswordBoard extends StatefulWidget {
 final CrosswordPuzzle puzzle;
 final String level;
 final Function(String, int) onXpEarned;
 final Function(bool) onStreakUpdate;

 const CrosswordBoard({
  Key? key,
  required this.puzzle,
  required this.level,
  required this.onXpEarned,
  required this.onStreakUpdate,
 }) : super(key: key);

 @override
 State<CrosswordBoard> createState() => _CrosswordBoardState();
}

class _CrosswordBoardState extends State<CrosswordBoard> {
 late List<List<String>> userGrid;
 int? selectedEntry;

 @override
 void initState() {
  super.initState();
  _initializeUserGrid();
 }

 @override
 void didUpdateWidget(CrosswordBoard oldWidget) {
  super.didUpdateWidget(oldWidget);
  if (oldWidget.puzzle != widget.puzzle) {
   _initializeUserGrid();
  }
 }

 void _initializeUserGrid() {
  userGrid = List.generate(
   widget.puzzle.rows,
   (i) => List.generate(widget.puzzle.cols, (j) => ''),
  );
  selectedEntry = null;
 }

 void _onCellTap(int row, int col) {
  for (int i = 0; i < widget.puzzle.entries.length; i++) {
   final entry = widget.puzzle.entries[i];
   if (_isInEntry(entry, row, col)) {
    setState(() {
     selectedEntry = i;
    });
    break;
   }
  }
 }

 bool _isInEntry(CrosswordEntry entry, int row, int col) {
  if (entry.isAcross) {
   return row == entry.row &&
     col >= entry.col &&
     col < entry.col + entry.length;
  } else {
   return col == entry.col &&
     row >= entry.row &&
     row < entry.row + entry.length;
  }
 }

 void _onLetterInput(String letter) {
  if (selectedEntry == null) return;

  final entry = widget.puzzle.entries[selectedEntry!];

  for (int i = 0; i < entry.length; i++) {
   final row = entry.isAcross ? entry.row : entry.row + i;
   final col = entry.isAcross ? entry.col + i : entry.col;

   if (userGrid[row][col].isEmpty) {
    setState(() {
     userGrid[row][col] = letter.toUpperCase();
    });
    break;
   }
  }
 }

 void _checkSelectedEntry() {
  if (selectedEntry == null) return;

  final entry = widget.puzzle.entries[selectedEntry!];
  bool isCorrect = true;

  for (int i = 0; i < entry.length; i++) {
   final row = entry.isAcross ? entry.row : entry.row + i;
   final col = entry.isAcross ? entry.col + i : entry.col;

   if (userGrid[row][col] != widget.puzzle.grid[row][col]) {
    isCorrect = false;
    break;
   }
  }

  if (isCorrect) {
   // NEW SCORING SYSTEM
   int points = 0;
   switch (widget.level) {
    case 'Easy':
     points = 20;
     break;
    case 'Medium':
     points = 25;
     break;
    case 'Hard':
     points = 30;
     break;
   }

   widget.onXpEarned('${widget.level} Crossword', points);
   widget.onStreakUpdate(true);
   ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
     content: Text('Correct! +$points XP'),
     backgroundColor: Colors.green.shade600,
     duration: const Duration(seconds: 2),
    ),
   );
  } else {
   widget.onStreakUpdate(false);
   ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
     content: Text('Not quite right. Keep trying!'),
     backgroundColor: Colors.orange,
     duration: Duration(seconds: 2),
    ),
   );
  }
 }

 void _revealSelectedEntry() {
  if (selectedEntry == null) return;

  final entry = widget.puzzle.entries[selectedEntry!];
  setState(() {
   for (int i = 0; i < entry.length; i++) {
    final row = entry.isAcross ? entry.row : entry.row + i;
    final col = entry.isAcross ? entry.col + i : entry.col;
    userGrid[row][col] = widget.puzzle.grid[row][col];
   }
  });

  // NEW SCORING SYSTEM FOR REVEAL
  int points = 0;
  switch (widget.level) {
   case 'Easy':
    points = -25;
    break;
   case 'Medium':
    points = -30;
    break;
   case 'Hard':
    points = -35;
    break;
  }

  widget.onXpEarned('${widget.level} Crossword', points);
  widget.onStreakUpdate(false);

  ScaffoldMessenger.of(context).showSnackBar(
   SnackBar(
    content: Text('Answer revealed! $points XP'),
    backgroundColor: Colors.blue.shade600,
    duration: const Duration(seconds: 2),
   ),
  );
 }

 void _clearSelectedEntry() {
  if (selectedEntry == null) return;

  final entry = widget.puzzle.entries[selectedEntry!];
  setState(() {
   for (int i = 0; i < entry.length; i++) {
    final row = entry.isAcross ? entry.row : entry.row + i;
    final col = entry.isAcross ? entry.col + i : entry.col;
    userGrid[row][col] = '';
   }
  });
 }

 @override
 Widget build(BuildContext context) {
  final screenWidth = MediaQuery.of(context).size.width;
  final maxGridWidth = math.min(screenWidth - 32, 350.0);
  final cellSize = maxGridWidth / widget.puzzle.cols;

  return SingleChildScrollView(
   child: Column(
    children: [
     Center(
      child: Container(
       decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade700, width: 2),
        borderRadius: BorderRadius.circular(8),
       ),
       child: Column(
        children: List.generate(widget.puzzle.rows, (row) {
         return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(widget.puzzle.cols, (col) {
           final isBlock = widget.puzzle.grid[row][col] == ' ';
           final isSelected = selectedEntry != null &&
             _isInEntry(widget.puzzle.entries[selectedEntry!], row, col);

           return GestureDetector(
            onTap: isBlock ? null : () => _onCellTap(row, col),
            child: Container(
             width: cellSize,
             height: cellSize,
             decoration: BoxDecoration(
              color: isBlock
                ? AppColors.darkBackground
                : isSelected
                  ? AppColors.primaryTeal.withOpacity(0.4)
                  : AppColors.darkCard,
              border: Border.all(color: Colors.grey.shade700),
             ),
             child: isBlock
               ? null
               : Center(
                 child: Text(
                  userGrid[row][col],
                  style: TextStyle(
                   fontSize: math.max(cellSize * 0.4, 14.0),
                   fontWeight: FontWeight.bold,
                   color: userGrid[row][col].isNotEmpty &&
                       userGrid[row][col] == widget.puzzle.grid[row][col]
                     ? Colors.green.shade400
                     : AppColors.darkText,
                  ),
                 ),
                ),
            ),
           );
          }),
         );
        }),
       ),
      ),
     ),

     const SizedBox(height: 16),

     Wrap(
      spacing: 4,
      runSpacing: 4,
      children: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('').map((letter) {
       return SizedBox(
        width: 36,
        height: 36,
        child: ElevatedButton(
         onPressed: () => _onLetterInput(letter),
         style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.darkInputField,
          foregroundColor: AppColors.darkText,
          padding: const EdgeInsets.all(2),
          minimumSize: const Size(36, 36),
         ),
         child: Text(
          letter,
          style: GoogleFonts.inter(
           fontWeight: FontWeight.bold,
           fontSize: 14,
          ),
         ),
        ),
       );
      }).toList(),
     ),

     const SizedBox(height: 16),

     Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
       SizedBox(
        height: 44,
        child: ElevatedButton(
         onPressed: _checkSelectedEntry,
         style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryTeal,
          foregroundColor: AppColors.cardLight,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
         ),
         child: Text('Check', style: AppTextStyles.buttonText),
        ),
       ),
       const SizedBox(width: 8),
       SizedBox(
        height: 44,
        child: ElevatedButton(
         onPressed: _revealSelectedEntry,
         style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accentPurple,
          foregroundColor: AppColors.cardLight,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
         ),
         child: Text('Reveal', style: AppTextStyles.buttonText),
        ),
       ),
       const SizedBox(width: 8),
       SizedBox(
        height: 44,
        child: OutlinedButton(
         onPressed: _clearSelectedEntry,
         style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.secondaryPink,
          side: BorderSide(color: AppColors.secondaryPink),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
         ),
         child: Text('Clear', style: AppTextStyles.buttonText.copyWith(color: AppColors.secondaryPink)),
        ),
       ),
      ],
     ),

     const SizedBox(height: 16),

     if (selectedEntry != null)
      Card(
       color: AppColors.darkInputField,
       elevation: 4,
       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
       child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
         '${widget.puzzle.entries[selectedEntry!].isAcross ? "Across" : "Down"} '
         '${widget.puzzle.entries[selectedEntry!].number}: '
         '${widget.puzzle.entries[selectedEntry!].clue}',
         style: AppTextStyles.bodyText1.copyWith(color: AppColors.secondaryPink),
         textAlign: TextAlign.center,
        ),
       ),
      ),
    ],
   ),
  );
 }
}
// ==================== QUIZ PLACEHOLDER ====================
// ==================== QUIZ MODELS ====================
class QuizQuestion {
 final String question;
 final List<String> options;
 final int correctAnswerIndex;
 final String explanation;

 QuizQuestion({
  required this.question,
  required this.options,
  required this.correctAnswerIndex,
  required this.explanation,
 });
}

// ==================== MAIN QUIZ GAME ====================
class QuizGame extends StatefulWidget {
 final Function(String, int) onXpEarned;
 final Function(bool) onStreakUpdate;

 const QuizGame({
  Key? key,
  required this.onXpEarned,
  required this.onStreakUpdate,
 }) : super(key: key);

 @override
 State<QuizGame> createState() => _QuizGameState();
}

class _QuizGameState extends State<QuizGame> with TickerProviderStateMixin {
 late AnimationController _timerController;
 late AnimationController _buttonController;

 int currentQuestionIndex = 0;
 int? selectedAnswerIndex;
 int correctAnswers = 0;
 int totalQuestions = 0;
 bool isAnswered = false;
 bool quizCompleted = false;
 List<bool> answerResults = [];
 String currentQuizSet = 'General Health';

 static const int timePerQuestion = 30; // seconds

 final Map<String, List<QuizQuestion>> quizSets = {
  'General Health': [
   QuizQuestion(
    question: "What is the recommended daily water intake for adults?",
    options: ["4-6 glasses", "8-10 glasses", "12-14 glasses", "2-3 glasses"],
    correctAnswerIndex: 1,
    explanation: "Adults should drink 8-10 glasses of water daily to maintain proper hydration.",
   ),
   QuizQuestion(
    question: "Which nutrient is responsible for building and repairing body tissues?",
    options: ["Carbohydrates", "Fats", "Proteins", "Vitamins"],
    correctAnswerIndex: 2,
    explanation: "Proteins are essential for building and repairing body tissues, muscles, and organs.",
   ),
   QuizQuestion(
    question: "What is the largest artery in the human body?",
    options: ["Pulmonary artery", "Carotid artery", "Aorta", "Femoral artery"],
    correctAnswerIndex: 2,
    explanation: "The aorta is the largest artery in the body, carrying blood from the heart to the rest of the body.",
   ),
   QuizQuestion(
    question: "How many times does the average human heart beat per minute?",
    options: ["50-60 times", "60-100 times", "100-120 times", "120-140 times"],
    correctAnswerIndex: 1,
    explanation: "A healthy adult's resting heart rate is typically between 60-100 beats per minute.",
   ),
   QuizQuestion(
    question: "Which vitamin is primarily produced by the skin when exposed to sunlight?",
    options: ["Vitamin A", "Vitamin B12", "Vitamin C", "Vitamin D"],
    correctAnswerIndex: 3,
    explanation: "Vitamin D is synthesized by the skin when exposed to UVB radiation from sunlight.",
   ),
  ],

  'Nutrition & Diet': [
   QuizQuestion(
    question: "Which macronutrient provides the most calories per gram?",
    options: ["Carbohydrates", "Proteins", "Fats", "Vitamins"],
    correctAnswerIndex: 2,
    explanation: "Fats provide 9 calories per gram, while carbohydrates and proteins provide 4 calories per gram.",
   ),
   QuizQuestion(
    question: "What is the recommended daily fiber intake for adults?",
    options: ["10-15 grams", "25-35 grams", "50-60 grams", "5-10 grams"],
    correctAnswerIndex: 1,
    explanation: "Adults should consume 25-35 grams of fiber daily for optimal digestive health.",
   ),
   QuizQuestion(
    question: "Which vitamin deficiency can cause scurvy?",
    options: ["Vitamin A", "Vitamin B12", "Vitamin C", "Vitamin D"],
    correctAnswerIndex: 2,
    explanation: "Scurvy is caused by severe Vitamin C deficiency, leading to weakness and bleeding gums.",
   ),
   QuizQuestion(
    question: "How many servings of fruits and vegetables are recommended daily?",
    options: ["2-3 servings", "3-4 servings", "5-9 servings", "10-12 servings"],
    correctAnswerIndex: 2,
    explanation: "Health guidelines recommend 5-9 servings of fruits and vegetables per day.",
   ),
   QuizQuestion(
    question: "Which mineral is essential for bone health?",
    options: ["Iron", "Calcium", "Potassium", "Zinc"],
    correctAnswerIndex: 1,
    explanation: "Calcium is crucial for building and maintaining strong bones and teeth.",
   ),
  ],

  'Exercise & Fitness': [
   QuizQuestion(
    question: "What is the recommended frequency for aerobic exercise?",
    options: ["Once a week", "Twice a week", "3-5 times a week", "Every day"],
    correctAnswerIndex: 2,
    explanation: "Health experts recommend 3-5 sessions of aerobic exercise per week for optimal health.",
   ),
   QuizQuestion(
    question: "How long should you hold a static stretch?",
    options: ["5-10 seconds", "15-30 seconds", "45-60 seconds", "2-3 minutes"],
    correctAnswerIndex: 1,
    explanation: "Static stretches should be held for 15-30 seconds to improve flexibility safely.",
   ),
   QuizQuestion(
    question: "What is the target heart rate zone for moderate exercise?",
    options: ["40-50% max HR", "50-70% max HR", "70-85% max HR", "85-95% max HR"],
    correctAnswerIndex: 1,
    explanation: "Moderate exercise should keep your heart rate at 50-70% of your maximum heart rate.",
   ),
   QuizQuestion(
    question: "Which type of exercise is best for building muscle mass?",
    options: ["Cardio", "Resistance training", "Flexibility", "Balance training"],
    correctAnswerIndex: 1,
    explanation: "Resistance training with weights or bodyweight exercises is most effective for building muscle mass.",
   ),
   QuizQuestion(
    question: "How many minutes of moderate exercise per week does WHO recommend?",
    options: ["75 minutes", "150 minutes", "300 minutes", "450 minutes"],
    correctAnswerIndex: 1,
    explanation: "WHO recommends at least 150 minutes of moderate-intensity exercise per week.",
   ),
  ],

  'Mental Health': [
   QuizQuestion(
    question: "How many hours of sleep do most adults need per night?",
    options: ["4-5 hours", "6-7 hours", "7-9 hours", "10-12 hours"],
    correctAnswerIndex: 2,
    explanation: "Most adults need 7-9 hours of quality sleep per night for optimal health.",
   ),
   QuizQuestion(
    question: "Which activity is proven to reduce stress and anxiety?",
    options: ["Watching TV", "Meditation", "Social media", "Energy drinks"],
    correctAnswerIndex: 1,
    explanation: "Meditation and mindfulness practices are scientifically proven to reduce stress and anxiety.",
   ),
   QuizQuestion(
    question: "What is a common symptom of depression?",
    options: ["Increased energy", "Loss of interest in activities", "Improved concentration", "Increased appetite"],
    correctAnswerIndex: 1,
    explanation: "Loss of interest in previously enjoyed activities is a key symptom of depression.",
   ),
   QuizQuestion(
    question: "Which hormone is often called the 'stress hormone'?",
    options: ["Insulin", "Cortisol", "Adrenaline", "Serotonin"],
    correctAnswerIndex: 1,
    explanation: "Cortisol is known as the stress hormone and is released during stressful situations.",
   ),
   QuizQuestion(
    question: "What percentage of people experience mental health issues in their lifetime?",
    options: ["10%", "25%", "50%", "75%"],
    correctAnswerIndex: 1,
    explanation: "Approximately 1 in 4 people will experience mental health issues at some point in their lives.",
   ),
  ],
 };

 @override
 void initState() {
  super.initState();
  _shuffleCurrentQuizSet();

  _timerController = AnimationController(
   duration: const Duration(seconds: timePerQuestion),
   vsync: this,
  );

  _buttonController = AnimationController(
   duration: const Duration(milliseconds: 200),
   vsync: this,
  );

  _startTimer();
 }

 void _shuffleCurrentQuizSet() {
  quizSets[currentQuizSet]!.shuffle();
  totalQuestions = quizSets[currentQuizSet]!.length;
 }

 @override
 void dispose() {
  _timerController.dispose();
  _buttonController.dispose();
  super.dispose();
 }

 void _startTimer() {
  _timerController.reset();
  _timerController.forward().then((_) {
   if (!isAnswered && mounted) {
    _timeUp();
   }
  });
 }

 void _timeUp() {
  setState(() {
   isAnswered = true;
   selectedAnswerIndex = -1; // No answer selected
   answerResults.add(false);
  });
  widget.onStreakUpdate(false);
  _showNextQuestionAfterDelay();
 }

 void _selectAnswer(int index) {
  if (isAnswered) return;

  setState(() {
   selectedAnswerIndex = index;
   isAnswered = true;
   _timerController.stop();
  });

  _buttonController.forward();

  final isCorrect = index == quizSets[currentQuizSet]![currentQuestionIndex].correctAnswerIndex;
  answerResults.add(isCorrect);

  if (isCorrect) {
   correctAnswers++;
   widget.onXpEarned('Quiz', 20); // 20 XP per correct answer
   widget.onStreakUpdate(true);
   SoundPlayer.playCorrect();
  } else {
   widget.onStreakUpdate(false);
   SoundPlayer.playIncorrect();
  }

  _showNextQuestionAfterDelay();
 }

 void _showNextQuestionAfterDelay() {
  Future.delayed(const Duration(seconds: 1), () { // ⚡ Reduced delay from 2s to 1s
   if (currentQuestionIndex < quizSets[currentQuizSet]!.length - 1) {
    _nextQuestion();
   } else {
    _completeQuiz();
   }
  });
 }

 void _nextQuestion() {
  setState(() {
   currentQuestionIndex++;
   selectedAnswerIndex = null;
   isAnswered = false;
  });
  _buttonController.reset();
  _startTimer();
 }

 void _completeQuiz() {
  setState(() {
   quizCompleted = true;
  });
  SoundPlayer.playComplete();
 }

 void _changeQuizSet(String newSet) {
  setState(() {
   currentQuizSet = newSet;
   currentQuestionIndex = 0;
   selectedAnswerIndex = null;
   correctAnswers = 0;
   isAnswered = false;
   quizCompleted = false;
   answerResults.clear();
   _shuffleCurrentQuizSet();
  });
  _buttonController.reset();
  _startTimer();
 }

 void _restartQuiz() {
  setState(() {
   currentQuestionIndex = 0;
   selectedAnswerIndex = null;
   correctAnswers = 0;
   isAnswered = false;
   quizCompleted = false;
   answerResults.clear();
   _shuffleCurrentQuizSet();
  });
  _buttonController.reset();
  _startTimer();
 }

 @override
 Widget build(BuildContext context) {
  if (quizCompleted) {
   return _buildResultsScreen();
  }

  final question = quizSets[currentQuizSet]![currentQuestionIndex];
  final progress = (currentQuestionIndex + 1) / totalQuestions;

  return Padding(
   padding: const EdgeInsets.all(16.0),
   child: Column(
    children: [
     // Header with quiz set selector
     Card(
      color: AppColors.darkCard,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
       padding: const EdgeInsets.all(16),
       child: Column(
        children: [
         // Quiz set selector
         Row(
          children: [
           Icon(Icons.quiz, color: AppColors.primaryTeal, size: 24),
           const SizedBox(width: 8),
           Expanded(
            child: DropdownButton<String>(
             value: currentQuizSet,
             isExpanded: true,
             underline: Container(),
             style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.bold,
             ),
             dropdownColor: AppColors.darkCard,
             iconEnabledColor: AppColors.primaryTeal,
             items: quizSets.keys.map((String setName) {
              return DropdownMenuItem<String>(
               value: setName,
               child: Text(
                setName,
                style: GoogleFonts.inter(color: AppColors.darkText),
               ),
              );
             }).toList(),
             onChanged: (String? newSet) {
              if (newSet != null) {
               _changeQuizSet(newSet);
              }
             },
            ),
           ),
           Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
             color: AppColors.accentPurple.withOpacity(0.2),
             borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
             '${currentQuestionIndex + 1}/$totalQuestions',
             style: GoogleFonts.inter(
              fontWeight: FontWeight.bold,
              color: AppColors.accentPurple,
             ),
            ),
           ),
          ],
         ),
         const SizedBox(height: 16),
         // Progress bar
         LinearProgressIndicator(
          value: progress,
          backgroundColor: AppColors.darkInputField,
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryTeal),
          minHeight: 8,
         ),
         const SizedBox(height: 16),
         // Timer
         AnimatedBuilder(
          animation: _timerController,
          builder: (context, child) {
           final timeLeft = timePerQuestion - (_timerController.value * timePerQuestion).round();
           return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
             AnimatedBuilder(
              animation: _timerController,
              builder: (context, child) {
               return Transform.scale(
                scale: 1.0 + (_timerController.value * 0.2),
                child: Icon(
                 Icons.timer,
                 color: timeLeft <= 10 ? Colors.red.shade400 : AppColors.secondaryPink,
                 size: 24,
                ),
               );
              },
             ),
             const SizedBox(width: 8),
             Text(
              '${timeLeft}s',
              style: GoogleFonts.pressStart2p(
               fontSize: 16,
               fontWeight: FontWeight.bold,
               color: timeLeft <= 10 ? Colors.red.shade400 : AppColors.secondaryPink,
              ),
             ),
            ],
           );
          },
         ),
        ],
       ),
      ),
     ),

     const SizedBox(height: 24),

     // Question card
     Expanded(
      child: Card(
       color: AppColors.darkCard,
       elevation: 4,
       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
       child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
         children: [
          Text(
           question.question,
           style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: AppColors.darkText,
            height: 1.4,
           ),
           textAlign: TextAlign.center,
          ),

          const SizedBox(height: 32),

          // Answer options
          Expanded(
           child: ListView.builder(
            itemCount: question.options.length,
            itemBuilder: (context, index) {
  final isSelected = selectedAnswerIndex == index;
  final isCorrect = index == question.correctAnswerIndex;
  final isWrong = isAnswered && isSelected && !isCorrect;
  final shouldHighlight = isAnswered && isCorrect;

  Color buttonColor = AppColors.darkInputField;
  Color borderColor = AppColors.darkHintText;
  Color textColor = AppColors.darkText;
  Color iconColor = AppColors.darkHintText;

  if (shouldHighlight) {
    buttonColor = Colors.green.shade700.withOpacity(0.2);
    borderColor = Colors.green.shade400;
    textColor = Colors.green.shade400;
    iconColor = Colors.green.shade400;
  } else if (isWrong) {
    buttonColor = Colors.red.shade700.withOpacity(0.2);
    borderColor = Colors.red.shade400;
    textColor = Colors.red.shade400;
    iconColor = Colors.red.shade400;
  } else if (isSelected) {
    buttonColor = AppColors.primaryTeal.withOpacity(0.2);
    borderColor = AppColors.primaryTeal;
    textColor = AppColors.primaryTeal;
    iconColor = AppColors.primaryTeal;
  }

  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: buttonColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _selectAnswer(index),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: borderColor, width: 2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    String.fromCharCode(65 + index), // A, B, C, D
                    style: GoogleFonts.pressStart2p(
                      fontWeight: FontWeight.bold,
                      color: iconColor,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  question.options[index],
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ),
              if (shouldHighlight)
                Icon(Icons.check_circle, color: Colors.green.shade400, size: 24),
              if (isWrong)
                Icon(Icons.cancel, color: Colors.red.shade400, size: 24),
            ],
          ),
        ),
      ),
    ),
  );
},

           ),
          ),

          // Explanation container
          if (isAnswered)
           Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(top: 24),
            decoration: BoxDecoration(
             color: AppColors.darkInputField,
             borderRadius: BorderRadius.circular(12),
             border: Border.all(color: AppColors.primaryTeal),
            ),
            child: Column(
             crossAxisAlignment: CrossAxisAlignment.start,
             children: [
              Text(
               isAnswered && selectedAnswerIndex == question.correctAnswerIndex
                 ? '🎉 You got it right!'
                 : 'Oops! The correct answer was:',
               style: AppTextStyles.cardTitle.copyWith(
                color: isAnswered && selectedAnswerIndex == question.correctAnswerIndex
                  ? Colors.green.shade400
                  : AppColors.secondaryPink,
               ),
              ),
              const SizedBox(height: 8),
              Text(
               question.explanation,
               style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
              ),
             ],
            ),
           ),
         ],
        ),
       ),
      ),
     ),
    ],
   ),
  );
 }

 Widget _buildResultsScreen() {
  final percentage = (correctAnswers / totalQuestions * 100).round();
  String resultMessage;
  Color resultColor;
  IconData resultIcon;

  if (percentage >= 80) {
   resultMessage = "Excellent! You're a health expert! 🏆";
   resultColor = Colors.green.shade400;
   resultIcon = Icons.emoji_events;
  } else if (percentage >= 60) {
   resultMessage = "Good job! Keep learning about health! 👍";
   resultColor = AppColors.primaryTeal;
   resultIcon = Icons.thumb_up;
  } else if (percentage >= 40) {
   resultMessage = "Not bad! There's room for improvement! 📚";
   resultColor = Colors.orange.shade400;
   resultIcon = Icons.school;
  } else {
   resultMessage = "Keep studying! Health knowledge is important! 💪";
   resultColor = AppColors.secondaryPink;
   resultIcon = Icons.fitness_center;
  }

  return Padding(
   padding: const EdgeInsets.all(16.0),
   child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
     Card(
      color: AppColors.darkCard,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
       padding: const EdgeInsets.all(32),
       child: Column(
        children: [
         Icon(resultIcon, size: 80, color: resultColor),
         const SizedBox(height: 24),

         Text(
          'Quiz Complete!',
          style: AppTextStyles.headline1.copyWith(color: AppColors.primaryTeal),
          textAlign: TextAlign.center,
         ),

         const SizedBox(height: 8),

         Text(
          '$currentQuizSet',
          style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
         ),

         const SizedBox(height: 16),

         Text(
          resultMessage,
          style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkText),
          textAlign: TextAlign.center,
         ),

         const SizedBox(height: 32),

         // Score display
         Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
           color: resultColor.withOpacity(0.1),
           borderRadius: BorderRadius.circular(16),
           border: Border.all(color: resultColor),
          ),
          child: Column(
           children: [
            Text(
             'Your Score',
             style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
            ),
            const SizedBox(height: 8),
            Text(
             '$correctAnswers/$totalQuestions',
             style: GoogleFonts.pressStart2p(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: resultColor,
             ),
            ),
            Text(
             '$percentage%',
             style: AppTextStyles.subtitle1.copyWith(
              color: resultColor,
              fontWeight: FontWeight.w600,
             ),
            ),
           ],
          ),
         ),

         const SizedBox(height: 32),

         // Action buttons
         Row(
          children: [
           Expanded(
            child: ElevatedButton.icon(
             onPressed: _restartQuiz,
             icon: const Icon(Icons.refresh),
             label: Text('Try Again', style: AppTextStyles.buttonText),
             style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryTeal,
              foregroundColor: AppColors.cardLight,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
               borderRadius: BorderRadius.circular(12),
              ),
             ),
            ),
           ),
          ],
         ),
        ],
       ),
      ),
     ),
    ],
   ),
  );
 }
}