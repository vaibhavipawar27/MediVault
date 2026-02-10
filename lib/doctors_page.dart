import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';

// --- Centralized Color Palette and Theme ---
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
    color: AppColors.textDark,
  );

  static final TextStyle subtitle1 = GoogleFonts.inter(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: AppColors.textDark,
  );

  static final TextStyle bodyText1 = GoogleFonts.inter(
    fontSize: 16,
    color: AppColors.textDark,
  );

  static final TextStyle buttonText = GoogleFonts.inter(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.cardLight,
  );

  static final TextStyle cardTitle = GoogleFonts.inter(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    color: AppColors.textDark,
  );

  static final TextStyle cardDescription = GoogleFonts.inter(
    fontSize: 12,
    color: Colors.black54,
  );
}
// --- End Centralized Theme ---

class DoctorsPage extends StatefulWidget {
  const DoctorsPage({super.key});

  @override
  State<DoctorsPage> createState() => _DoctorsPageState();
}

class _DoctorsPageState extends State<DoctorsPage> with SingleTickerProviderStateMixin {
  GoogleMapController? mapController;
  Position? currentLocation;
  List<Map<String, dynamic>> nearbyDoctors = [];
  Set<Marker> markers = {};
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = false;
  double _mapHeight = 250;
  String? _selectedDoctorId;
  String? _showPhoneNumberId;
  final String _backendUrl = "http://localhost:8000/api/nearby-places/";

  // Animation for background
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

    _getLocationAndLoadDoctors();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // Get user's location and fetch nearby doctors
  Future<void> _getLocationAndLoadDoctors() async {
    setState(() => _isLoading = true);

    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showSnack("Location services are disabled.");
      setState(() => _isLoading = false);
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showSnack("Location permissions are denied.");
        setState(() => _isLoading = false);
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _showSnack("Location permissions are permanently denied.");
      setState(() => _isLoading = false);
      return;
    }

    final position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
    setState(() => currentLocation = position);

    mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(position.latitude, position.longitude), 14.0),
    );

    _addMarker(
      'user_location',
      LatLng(position.latitude, position.longitude),
      'You Are Here',
      BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
    );

    _fetchNearbyDoctors("doctor");
  }

  // Fetch nearby doctors from API
  Future<void> _fetchNearbyDoctors(String query) async {
    if (currentLocation == null) {
      _showSnack("Cannot fetch doctors without location.");
      return;
    }

    setState(() => _isLoading = true);

    final url = Uri.parse(
      "$_backendUrl?lat=${currentLocation!.latitude}&lng=${currentLocation!.longitude}&radius=5000&keyword=$query&type=health",
    );

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final results = data['places'] ?? data['results'] ?? [];

        setState(() {
          nearbyDoctors.clear();
          markers.clear();

          _addMarker(
            'user_location',
            LatLng(currentLocation!.latitude, currentLocation!.longitude),
            'You Are Here',
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          );

          for (var result in results) {
            final doctor = {
              'id': result['place_id'] ?? result['name'],
              'name': result['name'] ?? 'Unknown Doctor',
              'specialty': result['types'] != null
                  ? (result['types'] as List).first.toString().replaceAll('_', ' ')
                  : '',
              'rating': result['rating'] ?? "N/A",
              'lat': result['location']?['lat'] ?? result['geometry']['location']['lat'],
              'lng': result['location']?['lng'] ?? result['geometry']['location']['lng'],
              'address': result['address'] ?? result['vicinity'] ?? 'Address not available',
              'phone': result['phone'] ?? "Not Available",
            };

            nearbyDoctors.add(doctor);

            markers.add(
              Marker(
                markerId: MarkerId(doctor['id']),
                position: LatLng(doctor['lat'], doctor['lng']),
                infoWindow: InfoWindow(
                  title: doctor['name'],
                  snippet: "${doctor['address']}\nPhone: ${doctor['phone']}",
                ),
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRose),
              ),
            );
          }
        });
      } else {
        _showSnack("Error fetching data: ${response.reasonPhrase}");
      }
    } catch (e) {
      _showSnack("An error occurred: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Add marker to the map
  void _addMarker(String id, LatLng position, String title, BitmapDescriptor icon) {
    markers.add(
      Marker(
        markerId: MarkerId(id),
        position: position,
        infoWindow: InfoWindow(title: title),
        icon: icon,
      ),
    );
  }

  // Show snack message
  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // Focus map and toggle phone number visibility
  void _focusOnDoctor(Map<String, dynamic> doctor) {
    final lat = doctor['lat'];
    final lng = doctor['lng'];
    final id = doctor['id'];

    setState(() {
      _selectedDoctorId = id;
      if (_showPhoneNumberId == id) {
        _showPhoneNumberId = null;
      } else {
        _showPhoneNumberId = id;
      }
    });

    mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(lat, lng), 16.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        title: Text('Doctors Nearby', style: AppTextStyles.headline1.copyWith(color: AppColors.primaryTeal)),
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
              children: [
                _buildSearchBar(),
                _buildMap(),
                _buildDoctorsList(),
              ],
            ),
          );
        },
      ),
    );
  }

  // Search Bar Widget
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: TextField(
        controller: _searchController,
        style: TextStyle(color: AppColors.darkText),
        decoration: InputDecoration(
          hintText: 'Search for specialty or name...',
          hintStyle: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
          prefixIcon: const Icon(Icons.search, color: AppColors.primaryTeal),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30.0),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: AppColors.darkCard,
          suffixIcon: IconButton(
            icon: const Icon(Icons.send, color: AppColors.secondaryPink),
            onPressed: () {
              _fetchNearbyDoctors(_searchController.text);
            },
          ),
        ),
        onSubmitted: (value) => _fetchNearbyDoctors(value),
      ),
    );
  }

  // Map Widget with drag handle
  Widget _buildMap() {
    return Stack(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: _mapHeight,
          child: currentLocation != null
              ? GoogleMap(
                  onMapCreated: (controller) => mapController = controller,
                  initialCameraPosition: CameraPosition(
                    target: LatLng(currentLocation!.latitude, currentLocation!.longitude),
                    zoom: 14.0,
                  ),
                  myLocationEnabled: true,
                  markers: markers,
                  style: MapStyle.dark, // Use a dark map style for consistency
                )
              : Center(child: CircularProgressIndicator(color: AppColors.primaryTeal)),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: GestureDetector(
            onVerticalDragUpdate: (details) {
              setState(() {
                _mapHeight = (_mapHeight - details.delta.dy).clamp(150, MediaQuery.of(context).size.height * 0.7);
              });
            },
            child: Container(
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.darkCard,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    spreadRadius: 1,
                    blurRadius: 4,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: const Icon(Icons.drag_handle, color: AppColors.darkHintText),
            ),
          ),
        ),
      ],
    );
  }

  // Doctors List Widget
  Widget _buildDoctorsList() {
    return Expanded(
      child: _isLoading && nearbyDoctors.isEmpty
          ? Center(child: CircularProgressIndicator(color: AppColors.primaryTeal))
          : nearbyDoctors.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off, size: 60, color: AppColors.darkHintText),
                      const SizedBox(height: 16),
                      Text(
                        'No doctors found. Try a different search.',
                        style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  itemCount: nearbyDoctors.length,
                  itemBuilder: (context, index) {
                    final doctor = nearbyDoctors[index];
                    return _buildDoctorCard(context, doctor);
                  },
                ),
    );
  }

  // Individual Doctor Card
  Widget _buildDoctorCard(BuildContext context, Map<String, dynamic> doctor) {
    bool isSelected = _selectedDoctorId == doctor['id'];
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      elevation: isSelected ? 8 : 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: isSelected ? BorderSide(color: AppColors.primaryTeal, width: 2) : BorderSide.none,
      ),
      color: AppColors.darkCard,
      child: InkWell(
        onTap: () => _focusOnDoctor(doctor),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(doctor['name'], style: AppTextStyles.cardTitle.copyWith(color: AppColors.darkText)),
              Text(
                doctor['specialty'].toString().capitalize(),
                style: AppTextStyles.bodyText1.copyWith(color: AppColors.primaryTeal),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.star, color: Colors.amber, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    '${doctor['rating']}',
                    style: AppTextStyles.bodyText1.copyWith(fontWeight: FontWeight.bold, color: AppColors.darkText),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Address: ${doctor['address']}',
                style: AppTextStyles.bodyText1.copyWith(color: AppColors.darkHintText),
              ),
              if (_showPhoneNumberId == doctor['id'])
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    'Phone: ${doctor['phone']}',
                    style: AppTextStyles.bodyText1.copyWith(color: AppColors.secondaryPink),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// String Extension for Capitalization
extension StringExtension on String {
  String capitalize() {
    if (this.isEmpty) return "";
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}

// Map Style for Dark Theme
class MapStyle {
  static const dark = '''
  [
    {"elementType": "geometry", "stylers": [{"color": "#212121"}]},
    {"elementType": "labels.icon", "stylers": [{"visibility": "off"}]},
    {"elementType": "labels.text.fill", "stylers": [{"color": "#757575"}]},
    {"elementType": "labels.text.stroke", "stylers": [{"color": "#212121"}]},
    {"featureType": "administrative", "elementType": "geometry", "stylers": [{"color": "#757575"}]},
    {"featureType": "administrative.country", "elementType": "labels.text.fill", "stylers": [{"color": "#9e9e9e"}]},
    {"featureType": "administrative.land_parcel", "stylers": [{"visibility": "off"}]},
    {"featureType": "administrative.locality", "elementType": "labels.text.fill", "stylers": [{"color": "#bdbdbd"}]},
    {"featureType": "poi", "elementType": "labels.text.fill", "stylers": [{"color": "#757575"}]},
    {"featureType": "poi.park", "elementType": "geometry", "stylers": [{"color": "#181818"}]},
    {"featureType": "poi.park", "elementType": "labels.text.fill", "stylers": [{"color": "#616161"}]},
    {"featureType": "poi.park", "elementType": "labels.text.stroke", "stylers": [{"color": "#1b1b1b"}]},
    {"featureType": "road", "elementType": "geometry.fill", "stylers": [{"color": "#2c2c2c"}]},
    {"featureType": "road", "elementType": "labels.text.fill", "stylers": [{"color": "#8a8a8a"}]},
    {"featureType": "road.arterial", "elementType": "geometry", "stylers": [{"color": "#373737"}]},
    {"featureType": "road.highway", "elementType": "geometry", "stylers": [{"color": "#3c3c3c"}]},
    {"featureType": "road.highway.controlled_access", "elementType": "geometry", "stylers": [{"color": "#4e4e4e"}]},
    {"featureType": "road.local", "elementType": "labels.text.fill", "stylers": [{"color": "#616161"}]},
    {"featureType": "transit", "elementType": "labels.text.fill", "stylers": [{"color": "#757575"}]},
    {"featureType": "water", "elementType": "geometry", "stylers": [{"color": "#000000"}]},
    {"featureType": "water", "elementType": "labels.text.fill", "stylers": [{"color": "#3d3d3d"}]}
  ]
  ''';
}