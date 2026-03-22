import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:printing/printing.dart';
import '../models/sensor_model.dart';
import '../models/patient_model.dart';
import '../services/ble_service.dart';
import '../services/pdf_service.dart';

class DashboardScreen extends StatelessWidget {
  final PatientModel patient;
  final BleService ble;
  const DashboardScreen({super.key, required this.patient, required this.ble});

  @override
  Widget build(BuildContext context) {
    final m = context.watch<SensorModel>();
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hello, ${patient.name}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
                  Text(
                    m.connected
                      ? 'Device connected'
                      : 'Device disconnected',
                    style: TextStyle(
                      color: m.connected ? Colors.green : Colors.red,
                      fontSize: 12)),
                ]),
              const Spacer(),
              GestureDetector(
                onTap: () async {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Generating report...')));
                  try {
                    final file = await PdfService.generateReport(
                      patient: patient,
                      sensor: context.read<SensorModel>());
                    await Printing.sharePdf(
                      bytes: await file.readAsBytes(),
                      filename: 'BioMonitor_Report.pdf');
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')));
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.teal.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.teal.withOpacity(0.3))),
                  child: const Icon(Icons.picture_as_pdf,
                    color: Colors.teal, size: 20)),
              ),
              const SizedBox(width: 8),
              Icon(
                m.connected
                  ? Icons.bluetooth_connected
                  : Icons.bluetooth_disabled,
                color: m.connected ? Colors.cyan : Colors.red),
            ]),
            const SizedBox(height: 20),
            Row(children: [
              _Card(
                label: 'Temperature',
                value: '${m.temperature.toStringAsFixed(1)}°C',
                icon: Icons.thermostat,
                color: m.temperature > 39
                  ? Colors.red
                  : m.temperature > 37.8
                    ? Colors.orange
                    : Colors.cyan,
                sub: m.temperature > 39
                  ? 'Fever - HIGH'
                  : m.temperature > 37.8
                    ? 'Slight fever'
                    : 'Normal'),
              const SizedBox(width: 12),
              _Card(
                label: 'Air Quality',
                value: m.airQuality.toString(),
                icon: Icons.air,
                color: m.airQuality > 3000
                  ? Colors.red
                  : m.airQuality > 1800
                    ? Colors.orange
                    : Colors.green,
                sub: m.airQuality > 3000
                  ? 'Dangerous'
                  : m.airQuality > 1800
                    ? 'Poor'
                    : 'Good'),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              _Card(
                label: 'Heart Rate',
                value: '${m.heartRate} bpm',
                icon: Icons.favorite,
                color: (m.heartRate > 130 || m.heartRate < 40)
                  ? Colors.red
                  : (m.heartRate > 105 || m.heartRate < 50)
                    ? Colors.orange
                    : Colors.pinkAccent,
                sub: m.heartRate > 130
                  ? 'Tachycardia'
                  : m.heartRate < 40
                    ? 'Bradycardia'
                    : 'Normal'),
              const SizedBox(width: 12),
              _Card(
                label: 'SpO2',
                value: '${m.spo2}%',
                icon: Icons.water_drop,
                color: m.spo2 < 90
                  ? Colors.red
                  : m.spo2 < 94
                    ? Colors.orange
                    : Colors.blue,
                sub: m.spo2 < 90
                  ? 'Critical'
                  : m.spo2 < 94
                    ? 'Low'
                    : 'Normal'),
            ]),
            const SizedBox(height: 20),
            const Text('ECG Preview',
              style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w500,
                fontSize: 13)),
            const SizedBox(height: 8),
            Container(
              height: 110,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFF0A1A0A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.green.withOpacity(0.2))),
              child: m.ecgLeadsOff
                ? const Center(
                    child: Text('Leads disconnected',
                      style: TextStyle(color: Colors.grey)))
                : ClipRect(
                    child: CustomPaint(
                      painter: _MiniEcg(m.ecgBuffer),
                      size: Size.infinite)),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A1A),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Patient Info',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                      fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  _InfoRow(Icons.person, patient.name, '${patient.age} yrs'),
                  if (patient.medicalHistory.isNotEmpty)
                    _InfoRow(Icons.medical_information,
                      'History', patient.medicalHistory),
                  _InfoRow(Icons.emergency, 'Emergency',
                    '${patient.emergencyContactName} · ${patient.emergencyContactNumber}'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final String label, value, sub;
  final IconData icon;
  final Color color;
  const _Card({
    required this.label, required this.value,
    required this.icon, required this.color,
    required this.sub});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 10),
          Text(value,
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.bold)),
          Text(label,
            style: const TextStyle(
              color: Colors.white54, fontSize: 11)),
          Text(sub,
            style: TextStyle(color: color, fontSize: 11)),
        ]),
    ));
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _InfoRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Icon(icon, color: Colors.white38, size: 14),
      const SizedBox(width: 8),
      Text('$label: ',
        style: const TextStyle(
          color: Colors.white38, fontSize: 12)),
      Expanded(
        child: Text(value,
          style: const TextStyle(
            color: Colors.white70, fontSize: 12),
          overflow: TextOverflow.ellipsis)),
    ]),
  );
}

class _MiniEcg extends CustomPainter {
  final List<double> data;
  _MiniEcg(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;
    final p = Paint()
      ..color = Colors.green
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final min = data.reduce((a, b) => a < b ? a : b);
    final max = data.reduce((a, b) => a > b ? a : b);
    final range = (max - min).clamp(1.0, double.infinity);
    final path = Path();
    for (int i = 0; i < data.length; i++) {
      final x = i / (data.length - 1) * size.width;
      final y = size.height * 0.1 +
        (1 - (data[i] - min) / range) * size.height * 0.8;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(_MiniEcg o) => true;
}