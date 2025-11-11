

import 'dart:convert';
import 'dart:developer';
import 'dart:isolate';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Nearby Places Finder',
      home: MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  static const platform = MethodChannel('background_service_channel');
  String _serviceStatus = 'Service not started';
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
//----------
  FlutterTts flutterTts = FlutterTts();
  LatLng? _currentLatLng;
  List<Map<String, dynamic>> _places = [];
  String category = "commercial.supermarket";

  final String apiKey = "1423ac99c5574375a57359986e139a28";

  @override
  void initState() {
    super.initState();
    getCurrentPosition();
    // testapi();
    // Listen for calls coming *from Kotlin*
    platform.setMethodCallHandler((call) async {
      if (call.method == "triggerFlutterVoice") {

         _callApiForTest();
        await flutterTts.speak("Triggered from Kotlin background task!");
        return "Voice executed successfully";
      }
      return null;
    });
  }
   _callApiForTest()async {
    await getCurrentPosition();
     final url = 'https://lightgoldenrodyellow-llama-868002.hostingersite.com/api/insert_location.php';
    try{
  final result =await http.post(

      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      body:
      json.encode(
      {
    "Lat" : _currentLatLng?.latitude.toString(),
    "Lng" : _currentLatLng?.longitude.toString()


  //  'lng': _currentLatLng!.longitude.toString(),
  }));
  // Log everything clearly
  log("STATUS CODE: ${result.statusCode}");
  log("BODY: ${result.body}");
    }catch(e){
      log("Error calling api: $e");
    }
  }
  Future<void> _startService() async {
    try {
      final result = await platform.invokeMethod('startService');
      log("Result of the start service method: $result");
      setState(() => _serviceStatus = result.toString());
    } on PlatformException catch (e) {
      setState(() => _serviceStatus = "Failed to start service: ${e.message}");
    }
  }

  Future<void> _stopService() async {
    try {
      final result = await platform.invokeMethod('stopService');
      log("Result of the stop service method: $result");
      setState(() => _serviceStatus = result.toString());
    } on PlatformException catch (e) {
      setState(() => _serviceStatus = "Failed to stop service: ${e.message}");
    }
  }

  // 📍 Get current location
  Future<void> getCurrentPosition() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      log("Location permission permanently denied");
      return;
    }

    try {
      Position position = await Geolocator.getCurrentPosition();
      setState(() {
        _currentLatLng = LatLng(position.latitude, position.longitude);
      });
      log(_currentLatLng.toString());
      _mapController.move(_currentLatLng!, 15.5);
      await fetchNearbyPlaces(_currentLatLng!);
    } catch (e) {
      log("Error getting location: $e");
    }
  }


  // 🌍 Fetch nearby places from Geoapify
  Future<void> fetchNearbyPlaces(LatLng latLng) async {
    final double lat = latLng.latitude;
    final double lon = latLng.longitude;

    final url =
        'https://api.geoapify.com/v2/places?categories=$category&filter=circle:$lon,$lat,3000&limit=20&apiKey=$apiKey';

    try {
      final response = await http.get(Uri.parse(url));
      log("Fetch near by placess");
      log(response.body);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final features = data['features'] as List;

        List<Map<String, dynamic>> places = features.map((place) {
          final props = place['properties'];
          final geometry = place['geometry']['coordinates'];
          return {
            'name': props['name'] ?? 'Unnamed',
            'address': props['formatted'] ?? 'No address',
            'opening_hours': props['opening_hours'] ?? 'Not available',
            'lat': geometry[1],
            'lon': geometry[0],
          };
        }).toList();

        setState(() {
          _places = places;
        });
      } else {
        log("Failed to fetch places: ${response.statusCode}");
      }
    } catch (e) {
      log("Error fetching places: $e");
    }
  }

  // 📜 Show bottom sheet with details
  void _showPlaceDetails(Map<String, dynamic> place) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.white,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Wrap(
              runSpacing: 10,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  place['name'],
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Text(place['address']),
                const Divider(),
                Row(
                  children: [
                    const Icon(Icons.access_time, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      "Hours: ${place['opening_hours']}",
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: () async {
                    final Uri uri = Uri.parse(
                        'https://www.google.com/maps/search/?api=1&query=${place['lat']},${place['lon']}');

                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri);
                    }
                  },
                  icon: const Icon(Icons.map),
                  label: const Text("Open in Google Maps"),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 🗺️ Marker builder
  List<Marker> _buildMarkers() {
    List<Marker> markers = [];
    if (_currentLatLng != null) {
      // Current location marker
      markers.add(
        Marker(
          point: _currentLatLng!,
          width: 80,
          height: 80,
          child: const Icon(Icons.my_location,
              color: Colors.red, size: 35),
        ),
      );
    }

    // Nearby places markers
    for (var place in _places) {
      markers.add(
        Marker(
          point: LatLng(place['lat'], place['lon']),
          width: 150,
          height: 50,
       child: GestureDetector(
            onTap: () => _showPlaceDetails(place),
            child: Column(
              children: [
                const Icon(Icons.location_on, color: Colors.blue, size: 30),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    place['name'],
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return markers;
  }

  // 🔍 Handle search
  void _searchPlaces() {
    String query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return;

    // Convert user text to Geoapify categories
    Map<String, String> categoryMap = {
      'supermarket': 'commercial.supermarket',
      'hospital': 'healthcare.hospital',
      'school': 'education.school',
      'restaurant': 'catering.restaurant',
      'bank': 'financial.bank',
      'mosque':'memorial.muslim',
     'pharmacy':'healthcare.pharmacy',
      'hotel':'accommodation.hotel',
      'cafe':'catering.cafe',
      'night club':'adult.nightclub',
      'hostel':'accommodation.hostel',
      'worship':'building.place_of_worship'

    };

    setState(() {
      category = categoryMap[query] ?? query; // fallback to direct
    });

    if (_currentLatLng != null) {
      fetchNearbyPlaces(_currentLatLng!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(

        backgroundColor: Colors.blueAccent,
        actions: [
         TextButton(onPressed: _callApiForTest, child: const Text('LatLng'),),
         TextButton(onPressed: _startService, child: const Text('Start Service'),),
         TextButton(onPressed: _stopService, child: const Text('Stop Service'),),
        ]
      ),
      body: SafeArea(
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: const LatLng(31.4504, 73.1350),
                initialZoom: 13.0,
                onTap: (tapPos, point) async {
                  setState(() {
                    _currentLatLng = point;
                  });
                  _mapController.move(point, 15);
                  await fetchNearbyPlaces(point);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate:
                  'https://tile.thunderforest.com/landscape/{z}/{x}/{y}.png?apikey=b6a8525defbf438681eb75c85015c10a',
                  userAgentPackageName: 'com.example.app',
                ),
                MarkerLayer(markers: _buildMarkers()),
                RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution(
                      '© OpenStreetMap contributors',
                      onTap: () => launchUrl(
                          Uri.parse('https://openstreetmap.org/copyright')),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              top:80,
              left:20,
              child:  Text(_serviceStatus, style: const TextStyle(fontSize: 18)),),
            // 🔍 Search field
            Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    )
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: const InputDecoration(
                          hintText: "Search (e.g. hospital, school...)",
                          border: InputBorder.none,
                        ),
                        onSubmitted: (_) => _searchPlaces(),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.search, color: Colors.blueAccent),
                      onPressed: _searchPlaces,
                    ),
                  ],
                ),
              ),
            ),

            // 📍 My location button
            Positioned(
              bottom: 20,
              right: 20,
              child: FloatingActionButton(
                backgroundColor: Colors.blueAccent,
                onPressed: getCurrentPosition,
                child: const Icon(Icons.my_location),
              ),
            ),

          ],
        ),
      ),
    );
  }
}


