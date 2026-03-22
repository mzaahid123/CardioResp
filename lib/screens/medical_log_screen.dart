import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:intl/intl.dart';

// ── Data model ──────────────────────────────────────────────
class LogItem {
  String id;
  String title;
  String? subtitle;
  bool checked;
  bool isDefault;

  LogItem({
    required this.id,
    required this.title,
    this.subtitle,
    this.checked = false,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'subtitle': subtitle,
    'checked': checked, 'isDefault': isDefault,
  };

  factory LogItem.fromJson(Map<String, dynamic> j) => LogItem(
    id: j['id'], title: j['title'], subtitle: j['subtitle'],
    checked: j['checked'] ?? false, isDefault: j['isDefault'] ?? false,
  );
}

// ── Default items ───────────────────────────────────────────
List<LogItem> _defaultDaily() => [
  LogItem(id:'d1', title:'Morning medication',     subtitle:'Take prescribed medicines after breakfast', isDefault: true),
  LogItem(id:'d2', title:'Evening medication',     subtitle:'Take prescribed medicines after dinner',   isDefault: true),
  LogItem(id:'d3', title:'Water intake',           subtitle:'Drink at least 8 glasses today',           isDefault: true),
  LogItem(id:'d4', title:'Morning walk',           subtitle:'At least 20–30 minutes outdoors',          isDefault: true),
  LogItem(id:'d5', title:'Blood pressure reading', subtitle:'Log your BP in the app',                   isDefault: true),
  LogItem(id:'d6', title:'Temperature check',      subtitle:'Check and note your temperature',          isDefault: true),
];

List<LogItem> _defaultWeekly() => [
  LogItem(id:'w1', title:'Doctor checkup',          subtitle:'Scheduled or walk-in consultation',         isDefault: true),
  LogItem(id:'w2', title:'Exercise session',        subtitle:'Gym, yoga, cycling or any workout',         isDefault: true),
  LogItem(id:'w3', title:'Medication refill check', subtitle:'Ensure enough stock for next week',         isDefault: true),
  LogItem(id:'w4', title:'Weight measurement',      subtitle:'Log your weight and track changes',         isDefault: true),
];

List<LogItem> _defaultMonthly() => [
  LogItem(id:'m1', title:'Specialist appointment',  subtitle:'Cardiologist / physician visit',            isDefault: true),
  LogItem(id:'m2', title:'Lab tests',               subtitle:'Blood work, ECG, or any prescribed tests',  isDefault: true),
  LogItem(id:'m3', title:'Review medications',      subtitle:'Discuss prescription changes with doctor',  isDefault: true),
  LogItem(id:'m4', title:'Health summary export',   subtitle:'Save monthly sensor data report',           isDefault: true),
];

// ── Main screen ─────────────────────────────────────────────
class MedicalLogScreen extends StatefulWidget {
  const MedicalLogScreen({super.key});
  @override
  State<MedicalLogScreen> createState() => _MedicalLogScreenState();
}

class _MedicalLogScreenState extends State<MedicalLogScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  List<LogItem> _daily   = [];
  List<LogItem> _weekly  = [];
  List<LogItem> _monthly = [];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _load();
  }

  // ── Storage keys ──────────────────────────────────────────
  String _dayKey()   => 'log_daily_${DateFormat('yyyy-MM-dd').format(DateTime.now())}';
  String _weekKey()  => 'log_weekly_${DateFormat('yyyy-ww').format(DateTime.now())}';
  String _monthKey() => 'log_monthly_${DateFormat('yyyy-MM').format(DateTime.now())}';

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();

    setState(() {
      _daily   = _loadList(p, _dayKey(),   _defaultDaily());
      _weekly  = _loadList(p, _weekKey(),  _defaultWeekly());
      _monthly = _loadList(p, _monthKey(), _defaultMonthly());
    });
  }

  List<LogItem> _loadList(SharedPreferences p,
      String key, List<LogItem> defaults) {
    final raw = p.getString(key);
    if (raw == null) return defaults;
    try {
      final List decoded = jsonDecode(raw);
      return decoded.map((e) => LogItem.fromJson(e)).toList();
    } catch (_) {
      return defaults;
    }
  }

  Future<void> _save(String key, List<LogItem> items) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(key, jsonEncode(items.map((e) => e.toJson()).toList()));
  }

  void _toggle(List<LogItem> list, String key, int idx) {
    setState(() => list[idx].checked = !list[idx].checked);
    _save(key, list);
  }

  void _delete(List<LogItem> list, String key, int idx) {
    setState(() => list.removeAt(idx));
    _save(key, list);
  }

  void _addItem(List<LogItem> list, String key) {
    final titleCtrl    = TextEditingController();
    final subtitleCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111111),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 20, right: 20, top: 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Text('Add new item',
            style: TextStyle(color: Colors.white,
              fontSize: 16, fontWeight: FontWeight.w500)),
          const SizedBox(height: 16),
          _inputField(titleCtrl,    'Title',    'e.g. Take vitamin D'),
          const SizedBox(height: 10),
          _inputField(subtitleCtrl, 'Note (optional)', 'e.g. With breakfast'),
          const SizedBox(height: 16),
          SizedBox(width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.cyan,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12))),
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                setState(() {
                  list.add(LogItem(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    title: titleCtrl.text.trim(),
                    subtitle: subtitleCtrl.text.trim().isEmpty
                      ? null : subtitleCtrl.text.trim(),
                  ));
                });
                _save(key, list);
                Navigator.pop(ctx);
              },
              child: const Text('Add',
                style: TextStyle(color: Colors.black,
                  fontWeight: FontWeight.bold)),
            )),
          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  Widget _inputField(TextEditingController c, String label, String hint) =>
    TextField(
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
          borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.cyan, width: 1)),
      ),
    );

  // ── Progress ring ─────────────────────────────────────────
  Widget _progressRing(List<LogItem> items, Color color) {
    final total   = items.length;
    final done    = items.where((e) => e.checked).length;
    final percent = total == 0 ? 0.0 : done / total;

    return SizedBox(width: 52, height: 52,
      child: Stack(alignment: Alignment.center, children: [
        CircularProgressIndicator(
          value: percent,
          strokeWidth: 4,
          backgroundColor: color.withOpacity(0.15),
          valueColor: AlwaysStoppedAnimation(color)),
        Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$done/$total',
            style: TextStyle(color: color,
              fontSize: 11, fontWeight: FontWeight.bold)),
        ]),
      ]),
    );
  }

  // ── Checklist tile ────────────────────────────────────────
  Widget _tile(LogItem item, List<LogItem> list,
      String key, int idx, Color color) {
    return Dismissible(
      key: Key(item.id),
      direction: item.isDefault
        ? DismissDirection.none
        : DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12)),
        child: const Icon(Icons.delete_outline,
          color: Colors.red, size: 22)),
      onDismissed: (_) => _delete(list, key, idx),
      child: GestureDetector(
        onTap: () => _toggle(list, key, idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: item.checked
              ? color.withOpacity(0.08)
              : const Color(0xFF111111),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: item.checked
                ? color.withOpacity(0.4)
                : Colors.white12)),
          child: Row(children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 22, height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: item.checked
                  ? color : Colors.transparent,
                border: Border.all(
                  color: item.checked ? color : Colors.white30,
                  width: 1.5)),
              child: item.checked
                ? const Icon(Icons.check,
                    color: Colors.black, size: 14)
                : null),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title,
                  style: TextStyle(
                    color: item.checked
                      ? Colors.white54 : Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    decoration: item.checked
                      ? TextDecoration.lineThrough
                      : null,
                    decorationColor: Colors.white54)),
                if (item.subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(item.subtitle!,
                    style: TextStyle(
                      color: item.checked
                        ? Colors.white24 : Colors.white38,
                      fontSize: 12)),
                ],
              ])),
            if (!item.isDefault)
              const Icon(Icons.drag_handle,
                color: Colors.white12, size: 18),
          ]),
        ),
      ),
    );
  }

  // ── Tab content ───────────────────────────────────────────
  Widget _tabContent(List<LogItem> items, String key,
      Color color, String period, String resetNote) {
    final done  = items.where((e) => e.checked).length;
    final total = items.length;

    return Column(children: [
      // Header card
      Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0D0D0D),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.25))),
        child: Row(children: [
          _progressRing(items, color),
          const SizedBox(width: 16),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$done of $total completed',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 15)),
              const SizedBox(height: 4),
              Text(resetNote,
                style: const TextStyle(
                  color: Colors.white38, fontSize: 12)),
            ])),
          if (done == total && total > 0)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: color.withOpacity(0.4))),
              child: Text('All done!',
                style: TextStyle(
                  color: color, fontSize: 11,
                  fontWeight: FontWeight.bold))),
        ]),
      ),

      // List
      Expanded(child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 80),
        itemCount: items.length,
        itemBuilder: (ctx, i) =>
          _tile(items[i], items, key, i, color),
      )),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(child: Column(children: [
      // Title row
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: Row(children: [
          const Text('Medical Log',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold)),
          const Spacer(),
          // Add button
          GestureDetector(
            onTap: () {
              final idx   = _tabs.index;
              final list  = [_daily, _weekly, _monthly][idx];
              final key   = [_dayKey(), _weekKey(), _monthKey()][idx];
              _addItem(list, key);
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.cyan.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.cyan.withOpacity(0.3))),
              child: const Icon(Icons.add,
                color: Colors.cyan, size: 20)),
          ),
        ]),
      ),

      const SizedBox(height: 12),

      // Tab bar
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF111111),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12)),
        child: TabBar(
          controller: _tabs,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: Colors.cyan.withOpacity(0.18),
            border: Border.all(
              color: Colors.cyan.withOpacity(0.5))),
          dividerColor: Colors.transparent,
          labelColor: Colors.cyan,
          unselectedLabelColor: Colors.white38,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold, fontSize: 13),
          tabs: [
            Tab(child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.today_outlined, size: 15),
                const SizedBox(width: 5),
                const Text('Daily'),
                const SizedBox(width: 5),
                _miniCount(_daily, Colors.cyan),
              ])),
            Tab(child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.date_range_outlined, size: 15),
                const SizedBox(width: 5),
                const Text('Weekly'),
                const SizedBox(width: 5),
                _miniCount(_weekly, Colors.purple),
              ])),
            Tab(child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.calendar_month_outlined, size: 15),
                const SizedBox(width: 5),
                const Text('Monthly'),
                const SizedBox(width: 5),
                _miniCount(_monthly, Colors.orange),
              ])),
          ],
        ),
      ),

      const SizedBox(height: 4),

      // Tab views
      Expanded(child: TabBarView(
        controller: _tabs,
        children: [
          _tabContent(_daily,   _dayKey(),
            Colors.cyan,   'Daily',
            'Resets every midnight'),
          _tabContent(_weekly,  _weekKey(),
            Colors.purple, 'Weekly',
            'Resets every Monday'),
          _tabContent(_monthly, _monthKey(),
            Colors.orange, 'Monthly',
            'Resets on 1st of each month'),
        ],
      )),
    ]));
  }

  Widget _miniCount(List<LogItem> items, Color color) {
    final done  = items.where((e) => e.checked).length;
    final total = items.length;
    if (done == 0) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8)),
      child: Text('$done/$total',
        style: TextStyle(
          color: color, fontSize: 9,
          fontWeight: FontWeight.bold)));
  }
}