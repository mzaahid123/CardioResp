import 'package:url_launcher/url_launcher.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';
import '../models/sensor_model.dart';
import '../models/patient_model.dart';

class EmergencyService {

  // ── Get current location ──────────────────────────────────
  static Future<Position?> getLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }
      if (permission == LocationPermission.deniedForever) return null;

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );
    } catch (e) {
      print('[LOCATION ERROR] $e');
      return null;
    }
  }

  // ── Make phone call ───────────────────────────────────────
  static Future<void> makeCall(String number) async {
    final status = await Permission.phone.request();
    if (!status.isGranted) {
      print('[CALL] Permission denied');
      return;
    }
    final uri = Uri(scheme: 'tel', path: number);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  // ── Send SMS via url_launcher ─────────────────────────────
  // Opens the default SMS app with message pre-filled
  static Future<void> sendSMS({
    required String toNumber,
    required PatientModel patient,
    required SensorModel sensor,
    Position? location,
  }) async {
    String locationStr = location != null
      ? 'Location: https://maps.google.com/?q='
        '${location.latitude.toStringAsFixed(6)},'
        '${location.longitude.toStringAsFixed(6)}'
      : 'Location: unavailable';

    final message =
      'BIOMONITOR ALERT! '
      'Patient: ${patient.name} (${patient.age}yrs). '
      'Status: ${sensor.statusLabel}. '
      'Temp: ${sensor.temperature.toStringAsFixed(1)}C, '
      'HR: ${sensor.heartRate}bpm, '
      'SpO2: ${sensor.spo2}%, '
      'AQ: ${sensor.airQuality}ppm. '
      'Reason: ${sensor.alertReason}. '
      '$locationStr. '
      'Please check immediately!';

    // Encode message for URL
    final encoded = Uri.encodeComponent(message);
    final uri = Uri.parse('sms:$toNumber?body=$encoded');

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
        print('[SMS] Opened SMS app for $toNumber');
      } else {
        print('[SMS] Cannot launch SMS app');
      }
    } catch (e) {
      print('[SMS ERROR] $e');
    }
  }

  // ── Full emergency trigger ────────────────────────────────
  static Future<void> triggerEmergency({
    required PatientModel patient,
    required SensorModel sensor,
  }) async {
    print('[EMERGENCY] Getting location...');
    final position = await getLocation();

    print('[EMERGENCY] Opening SMS...');
    await sendSMS(
      toNumber: patient.emergencyContactNumber,
      patient: patient,
      sensor: sensor,
      location: position,
    );

    // Wait then call
    await Future.delayed(const Duration(seconds: 3));
    print('[EMERGENCY] Calling ${patient.emergencyContactNumber}...');
    await makeCall(patient.emergencyContactNumber);
  }

  // ── Get location as string ────────────────────────────────
  static Future<String> getLocationString() async {
    final position = await getLocation();
    if (position == null) return 'Location unavailable';
    return 'https://maps.google.com/?q='
      '${position.latitude.toStringAsFixed(6)},'
      '${position.longitude.toStringAsFixed(6)}';
  }
}