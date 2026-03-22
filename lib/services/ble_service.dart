import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/sensor_model.dart';

const kServiceUUID = "12345678-1234-1234-1234-123456789abc";
const kCharUUID    = "abcd1234-ab12-ab12-ab12-abcdef123456";

class BleService {
  BluetoothDevice? _device;
  BluetoothCharacteristic? _char;

  Stream<List<ScanResult>> get scanResults => FlutterBluePlus.scanResults;
  bool get isConnected => _device != null;

  Future<void> startScan() async {
    await Permission.bluetoothScan.request();
    await Permission.bluetoothConnect.request();
    await Permission.location.request();
    await FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 12));
  }

  Future<void> stopScan() => FlutterBluePlus.stopScan();

  Future<bool> connect(BluetoothDevice device, SensorModel model) async {
    try {
      _device = device;
      await device.connect(autoConnect: false);
      model.setConnected(true);

      final services = await device.discoverServices();

      for (final s in services) {
        print('SERVICE: ${s.uuid}');
        for (final c in s.characteristics) {
          print('  CHAR: ${c.uuid}');
        }
      }

      for (final s in services) {
        if (s.uuid.toString().toLowerCase() == kServiceUUID.toLowerCase()) {
          for (final c in s.characteristics) {
            if (c.uuid.toString().toLowerCase() == kCharUUID.toLowerCase()) {
              _char = c;
              await c.setNotifyValue(true);
              c.onValueReceived.listen(
                (bytes) => model.updateFromBLE(bytes));
              print('UUID matched — fully connected!');
              return true;
            }
          }
        }
      }

      print('UUID not matched — navigating anyway');
      return true;

    } catch (e) {
      print('BLE connect error: $e');
      model.setConnected(false);
      return false;
    }
  }

  Future<void> disconnect(SensorModel model) async {
    await _char?.setNotifyValue(false);
    await _device?.disconnect();
    _device = null;
    _char = null;
    model.setConnected(false);
  }
}