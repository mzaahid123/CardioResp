import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../models/sensor_model.dart';
import '../models/patient_model.dart';

class PdfService {
  static Future<File> generateReport({
    required PatientModel patient,
    required SensorModel sensor,
  }) async {
    final pdf = pw.Document();
    final now     = DateTime.now();
    final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(now);

    pdf.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (context) => [

        // ── Header ──────────────────────────────────────────
        pw.Container(
          padding: const pw.EdgeInsets.all(16),
          decoration: pw.BoxDecoration(
            color: PdfColors.teal,
            borderRadius: pw.BorderRadius.circular(8)),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('BioMonitor Health Report',
                    style: pw.TextStyle(
                      color: PdfColors.white,
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold)),
                  pw.Text('Generated: $dateStr',
                    style: const pw.TextStyle(
                      color: PdfColors.white, fontSize: 10)),
                ]),
              pw.Text('CONFIDENTIAL',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold)),
            ])),

        pw.SizedBox(height: 20),

        // ── Patient Info ─────────────────────────────────────
        pw.Text('Patient Information',
          style: pw.TextStyle(
            fontSize: 14, fontWeight: pw.FontWeight.bold,
            color: PdfColors.teal)),
        pw.Divider(color: PdfColors.teal),
        pw.SizedBox(height: 8),

        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey300),
          children: [
            _tableRow('Name', patient.name),
            _tableRow('Age', '${patient.age} years'),
            _tableRow('Medical History',
              patient.medicalHistory.isEmpty
                ? 'None' : patient.medicalHistory),
            _tableRow('Emergency Contact',
              '${patient.emergencyContactName} '
              '(${patient.emergencyContactNumber})'),
          ]),

        pw.SizedBox(height: 20),

        // ── Current Readings ─────────────────────────────────
        pw.Text('Current Vital Signs',
          style: pw.TextStyle(
            fontSize: 14, fontWeight: pw.FontWeight.bold,
            color: PdfColors.teal)),
        pw.Divider(color: PdfColors.teal),
        pw.SizedBox(height: 8),

        pw.Row(children: [
          _vitalCard('Temperature',
            '${sensor.temperature.toStringAsFixed(1)}°C',
            sensor.temperature > 37.8
              ? PdfColors.orange : PdfColors.green),
          pw.SizedBox(width: 8),
          _vitalCard('Heart Rate',
            '${sensor.heartRate} bpm',
            sensor.heartRate > 100
              ? PdfColors.orange : PdfColors.green),
          pw.SizedBox(width: 8),
          _vitalCard('SpO2',
            '${sensor.spo2}%',
            sensor.spo2 < 94
              ? PdfColors.orange : PdfColors.green),
          pw.SizedBox(width: 8),
          _vitalCard('Air Quality',
            '${sensor.airQuality} AQI',
            sensor.airQuality > 100
              ? PdfColors.orange : PdfColors.green),
        ]),

        pw.SizedBox(height: 8),

        pw.Row(children: [
          _vitalCard('Blood Pressure',
            '${sensor.bpSys}/${sensor.bpDia} mmHg',
            PdfColors.blue700),
          pw.SizedBox(width: 8),
          _vitalCard('ECG Status',
            sensor.ecgLeadsOff ? 'Leads Off' : 'Connected',
            sensor.ecgLeadsOff
              ? PdfColors.red : PdfColors.green),
          pw.SizedBox(width: 8),
          _vitalCard('Overall Status',
            sensor.statusLabel,
            sensor.status == HealthStatus.alert
              ? PdfColors.red
              : sensor.status == HealthStatus.warning
                ? PdfColors.orange : PdfColors.green),
          pw.SizedBox(width: 8),
          pw.Expanded(child: pw.SizedBox()),
        ]),

        pw.SizedBox(height: 20),

        // ── ECG Chart ─────────────────────────────────────────
        pw.Text('ECG Waveform (Recent)',
          style: pw.TextStyle(
            fontSize: 14, fontWeight: pw.FontWeight.bold,
            color: PdfColors.teal)),
        pw.Divider(color: PdfColors.teal),
        pw.SizedBox(height: 8),

        pw.Container(
          height: 80,
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey300),
            borderRadius: pw.BorderRadius.circular(4)),
          child: pw.CustomPaint(
            painter: (canvas, size) {
              final data = sensor.ecgBuffer;
              if (data.isEmpty) return;
              final mn = data.reduce((a, b) => a < b ? a : b);
              final mx = data.reduce((a, b) => a > b ? a : b);
              final range = (mx - mn).clamp(1.0, double.infinity);
              canvas
                ..setColor(PdfColors.green)
                ..setLineWidth(0.5);
              for (int i = 1; i < data.length; i++) {
                final x1 = (i - 1) / data.length * size.x;
                final x2 = i / data.length * size.x;
                final y1 = size.y -
                  (data[i-1] - mn) / range * size.y;
                final y2 = size.y -
                  (data[i]   - mn) / range * size.y;
                canvas
                  ..moveTo(x1, y1)
                  ..lineTo(x2, y2)
                  ..strokePath();
              }
            },
          )),

        pw.SizedBox(height: 20),

        // ── Alert History ─────────────────────────────────────
        if (sensor.alertHistory.isNotEmpty) ...[
          pw.Text('Alert History',
            style: pw.TextStyle(
              fontSize: 14, fontWeight: pw.FontWeight.bold,
              color: PdfColors.teal)),
          pw.Divider(color: PdfColors.teal),
          pw.SizedBox(height: 8),

          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300),
            columnWidths: {
              0: const pw.FlexColumnWidth(2),
              1: const pw.FlexColumnWidth(1),
              2: const pw.FlexColumnWidth(3),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(
                  color: PdfColors.teal),
                children: [
                  _headerCell('Date & Time'),
                  _headerCell('Status'),
                  _headerCell('Reason'),
                ]),
              ...sensor.alertHistory.take(20).map((a) =>
                pw.TableRow(children: [
                  _cell(DateFormat('dd/MM HH:mm').format(a.time)),
                  _cell(a.status == HealthStatus.alert
                    ? 'ALERT' : 'WARNING'),
                  _cell(a.reason),
                ])),
            ]),
          pw.SizedBox(height: 20),
        ],

        // ── Doctor Notes ──────────────────────────────────────
        pw.Text('Clinical Notes',
          style: pw.TextStyle(
            fontSize: 14, fontWeight: pw.FontWeight.bold,
            color: PdfColors.teal)),
        pw.Divider(color: PdfColors.teal),
        pw.SizedBox(height: 8),

        pw.Container(
          height: 80,
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey300),
            borderRadius: pw.BorderRadius.circular(4)),
          child: pw.SizedBox()),

        pw.SizedBox(height: 12),
        pw.Text(
          'Doctor Signature: _______________________'
          '          Date: _______________',
          style: const pw.TextStyle(fontSize: 10)),

        pw.SizedBox(height: 20),

        // ── Footer ────────────────────────────────────────────
        pw.Divider(),
        pw.Text(
          'Generated by BioMonitor — SRM Institute of Science '
          'and Technology, ECE Department. This report is '
          'auto-generated from wearable sensor data and should '
          'be reviewed by a qualified medical professional.',
          style: const pw.TextStyle(
            fontSize: 8, color: PdfColors.grey)),
      ],
    ));

    final dir  = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/biomonitor_report_'
      '${DateFormat('yyyyMMdd_HHmm').format(now)}.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  static pw.TableRow _tableRow(String label, String value) =>
    pw.TableRow(children: [
      pw.Padding(
        padding: const pw.EdgeInsets.all(6),
        child: pw.Text(label,
          style: pw.TextStyle(
            fontWeight: pw.FontWeight.bold, fontSize: 10))),
      pw.Padding(
        padding: const pw.EdgeInsets.all(6),
        child: pw.Text(value,
          style: const pw.TextStyle(fontSize: 10))),
    ]);

  static pw.Widget _vitalCard(
      String label, String value, PdfColor color) =>
    pw.Expanded(child: pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        border: pw.Border.all(color: color),
        borderRadius: pw.BorderRadius.circular(6)),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label,
            style: const pw.TextStyle(
              fontSize: 8, color: PdfColors.grey700)),
          pw.SizedBox(height: 4),
          pw.Text(value,
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: color)),
        ])));

  static pw.Widget _headerCell(String text) =>
    pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(text,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontWeight: pw.FontWeight.bold,
          fontSize: 9)));

  static pw.Widget _cell(String text) =>
    pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(text,
        style: const pw.TextStyle(fontSize: 9)));
}