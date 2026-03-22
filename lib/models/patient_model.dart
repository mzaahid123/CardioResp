import 'package:shared_preferences/shared_preferences.dart';

class PatientModel {
  String name;
  int age;
  String medicalHistory;
  String emergencyContactName;
  String emergencyContactNumber;

  PatientModel({
    this.name = '',
    this.age = 0,
    this.medicalHistory = '',
    this.emergencyContactName = '',
    this.emergencyContactNumber = '',
  });

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('name', name);
    await p.setInt('age', age);
    await p.setString('medHistory', medicalHistory);
    await p.setString('ecName', emergencyContactName);
    await p.setString('ecNumber', emergencyContactNumber);
  }

  static Future<PatientModel> load() async {
    final p = await SharedPreferences.getInstance();
    return PatientModel(
      name: p.getString('name') ?? '',
      age: p.getInt('age') ?? 0,
      medicalHistory: p.getString('medHistory') ?? '',
      emergencyContactName: p.getString('ecName') ?? '',
      emergencyContactNumber: p.getString('ecNumber') ?? '',
    );
  }

  bool get isSetup => name.isNotEmpty;
}