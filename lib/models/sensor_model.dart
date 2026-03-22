import 'package:flutter/foundation.dart';

enum HealthStatus { normal, warning, alert, leadsOff }

class AlertRecord {
  final DateTime time;
  final HealthStatus status;
  final double temp;
  final int hr, spo2, aq, ecgRaw;
  final String reason;

  AlertRecord({
    required this.time, required this.status,
    required this.temp, required this.hr,
    required this.spo2, required this.aq,
    required this.ecgRaw, required this.reason,
  });
}

class SensorModel extends ChangeNotifier {
  double temperature = 0;
  int airQuality = 0;
  int heartRate = 0;
  int spo2 = 0;
  int bpSys = 0;
  int bpDia = 0;
  int ecgRaw = 0;
  bool ecgLeadsOff = false;
  bool connected = false;

  List<double> ecgBuffer = List<double>.generate(300, (_) => 2048.0);
  List<AlertRecord> alertHistory = [];
  HealthStatus _lastNotifiedStatus = HealthStatus.normal;

  HealthStatus get status {
    if (!connected) return HealthStatus.normal;
    if (ecgLeadsOff) return HealthStatus.leadsOff;
    if (temperature > 39.0 || heartRate > 130 || heartRate < 40 ||
        spo2 < 90 || airQuality > 3000)
      return HealthStatus.alert;
    if (temperature > 37.8 || heartRate > 105 || heartRate < 50 ||
        spo2 < 94 || airQuality > 1800)
      return HealthStatus.warning;
    return HealthStatus.normal;
  }

  String get statusLabel {
    switch (status) {
      case HealthStatus.normal:   return 'NORMAL';
      case HealthStatus.warning:  return 'WARNING';
      case HealthStatus.alert:    return 'ALERT';
      case HealthStatus.leadsOff: return 'LEADS OFF';
    }
  }

  String get alertReason {
    List<String> reasons = [];
    if (temperature > 39.0) reasons.add('High fever (${temperature.toStringAsFixed(1)}°C)');
    if (heartRate > 130)    reasons.add('Tachycardia ($heartRate bpm)');
    if (heartRate < 40)     reasons.add('Bradycardia ($heartRate bpm)');
    if (spo2 < 90)          reasons.add('Critical SpO2 ($spo2%)');
    if (spo2 < 94)          reasons.add('Low SpO2 ($spo2%)');
    if (airQuality > 3000)  reasons.add('Dangerous air quality ($airQuality)');
    if (airQuality > 1800)  reasons.add('Poor air quality ($airQuality)');
    if (ecgLeadsOff)        reasons.add('ECG leads disconnected');
    return reasons.isEmpty ? 'All readings normal' : reasons.join(', ');
  }

  String get sensorSummary =>
    'Temp: ${temperature.toStringAsFixed(1)}°C | '
    'HR: $heartRate bpm | SpO2: $spo2% | '
    'AQ: $airQuality | ECG: ${ecgLeadsOff ? "leads off" : "connected"} | '
    'Status: $statusLabel';

  void updateFromBLE(List<int> bytes) {
    if (bytes.length < 9) return;
    temperature = ((bytes[0] << 8) | bytes[1]) / 100.0;
    airQuality  = (bytes[2] << 8) | bytes[3];
    heartRate   = bytes[4];
    spo2        = bytes[5];
    ecgRaw      = (bytes[6] << 8) | bytes[7];
    ecgLeadsOff = (bytes[8] & 0x01) != 0;
    if (bytes.length >= 11) {
      bpSys = bytes[9];
      bpDia = bytes[10];
    }

    ecgBuffer.removeAt(0);
    ecgBuffer.add(ecgRaw.toDouble());

    final s = status;
    if (s != _lastNotifiedStatus &&
        (s == HealthStatus.alert || s == HealthStatus.warning)) {
      alertHistory.insert(0, AlertRecord(
        time: DateTime.now(), status: s,
        temp: temperature, hr: heartRate,
        spo2: spo2, aq: airQuality,
        ecgRaw: ecgRaw, reason: alertReason,
      ));
      if (alertHistory.length > 100) alertHistory.removeLast();
      _lastNotifiedStatus = s;
    }
    if (s == HealthStatus.normal) _lastNotifiedStatus = HealthStatus.normal;
    notifyListeners();
  }

  void setConnected(bool val) {
    connected = val;
    notifyListeners();
  }
}