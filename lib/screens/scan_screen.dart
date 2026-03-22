import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/ble_service.dart';
import '../models/sensor_model.dart';
import 'home_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _ble = BleService();
  bool _scanning = false;
  String? _connecting;
  List<ScanResult> _results = [];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Request all permissions first
    await Permission.bluetoothScan.request();
    await Permission.bluetoothConnect.request();
    await Permission.locationWhenInUse.request();
    await Future.delayed(const Duration(milliseconds: 600));

    // Check if BLE is on
    if (await FlutterBluePlus.adapterState.first !=
        BluetoothAdapterState.on) {
      await FlutterBluePlus.turnOn();
      await Future.delayed(const Duration(seconds: 1));
    }

    _scan();
  }

  void _scan() async {
    if (_scanning) {
      await FlutterBluePlus.stopScan();
      await Future.delayed(const Duration(milliseconds: 300));
    }

    setState(() {
      _scanning = true;
      _results = [];
    });

    // Listen to scan results manually
    FlutterBluePlus.scanResults.listen((results) {
      if (mounted) {
        setState(() => _results = results);
      }
    });

    await FlutterBluePlus.startScan(
      timeout: const Duration(seconds: 15),
      androidUsesFineLocation: true,
    );

    if (mounted) setState(() => _scanning = false);
  }

  @override
  void dispose() {
    FlutterBluePlus.stopScan();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Show ALL devices — not just named ones for debugging
    final allResults = _results;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Connect Device',
          style: TextStyle(
            color: Colors.white, fontWeight: FontWeight.w500)),
        actions: [
          if (_scanning)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.cyan)))
          else
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.cyan),
              onPressed: _scan),
        ],
      ),
      body: Column(children: [
        // Status bar
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 10),
          color: const Color(0xFF111111),
          child: Row(children: [
            Container(
              width: 8, height: 8,
              decoration: BoxDecoration(
                color: _scanning ? Colors.cyan : Colors.white24,
                shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Text(
              _scanning
                ? 'Scanning for BLE devices...'
                : 'Found ${allResults.length} device(s) — tap to connect',
              style: const TextStyle(
                color: Colors.white54, fontSize: 12)),
          ]),
        ),

        Expanded(child: allResults.isEmpty
          ? Center(child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.bluetooth_searching,
                  color: Colors.cyan, size: 52),
                const SizedBox(height: 16),
                Text(
                  _scanning
                    ? 'Scanning...\nMake sure ESP32 is powered on'
                    : 'No devices found\nTap refresh to try again',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white54, height: 1.6)),
                const SizedBox(height: 20),
                if (!_scanning) ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.cyan,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
                  onPressed: _scan,
                  icon: const Icon(Icons.refresh,
                    color: Colors.black),
                  label: const Text('Scan again',
                    style: TextStyle(color: Colors.black))),
              ],
            ))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: allResults.length,
              separatorBuilder: (_, __) =>
                const SizedBox(height: 8),
              itemBuilder: (ctx, i) {
                final r = allResults[i];
                final name = r.device.platformName.isEmpty
                  ? 'Unknown (${r.device.remoteId.str.substring(0, 8)})'
                  : r.device.platformName;
                final isBioMonitor = name
                  .toLowerCase().contains('bio') ||
                  name.toLowerCase().contains('monitor') ||
                  name.toLowerCase().contains('esp');
                final isConnecting =
                  _connecting == r.device.remoteId.str;

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isBioMonitor
                      ? Colors.cyan.withOpacity(0.06)
                      : const Color(0xFF1A1A1A),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isBioMonitor
                        ? Colors.cyan.withOpacity(0.4)
                        : Colors.white12)),
                  child: Row(children: [
                    Icon(
                      isBioMonitor
                        ? Icons.developer_board
                        : Icons.bluetooth,
                      color: isBioMonitor
                        ? Colors.cyan : Colors.white38,
                      size: 26),
                    const SizedBox(width: 12),
                    Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Text(name,
                            style: TextStyle(
                              color: isBioMonitor
                                ? Colors.cyan : Colors.white,
                              fontWeight: FontWeight.w500)),
                          if (isBioMonitor) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.cyan.withOpacity(0.15),
                                borderRadius:
                                  BorderRadius.circular(6)),
                              child: const Text('BioMonitor',
                                style: TextStyle(
                                  color: Colors.cyan,
                                  fontSize: 10))),
                          ]
                        ]),
                        Text(r.device.remoteId.str,
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 11)),
                        Text('Signal: ${r.rssi} dBm',
                          style: TextStyle(
                            color: r.rssi > -70
                              ? Colors.green : Colors.orange,
                            fontSize: 11)),
                      ])),
                    if (isConnecting)
                      const SizedBox(width: 22, height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.cyan))
                    else
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isBioMonitor
                            ? Colors.cyan
                            : const Color(0xFF2A2A2A),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                              BorderRadius.circular(8))),
                        onPressed: () async {
                          setState(() =>
                            _connecting = r.device.remoteId.str);
                          await _ble.stopScan();
                          final model = context.read<SensorModel>();
                          final ok = await _ble.connect(
                            r.device, model);
                          if (ok && mounted) {
                            Navigator.pushReplacement(context,
                              MaterialPageRoute(builder: (_) =>
                                HomeScreen(ble: _ble)));
                          } else if (mounted) {
                            setState(() => _connecting = null);
                            ScaffoldMessenger.of(context)
                              .showSnackBar(const SnackBar(
                                content: Text('Connection failed')));
                          }
                        },
                        child: Text('Connect',
                          style: TextStyle(
                            color: isBioMonitor
                              ? Colors.black : Colors.white54,
                            fontSize: 13)),
                      ),
                  ]),
                );
              },
            )),
      ]),
    );
  }
}