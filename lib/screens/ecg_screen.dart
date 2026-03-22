import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/sensor_model.dart';

class EcgScreen extends StatelessWidget {
  const EcgScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final m = context.watch<SensorModel>();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('ECG Monitor',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
              m.ecgLeadsOff
                ? 'Leads disconnected'
                : 'Live feed',
              style: TextStyle(
                color: m.ecgLeadsOff
                  ? Colors.grey : Colors.green,
                fontSize: 12)),
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF071007),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.green.withOpacity(0.2))),
                child: m.ecgLeadsOff
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.sensors_off,
                            color: Colors.grey, size: 48),
                          SizedBox(height: 12),
                          Text('Attach ECG electrodes',
                            style: TextStyle(color: Colors.grey)),
                        ]))
                  : ClipRect(
                      child: CustomPaint(
                        painter: EcgPainter(m.ecgBuffer),
                        size: Size.infinite)),
              )),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _Stat('Heart Rate', '${m.heartRate}',
                  'bpm', Colors.pinkAccent),
                _Stat('SpO2', '${m.spo2}',
                  '%', Colors.blueAccent),
                _Stat('ECG',
                  m.ecgLeadsOff ? 'OFF' : 'ON',
                  '', Colors.green),
              ]),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value, unit;
  final Color color;
  const _Stat(this.label, this.value, this.unit, this.color);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: 20, vertical: 12),
    decoration: BoxDecoration(
      color: const Color(0xFF1A1A1A),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withOpacity(0.25))),
    child: Column(children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.bold)),
          Padding(
            padding: const EdgeInsets.only(bottom: 3, left: 3),
            child: Text(unit,
              style: TextStyle(
                color: color.withOpacity(0.7),
                fontSize: 12))),
        ]),
      Text(label,
        style: const TextStyle(
          color: Colors.white54, fontSize: 11)),
    ]),
  );
}

class EcgPainter extends CustomPainter {
  final List<double> data;
  EcgPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = Colors.green.withOpacity(0.07)
      ..strokeWidth = 0.5;
    for (double x = 0; x < size.width; x += size.width / 20)
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    for (double y = 0; y < size.height; y += size.height / 8)
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    if (data.isEmpty) return;

    final mn = data.reduce((a, b) => a < b ? a : b);
    final mx = data.reduce((a, b) => a > b ? a : b);
    if ((mx - mn) < 1) {
      final paint = Paint()
        ..color = Colors.green.withValues(alpha: 0.4)
        ..strokeWidth = 1.5;
      canvas.drawLine(
        Offset(0, size.height / 2),
        Offset(size.width, size.height / 2),
        paint);
      return;
    }

    final paint = Paint()
      ..color = Colors.green
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final min = mn;
    final max = mx;
    final range = (max - min).clamp(1.0, double.infinity);
    final path = Path();
    for (int i = 0; i < data.length; i++) {
      final x = i / (data.length - 1) * size.width;
      final y = size.height * 0.1 +
        (1 - (data[i] - min) / range) * size.height * 0.8;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(EcgPainter o) => true;
}