import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/sensor_model.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final alerts = context.watch<SensorModel>().alertHistory;
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Alert History',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold))),
          if (alerts.isEmpty)
            const Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle_outline,
                      color: Colors.green, size: 48),
                    SizedBox(height: 12),
                    Text('No alerts — all readings normal',
                      style: TextStyle(color: Colors.white54)),
                  ])))
          else
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: alerts.length,
                separatorBuilder: (_, __) =>
                  const SizedBox(height: 8),
                itemBuilder: (ctx, i) {
                  final a = alerts[i];
                  final isAlert = a.status == HealthStatus.alert;
                  final color =
                    isAlert ? Colors.red : Colors.orange;
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.07),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: color.withOpacity(0.3))),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(
                            isAlert
                              ? Icons.warning_rounded
                              : Icons.info_outline,
                            color: color, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            isAlert ? 'ALERT' : 'WARNING',
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold)),
                          const Spacer(),
                          Text(
                            DateFormat('dd MMM · hh:mm a')
                              .format(a.time),
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 11)),
                        ]),
                        const SizedBox(height: 8),
                        Text(a.reason,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13)),
                        const SizedBox(height: 8),
                        Wrap(spacing: 8, children: [
                          _Pill('${a.temp.toStringAsFixed(1)}°C',
                            Colors.cyan),
                          _Pill('${a.hr} bpm', Colors.pink),
                          _Pill('SpO2 ${a.spo2}%', Colors.blue),
                          _Pill('AQ ${a.aq}', Colors.green),
                        ]),
                      ],
                    ),
                  );
                },
              )),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color color;
  const _Pill(this.text, this.color);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withOpacity(0.3))),
    child: Text(text,
      style: TextStyle(color: color, fontSize: 11)));
}