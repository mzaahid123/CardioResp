import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/patient_model.dart';
import '../models/sensor_model.dart';

const _geminiApiKey = 'AIzaSyBLkthAn2yFx1p6Wvjq2r5WpkEZdzNhjdY';
const _geminiUrl =
    'https://generativelanguage.googleapis.com/v1beta/models/'
    'gemini-2.0-flash:generateContent?key=$_geminiApiKey';

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime time;
  ChatMessage({required this.text, required this.isUser})
      : time = DateTime.now();
}

class GeminiService {
  final List<Map<String, dynamic>> _history = [];
  int _failCount = 0;

  String _systemPrompt(PatientModel p, SensorModel s) =>
    'You are BioMonitor Assistant. '
    'Patient: ${p.name}, ${p.age}yrs. '
    'History: ${p.medicalHistory.isEmpty ? "none" : p.medicalHistory}. '
    'Readings: ${s.sensorSummary}. '
    'If English reply in English. If Tamil reply in Tamil. '
    'Complete responses only (min 2 sentences). Be warm. Never diagnose. '
    'No model identifies.';

  Future<String> sendMessage({
    required String userMessage,
    required PatientModel patient,
    required SensorModel sensor,
  }) async {
    // Clear history if too many failures
    if (_failCount >= 2) {
      _history.clear();
      _failCount = 0;
    }

    final contents = <Map<String, dynamic>>[];

    // System context
    contents.add({
      'role': 'user',
      'parts': [{'text': _systemPrompt(patient, sensor)}]
    });
    contents.add({
      'role': 'model',
      'parts': [{'text': 'Ready to assist ${patient.name}.'}]
    });

    // Only keep last 4 messages to prevent timeout
    final recentHistory = _history.length > 4
        ? _history.sublist(_history.length - 4)
        : List<Map<String, dynamic>>.from(_history);
    contents.addAll(recentHistory);

    contents.add({
      'role': 'user',
      'parts': [{'text': userMessage}]
    });

    final body = jsonEncode({
      'contents': contents,
      'generationConfig': {
        'temperature': 0.7,
        'maxOutputTokens': 250,
      },
    });

    // Retry logic for 429 (Rate Limit) with exponential backoff
    for (int attempt = 0; attempt < 3; attempt++) {
      try {
        final response = await http.post(
          Uri.parse(_geminiUrl),
          headers: {'Content-Type': 'application/json'},
          body: body,
        ).timeout(const Duration(seconds: 25));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final candidates = data['candidates'] as List?;
          if (candidates == null || candidates.isEmpty) {
            _failCount++;
            return _fallback(sensor);
          }
          final parts = candidates[0]['content']?['parts'] as List?;
          if (parts == null || parts.isEmpty) {
            _failCount++;
            return _fallback(sensor);
          }
          final reply = parts[0]['text'] as String;

          if (reply.trim().isNotEmpty && reply.length > 5) {
            _history.add({'role': 'user', 'parts': [{'text': userMessage}]});
            _history.add({'role': 'model', 'parts': [{'text': reply}]});
            if (_history.length > 8) _history.removeRange(0, 2);
            _failCount = 0;
            return reply.trim();
          } else {
            _failCount++;
            return _fallback(sensor);
          }
        } else if (response.statusCode == 429) {
          // Rate limited — back off and retry
          print('Gemini 429: Rate limited. Attempt ${attempt + 1}/3');
          if (attempt < 2) {
            final delay = (attempt + 1) * 7; // 7s, 14s...
            await Future.delayed(Duration(seconds: delay));
            continue;
          }
          _failCount++;
          return 'The AI assistant is currently very busy (Rate Limit). '
                 'Please wait about 45 seconds before asking another question.';
        } else {
          print('Gemini API error ${response.statusCode}: ${response.body}');
          _failCount++;
          return 'Service is busy. Status: ${response.statusCode}. '
                 'Your readings: ${sensor.sensorSummary}';
        }
      } on Exception catch (e) {
        _failCount++;
        if (e.toString().contains('TimeoutException')) {
          return 'Request timed out. Please check your network connection.';
        }
        return _fallback(sensor);
      }
    }
    return _fallback(sensor);
  }

  String _fallback(SensorModel s) =>
    'I am having trouble connecting right now. '
    'Your current readings are: ${s.sensorSummary}. '
    'Please check your internet connection.';

  void clearHistory() {
    _history.clear();
    _failCount = 0;
  }
}