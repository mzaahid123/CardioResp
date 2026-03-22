import 'package:flutter/material.dart';
import '../services/reminder_service.dart';

class MedicineReminderScreen extends StatefulWidget {
  const MedicineReminderScreen({super.key});

  @override
  State<MedicineReminderScreen> createState() =>
      _MedicineReminderScreenState();
}

class _MedicineReminderScreenState
    extends State<MedicineReminderScreen> {

  @override
  void initState() {
    super.initState();
    ReminderService.load().then((_) => setState(() {}));
  }

  void _addMedicine() {
    final nameCtrl = TextEditingController();
    final doseCtrl = TextEditingController();
    final List<TimeOfDay> selectedTimes = [
      const TimeOfDay(hour: 8, minute: 0)
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111111),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModal) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Add Medicine',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _inputField(nameCtrl, 'Medicine Name', 'e.g. Metformin'),
                  const SizedBox(height: 10),
                  _inputField(doseCtrl, 'Dose', 'e.g. 500mg'),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Reminder times',
                        style: TextStyle(color: Colors.white70),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          final t = await showTimePicker(
                            context: ctx,
                            initialTime: TimeOfDay.now(),
                          );
                          if (t != null) {
                            setModal(() => selectedTimes.add(t));
                          }
                        },
                        icon: const Icon(Icons.add, color: Colors.cyan),
                        label: const Text(
                          'Add time',
                          style: TextStyle(color: Colors.cyan),
                        ),
                      ),
                    ],
                  ),
                  ...selectedTimes.asMap().entries.map((e) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.alarm, color: Colors.cyan),
                      title: Text(
                        e.value.format(ctx),
                        style: const TextStyle(color: Colors.white),
                      ),
                      trailing: e.key > 0
                          ? IconButton(
                              icon: const Icon(
                                Icons.close,
                                color: Colors.red,
                                size: 18,
                              ),
                              onPressed: () {
                                setModal(() => selectedTimes.removeAt(e.key));
                              },
                            )
                          : null,
                    );
                  }),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.cyan,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        if (nameCtrl.text.isEmpty) return;
                        final List<String> timeStrings = [];
                        for (final t in selectedTimes) {
                          final h = t.hour.toString().padLeft(2, '0');
                          final mn = t.minute.toString().padLeft(2, '0');
                          timeStrings.add('$h:$mn');
                        }
                        final med = Medicine(
                          id: DateTime.now()
                              .millisecondsSinceEpoch
                              .toString(),
                          name: nameCtrl.text.trim(),
                          dose: doseCtrl.text.trim().isEmpty
                              ? 'As prescribed'
                              : doseCtrl.text.trim(),
                          times: timeStrings,
                        );
                        await ReminderService.addMedicine(med);
                        if (mounted) {
                          setState(() {});
                          Navigator.pop(ctx);
                        }
                      },
                      child: const Text(
                        'Save Medicine',
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _inputField(
    TextEditingController c,
    String label,
    String hint,
  ) {
    return TextField(
      controller: c,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Colors.white54),
        hintStyle: const TextStyle(color: Colors.white24),
        filled: true,
        fillColor: const Color(0xFF1A1A1A),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.cyan),
        ),
      ),
    );
  }

  Widget _buildMedicineTile(Medicine m) {
    return Dismissible(
      key: Key(m.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.red),
      ),
      onDismissed: (_) async {
        await ReminderService.removeMedicine(m.id);
        setState(() {});
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: m.enabled
                ? Colors.cyan.withValues(alpha: 0.3)
                : Colors.white12,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.cyan.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.cyan.withValues(alpha: 0.3),
                ),
              ),
              child: const Icon(
                Icons.medication,
                color: Colors.cyan,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    m.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    m.dose,
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    children: m.times.map((t) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.cyan.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.cyan.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.alarm,
                              color: Colors.cyan,
                              size: 11,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              t,
                              style: const TextStyle(
                                color: Colors.cyan,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            Switch(
              value: m.enabled,
              thumbColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.cyan;
                }
                return Colors.white;
              }),
              trackColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.cyan.withValues(alpha: 0.4);
                }
                return Colors.white24;
              }),
              onChanged: (val) async {
                setState(() => m.enabled = val);
                await ReminderService.save();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meds = ReminderService.medicines;
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                const Text(
                  'Medicine Reminders',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _addMedicine,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.cyan.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.cyan.withValues(alpha: 0.3),
                      ),
                    ),
                    child: const Icon(
                      Icons.add,
                      color: Colors.cyan,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (meds.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.medication_outlined,
                      color: Colors.white24,
                      size: 52,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No medicines added yet',
                      style: TextStyle(color: Colors.white38),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _addMedicine,
                      child: const Text(
                        'Add your first medicine',
                        style: TextStyle(color: Colors.cyan),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: meds.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (ctx, i) => _buildMedicineTile(meds[i]),
              ),
            ),
        ],
      ),
    );
  }
}