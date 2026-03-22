import 'package:flutter/material.dart';
import '../models/patient_model.dart';
import 'scan_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _name    = TextEditingController();
  final _age     = TextEditingController();
  final _history = TextEditingController();
  final _ecName  = TextEditingController();
  final _ecNum   = TextEditingController();

  Future<void> _save() async {
    if (_name.text.isEmpty || _age.text.isEmpty || _ecNum.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill name, age and emergency number')));
      return;
    }
    final p = PatientModel(
      name: _name.text.trim(),
      age: int.tryParse(_age.text) ?? 0,
      medicalHistory: _history.text.trim(),
      emergencyContactName: _ecName.text.trim(),
      emergencyContactNumber: _ecNum.text.trim(),
    );
    await p.save();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const ScanScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              const Text('BioMonitor',
                style: TextStyle(
                  color: Colors.cyan,
                  fontSize: 28,
                  fontWeight: FontWeight.bold)),
              const Text('Patient Setup',
                style: TextStyle(
                  color: Colors.white54, fontSize: 16)),
              const SizedBox(height: 36),
              _label('Your Name'),
              _field(_name, 'e.g. Murali'),
              _label('Age'),
              _field(_age, 'e.g. 21',
                type: TextInputType.number),
              _label('Medical History / Conditions'),
              _field(_history,
                'e.g. Asthma, diabetes... or none',
                maxLines: 3),
              const SizedBox(height: 8),
              const Divider(color: Colors.white12),
              const SizedBox(height: 8),
              const Text('Emergency Contact',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 15)),
              const SizedBox(height: 12),
              _label('Contact Name'),
              _field(_ecName, 'e.g. Amma / Appa / Tharun'),
              _label('Phone Number'),
              _field(_ecNum, '+91 xxxxxxxxxx',
                type: TextInputType.phone),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyan,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
                  onPressed: _save,
                  child: const Text('Save & Continue',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 16)),
                )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 6, top: 16),
    child: Text(t,
      style: const TextStyle(
        color: Colors.white70, fontSize: 13)));

  Widget _field(TextEditingController c, String hint,
      {TextInputType? type, int maxLines = 1}) =>
    TextField(
      controller: c,
      keyboardType: type,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white24),
        filled: true,
        fillColor: const Color(0xFF1A1A1A),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: Colors.cyan, width: 1)),
      ),
    );
}