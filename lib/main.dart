import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'models/sensor_model.dart';
import 'models/patient_model.dart';
import 'services/alert_service.dart';
import 'services/tts_service.dart';
import 'services/reminder_service.dart';
import 'screens/setup_screen.dart';
import 'screens/scan_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AlertService.init();
  await TtsService.init();
  await ReminderService.init();
  final patient = await PatientModel.load();
  runApp(
    ChangeNotifierProvider(
      create: (_) => SensorModel(),
      child: BioMonitorApp(isFirstRun: !patient.isSetup),
    ),
  );
}

class BioMonitorApp extends StatelessWidget {
  final bool isFirstRun;
  const BioMonitorApp({super.key, required this.isFirstRun});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'BioMonitor',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF0D0D0D),
      colorScheme: const ColorScheme.dark(primary: Colors.cyan),
    ),
    home: isFirstRun ? const SetupScreen() : const ScanScreen(),
  );
}