// // main.dart
// import 'dart:convert';
// import 'dart:developer';
// import 'dart:isolate';
// import 'dart:ui';
//
// import 'package:background_locator_2/settings/android_settings.dart';
// import 'package:background_locator_2/settings/ios_settings.dart';
// import 'package:flutter/material.dart';
// import 'package:background_locator_2/background_locator.dart';
// import 'package:background_locator_2/location_dto.dart';
// import 'package:background_locator_2/settings/locator_settings.dart';
// import 'package:flutter_tts/flutter_tts.dart';
// import 'package:http/http.dart' as http;
// import 'package:permission_handler/permission_handler.dart';
//
// import 'background_servics.dart';
//
// void main() async {
//   WidgetsFlutterBinding.ensureInitialized();
//   runApp(const MyApp());
// }
//
// class MyApp extends StatefulWidget {
//   const MyApp({super.key});
//
//   @override
//   State<MyApp> createState() => _MyAppState();
// }
//
// class _MyAppState extends State<MyApp> {
//   static const String _isolateName = "LocatorIsolate";
//   ReceivePort port = ReceivePort();
//   bool _isRunning = false;
//   final FlutterTts flutterTts = FlutterTts();
//   @override
//   void initState() {
//     super.initState();
//     initLocationService();
//     // initPlatformState();
//     // IsolateNameServer.registerPortWithName(port.sendPort, _isolateName);
//     // port.listen((dynamic data) async{
//     //   await flutterTts.setLanguage("en-US");
//     //   await flutterTts.setPitch(1.0);
//     //   await flutterTts.speak("Hello, I am running through Dart code");
//     // });
//
//   }
//   // Future<void> initPlatformState() async {
//   //   await BackgroundLocator.initialize();
//   // }
//   Future<void> initLocationService() async {
//     // Ask permissions
//     var status = await Permission.locationAlways.request();
//     if (!status.isGranted) {
//       debugPrint("Location permission not granted");
//       return;
//     }
//
//     await BackgroundLocator.initialize();
//   }
//
//   void _startLocator() {
//  BackgroundLocator.registerLocationUpdate(
//       backgroundCallback,
//
//       autoStop: false,
//       iosSettings: const IOSSettings(
//         accuracy: LocationAccuracy.NAVIGATION,
//         distanceFilter: 0,
//       ),
//       androidSettings: const AndroidSettings(
//         accuracy: LocationAccuracy.NAVIGATION,
//         interval: 60000,
//         distanceFilter: 0,
//         androidNotificationSettings: AndroidNotificationSettings(
//           notificationChannelName: 'Location Tracking',
//           notificationTitle: 'Background Service Running',
//           notificationMsg: 'Tracking your location in background',
//           notificationBigMsg:
//           'Background locator is tracking your location and triggering actions',
//           notificationIcon: '',
//           notificationTapCallback: null,
//         ),
//       ),
//     );
//
//
//     setState(() => _isRunning = true);
//   }
//
//   void _stopLocator() {
//     BackgroundLocator.unRegisterLocationUpdate();
//     setState(() => _isRunning = false);
//   }
//   @pragma('vm:entry-point')
//   void callbackDispatcher() {
//     BackgroundLocator.registerLocationUpdate(backgroundCallback);
//   }
//
//
//
//   @pragma('vm:entry-point')
//   void backgroundCallback(LocationDto locationDto) async {
//     log("Background location: ${locationDto.latitude}, ${locationDto.longitude}");
//
//      final url = 'https://lightgoldenrodyellow-llama-868002.hostingersite.com/api/insert_location.php';
//     try{
//   final result =await http.post(
//
//       Uri.parse(url),
//       headers: {'Content-Type': 'application/json'},
//       body:
//       json.encode(
//       {
//     "Lat" : "10",
//     "Lng" : "10"
//
//   //  'lng': _currentLatLng!.longitude.toString(),
//   }));
//   // Log everything clearly
//   log("STATUS CODE: ${result.statusCode}");
//   log("BODY: ${result.body}");
//     }catch(e){
//       log("Error calling api: $e");
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       home: Scaffold(
//         appBar: AppBar(title: const Text('Background Service Example')),
//         body: Center(
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               Text(_isRunning ? 'Service Running' : 'Service Stopped'),
//               const SizedBox(height: 20),
//               ElevatedButton(
//                 onPressed: _isRunning ? _stopLocator : _startLocator,
//                 child: Text(_isRunning ? 'Stop Service' : 'Start Service'),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }