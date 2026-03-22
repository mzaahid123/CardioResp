import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../models/sensor_model.dart';
import '../models/patient_model.dart';
import '../services/gemini_service.dart';
import '../services/tts_service.dart';
import '../services/emergency_service.dart';

class ChatbotScreen extends StatefulWidget {
  final PatientModel patient;
  const ChatbotScreen({super.key, required this.patient});
  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final _gemini = GeminiService();
  final _input  = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _loading = false;
  bool _muted   = false;
  final SpeechToText _speech = SpeechToText();
  bool _listening = false;
  bool _tamilMode = false;

  final _quickActions = [
    'How are my readings?',
    'What does my SpO2 mean?',
    'Is my heart rate normal?',
    'Is my temperature high?',
    'What should I do now?',
    'Is the air quality safe?',
    'Share my location',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_messages.isEmpty) {
        _sendAuto(
          'Hello! Greet the patient by name, briefly mention '
          'their current sensor readings in simple terms, '
          'and ask how they are feeling.',
        );
      }
    });
  }

  Future<void> _sendAuto(String prompt) async {
    final sensor = context.read<SensorModel>();
    setState(() => _loading = true);
    final reply = await _gemini.sendMessage(
      userMessage: prompt,
      patient: widget.patient,
      sensor: sensor,
    );
    setState(() {
      _messages.add(ChatMessage(text: reply, isUser: false));
      _loading = false;
    });
    if (!_muted) TtsService.speak(reply);
    _scrollDown();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _loading) return;
    _input.clear();

    // Handle location request
    if (text.toLowerCase().contains('location')) {
      setState(() => _messages.add(ChatMessage(text: text, isUser: true)));
      _scrollDown();
      final loc = await EmergencyService.getLocationString();
      setState(() => _messages.add(ChatMessage(
        text: 'Your current location:\n$loc', isUser: false)));
      _scrollDown();
      return;
    }

    final sensor = context.read<SensorModel>();
    setState(() {
      _messages.add(ChatMessage(text: text, isUser: true));
      _loading = true;
    });
    _scrollDown();

    final actualMessage = _tamilMode
      ? '[User is speaking Tamil. You MUST reply entirely in Tamil.] $text'
      : text;
    final reply = await _gemini.sendMessage(
      userMessage: actualMessage,
      patient: widget.patient,
      sensor: sensor,
    );
    setState(() {
      _messages.add(ChatMessage(text: reply, isUser: false));
      _loading = false;
    });
    if (!_muted) TtsService.speak(reply);
    _scrollDown();
  }

  void _scrollDown() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut);
      }
    });
  }

  Future<void> _listen() async {
    if (!_listening) {
      final available = await _speech.initialize(
        onError: (e) => setState(() => _listening = false),
      );
      if (available) {
        setState(() => _listening = true);
        _speech.listen(
          localeId: _tamilMode ? 'ta_IN' : 'en_IN',
          onResult: (result) {
            if (result.finalResult) {
              setState(() {
                _input.text = result.recognizedWords;
                _listening = false;
              });
              _send();
            }
          },
        );
      }
    } else {
      _speech.stop();
      setState(() => _listening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sensor = context.watch<SensorModel>();
    Color statusColor = switch (sensor.status) {
      HealthStatus.alert    => Colors.red,
      HealthStatus.warning  => Colors.orange,
      HealthStatus.leadsOff => Colors.grey,
      HealthStatus.normal   => Colors.green,
    };

    return SafeArea(child: Column(children: [
      // Header
      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 16, vertical: 12),
        color: const Color(0xFF111111),
        child: Row(children: [
          Container(width: 38, height: 38,
            decoration: BoxDecoration(
              color: Colors.cyan.withOpacity(0.15),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.cyan.withOpacity(0.4))),
            child: const Icon(Icons.health_and_safety,
              color: Colors.cyan, size: 20)),
          const SizedBox(width: 10),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('BioMonitor Assistant',
                style: TextStyle(color: Colors.white,
                  fontWeight: FontWeight.bold, fontSize: 14)),
              Text(sensor.sensorSummary,
                style: const TextStyle(
                  color: Colors.white38, fontSize: 10),
                overflow: TextOverflow.ellipsis),
            ])),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: statusColor.withOpacity(0.4))),
            child: Text(sensor.statusLabel,
              style: TextStyle(color: statusColor,
                fontSize: 10, fontWeight: FontWeight.bold))),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () {
              TtsService.stop();
              setState(() => _muted = !_muted);
            },
            child: Icon(
              _muted ? Icons.volume_off : Icons.volume_up,
              color: _muted ? Colors.grey : Colors.cyan,
              size: 22)),
        ]),
      ),

      // Messages
      Expanded(child: ListView.builder(
        controller: _scroll,
        padding: const EdgeInsets.all(16),
        itemCount: _messages.length + (_loading ? 1 : 0),
        itemBuilder: (ctx, i) {
          if (i == _messages.length) return _TypingIndicator();
          return _Bubble(msg: _messages[i]);
        },
      )),

      // Quick chips
      if (_messages.isEmpty ||
          (!_loading && !_messages.last.isUser))
        SizedBox(height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: _quickActions.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (ctx, i) => ActionChip(
              label: Text(_quickActions[i],
                style: const TextStyle(
                  color: Colors.cyan, fontSize: 11)),
              backgroundColor: Colors.cyan.withOpacity(0.08),
              side: BorderSide(
                color: Colors.cyan.withOpacity(0.3)),
              onPressed: () {
                _input.text = _quickActions[i];
                _send();
              }),
          )),

      // Input
      Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        color: const Color(0xFF111111),
        child: Column(children: [
          // Tamil toggle
          Row(children: [
            const Text('தமிழ்',
              style: TextStyle(color: Colors.white54, fontSize: 12)),
            const SizedBox(width: 8),
            Switch(
              value: _tamilMode,
              activeColor: Colors.orange,
              onChanged: (v) {
                setState(() => _tamilMode = v);
                TtsService.setLanguage(v ? 'ta-IN' : 'en-US');
              }),
            const Spacer(),
            if (_tamilMode)
              const Text('Tamil mode on — speak or type in Tamil',
                style: TextStyle(color: Colors.orange, fontSize: 10)),
          ]),
          Row(children: [
            Expanded(child: TextField(
              controller: _input,
              style: const TextStyle(color: Colors.white),
              onSubmitted: (_) => _send(),
              decoration: InputDecoration(
                hintText: _tamilMode
                  ? 'தமிழில் கேளுங்கள்...'
                  : 'Ask about your health...',
                hintStyle: const TextStyle(color: Colors.white30),
                filled: true,
                fillColor: const Color(0xFF1A1A1A),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: const BorderSide(
                    color: Colors.cyan, width: 1)),
              ),
            )),
            const SizedBox(width: 8),
            // Mic button
            GestureDetector(
              onTap: _listen,
              child: Container(
                width: 42, height: 42,
                decoration: BoxDecoration(
                  color: _listening
                    ? Colors.red
                    : Colors.white12,
                  shape: BoxShape.circle),
                child: Icon(
                  _listening ? Icons.mic : Icons.mic_none,
                  color: _listening ? Colors.white : Colors.white54,
                  size: 20))),
            const SizedBox(width: 8),
            // Send button
            GestureDetector(
              onTap: _send,
              child: Container(
                width: 42, height: 42,
                decoration: BoxDecoration(
                  color: _loading ? Colors.grey : Colors.cyan,
                  shape: BoxShape.circle),
                child: Icon(
                  _loading ? Icons.hourglass_top : Icons.send,
                  color: Colors.black, size: 18))),
          ]),
        ]),
      ),
    ]));
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage msg;
  const _Bubble({required this.msg});
  @override
  Widget build(BuildContext context) {
    final isUser = msg.isUser;
    return Align(
      alignment: isUser
        ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78),
        child: Column(
          crossAxisAlignment: isUser
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isUser
                  ? Colors.cyan.withOpacity(0.15)
                  : const Color(0xFF1E1E1E),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isUser ? 16 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 16)),
                border: Border.all(
                  color: isUser
                    ? Colors.cyan.withOpacity(0.3)
                    : Colors.white12)),
              child: Text(msg.text,
                style: TextStyle(
                  color: isUser
                    ? Colors.cyan.shade100 : Colors.white,
                  fontSize: 14, height: 1.5))),
            Padding(
              padding: const EdgeInsets.only(
                top: 4, left: 4, right: 4),
              child: Text(
                DateFormat('h:mm a').format(msg.time),
                style: const TextStyle(
                  color: Colors.white24, fontSize: 10))),
          ],
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  @override
  State<_TypingIndicator> createState() => _TypingState();
}

class _TypingState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
  }
  @override void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(
        horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12)),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) => Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: 7, height: 7,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(
                0.3 + 0.5 *
                  ((_ctrl.value * 3) - i).clamp(0.0, 1.0)),
              shape: BoxShape.circle))))),
    ),
  );
}