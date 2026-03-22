import 'package:flutter/material.dart';
import '../models/patient_model.dart';

class AccountSettingsScreen extends StatefulWidget {
  final PatientModel patient;
  const AccountSettingsScreen({super.key, required this.patient});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  late TextEditingController _name;
  late TextEditingController _age;
  late TextEditingController _history;
  late TextEditingController _ecName;
  late TextEditingController _ecNum;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.patient.name);
    _age = TextEditingController(text: widget.patient.age.toString());
    _history = TextEditingController(text: widget.patient.medicalHistory);
    _ecName = TextEditingController(text: widget.patient.emergencyContactName);
    _ecNum = TextEditingController(text: widget.patient.emergencyContactNumber);
  }

  @override
  void dispose() {
    _name.dispose();
    _age.dispose();
    _history.dispose();
    _ecName.dispose();
    _ecNum.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.isEmpty || _age.text.isEmpty || _ecNum.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill name, age and emergency number')));
      return;
    }
    
    widget.patient.name = _name.text.trim();
    widget.patient.age = int.tryParse(_age.text) ?? 0;
    widget.patient.medicalHistory = _history.text.trim();
    widget.patient.emergencyContactName = _ecName.text.trim();
    widget.patient.emergencyContactNumber = _ecNum.text.trim();
    
    await widget.patient.save();
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account settings saved successfully!'), backgroundColor: Colors.green)
      );
      // Trigger a rebuild in case other tabs rely on updated patient info
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Account Settings',
              style: TextStyle(
                color: Colors.cyan,
                fontSize: 24,
                fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            _label('Your Name'),
            _field(_name, 'e.g. Murali'),
            _label('Age'),
            _field(_age, 'e.g. 21', type: TextInputType.number),
            _label('Medical History / Conditions'),
            _field(_history, 'e.g. Asthma, diabetes... or none', maxLines: 3),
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
            _field(_ecNum, '+91 xxxxxxxxxx', type: TextInputType.phone),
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
                child: const Text('Update Settings',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 16)),
              )),
          ],
        ),
      ),
    );
  }

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 6, top: 16),
    child: Text(t, style: const TextStyle(color: Colors.white70, fontSize: 13)));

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
