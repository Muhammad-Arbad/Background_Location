// // background_callback.dart
// import 'dart:async';
// import 'dart:developer';
// import 'dart:isolate';
// import 'dart:ui';
// import 'package:background_locator_2/location_dto.dart';
// import 'package:flutter_tts/flutter_tts.dart';
//
// @pragma('vm:entry-point')
//  void backgroundCallback(LocationDto locationDto) async {
//   log("Background location: ${locationDto.latitude}, ${locationDto.longitude}");
//
//   final flutterTts = FlutterTts();
//
//   await flutterTts.setLanguage("en-US");
//   await flutterTts.setPitch(1.0);
//
//   // Speak when background is triggered
//   await flutterTts.speak("Hello, I am running through Dart code.");
// }
//
// // import 'dart:developer';
// // import 'package:flutter_background_service/flutter_background_service.dart';
// // import 'package:flutter_background_service_android/flutter_background_service_android.dart';
// // import 'package:geolocator/geolocator.dart';
// // import 'package:http/http.dart' as http;
// //
// // Future<void> initializeService() async {
// //   final service = FlutterBackgroundService();
// //
// //   await service.configure(
// //     androidConfiguration: AndroidConfiguration(
// //       onStart: onStart,
// //       isForegroundMode: true,
// //       autoStart: true,
// //       notificationChannelId: 'my_foreground',
// //       initialNotificationTitle: 'Location Tracking Active',
// //       initialNotificationContent: 'Tracking your location in background...',
// //       foregroundServiceNotificationId: 888,
// //     ),
// //     iosConfiguration: IosConfiguration(
// //       autoStart: false,
// //     ),
// //   );
// //
// //   await service.startService();
// // }
// //
// // /// Background isolate entry point
// // @pragma('vm:entry-point')
// // void onStart(ServiceInstance service) async {
// //   if (service is AndroidServiceInstance) {
// //     service.on('stopService').listen((event) {
// //       service.stopSelf();
// //     });
// //   }
// //
// //   // Ensure permissions are granted
// //   bool permissionGranted = await Geolocator.isLocationServiceEnabled();
// //   if (!permissionGranted) return;
// //
// //   LocationPermission permission = await Geolocator.checkPermission();
// //   if (permission == LocationPermission.denied) {
// //     permission = await Geolocator.requestPermission();
// //   }
// //
// //   if (permission == LocationPermission.deniedForever) return;
// //
// //   // Listen to location updates
// //   Geolocator.getPositionStream(
// //     locationSettings: const LocationSettings(
// //       accuracy: LocationAccuracy.high,
// //       distanceFilter: 10,
// //     ),
// //   ).listen((Position position) async {
// //     log("Background location: ${position.latitude}, ${position.longitude}");
// //
// //     // ✅ Send to your API
// //     try {
// //       await http.post(
// //         Uri.parse("https://your-server.com/api/update-location"),
// //         body: {
// //           "lat": "${position.latitude}",
// //           "lng": "${position.longitude}",
// //         },
// //       );
// //     } catch (e) {
// //       log("Error sending to API: $e");
// //     }
// //
// //     // ✅ Update foreground notification
// //     if (service is AndroidServiceInstance) {
// //       service.setForegroundNotificationInfo(
// //         title: "Tracking Active",
// //         content:
// //         "Lat: ${position.latitude.toStringAsFixed(4)}, Lng: ${position.longitude.toStringAsFixed(4)}",
// //       );
// //     }
// //
// //     // ✅ Send update to UI
// //     service.invoke('update', {
// //       'lat': position.latitude,
// //       'lng': position.longitude,
// //     });
// //   });
// // }
