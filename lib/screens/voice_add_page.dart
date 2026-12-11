import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:timmy_rule/timmy_rule.dart';

import '../data/voice_activity_repository.dart';
import '../voice/add_command.dart';

/// POC: พูด "เพิ่ม เดินเล่น" -> เสียงเป็นข้อความ -> Tim เข้าใจคำสั่ง -> insert ลง SQLite ในเครื่อง
/// ต้องเรียก RustLib.init() ก่อนเปิดหน้านี้ (ดู lib/voice_poc.dart)
class VoiceAddPage extends StatefulWidget {
  const VoiceAddPage({super.key, required this.repository});

  final VoiceActivityRepository repository;

  @override
  State<VoiceAddPage> createState() => _VoiceAddPageState();
}

class _VoiceAddPageState extends State<VoiceAddPage> {
  late final _repo = widget.repository;
  late final _agent = TimAgent(tools: [addActivityTool(_repo.insert)]);
  final _speech = SpeechToText();
  final _input = TextEditingController();

  bool _speechReady = false;
  bool _listening = false;
  bool _busy = false;
  String _heard = '';
  String _reply = 'กดค้างที่ไมค์แล้วพูด เช่น "เพิ่ม เดินเล่น" แล้วปล่อย';
  List<String> _titles = [];
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _refresh();
  }

  Future<void> _initSpeech() async {
    final ok = await _speech.initialize(
      onStatus: (s) {
        if (s == SpeechToText.doneStatus ||
            s == SpeechToText.notListeningStatus) {
          if (mounted) setState(() => _listening = false);
        }
      },
      onError: (e) {
        if (mounted) setState(() => _reply = 'ฟังไม่สำเร็จ: ${e.errorMsg}');
      },
    );
    if (mounted) setState(() => _speechReady = ok);
  }

  Future<void> _refresh() async {
    try {
      final titles = await _repo.latestTitles();
      if (mounted) {
        setState(() {
          _titles = titles;
          _loadError = null;
        });
      }
    } catch (e) {
      // แยกจาก _reply ไม่ให้ทับคำตอบของ Tim
      if (mounted) setState(() => _loadError = 'โหลดรายการไม่ได้: $e');
    }
  }

  bool get _micEnabled => _speechReady && !_busy;

  /// เริ่มฟัง (กดค้าง หรือแตะครั้งแรก)
  Future<void> _startListening() async {
    if (!_micEnabled || _listening) return;
    setState(() {
      _listening = true;
      _heard = '';
    });
    await _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: 'th_TH',
        // ตอนกดค้างไว้ อย่าหยุดฟังเองเพียงเพราะเงียบไปครู่หนึ่ง
        pauseFor: const Duration(seconds: 10),
        listenFor: const Duration(seconds: 30),
      ),
      onResult: (r) {
        setState(() => _heard = r.recognizedWords);
        if (r.finalResult) _send(r.recognizedWords);
      },
    );
  }

  /// หยุดฟัง (ปล่อยนิ้ว หรือแตะครั้งที่สอง) แล้วเครื่องจะส่งผลสุดท้ายมาที่ onResult
  Future<void> _stopListening() async {
    if (_listening) await _speech.stop();
  }

  // กดค้างนานกว่านี้ = push-to-talk (ปล่อยแล้วหยุด) / สั้นกว่า = แตะสลับเปิดปิด
  static const _holdThreshold = Duration(milliseconds: 400);
  DateTime? _pressedAt;
  bool _wasListeningOnPress = false;

  void _pressDown() {
    if (!_micEnabled) return;
    _pressedAt = DateTime.now();
    _wasListeningOnPress = _listening;
    if (!_listening) _startListening();
  }

  void _pressUp() {
    final pressedAt = _pressedAt;
    _pressedAt = null;
    if (pressedAt == null) return;
    final held = DateTime.now().difference(pressedAt) >= _holdThreshold;
    // กดค้างแล้วปล่อย หรือแตะตอนที่กำลังฟังอยู่ -> หยุดฟังและส่ง
    if (held || _wasListeningOnPress) _stopListening();
  }

  /// ส่งข้อความ (จากเสียงหรือพิมพ์) ให้ Tim ตัดสิน; Tim เรียก insert เองถ้าเป็นคำสั่งเพิ่ม
  Future<void> _send(String text) async {
    text = text.trim();
    if (text.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _heard = text;
    });
    final reply = await _agent.chat(text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _reply = reply;
    });
    await _refresh();
  }

  @override
  void dispose() {
    _speech.cancel();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('เพิ่มกิจกรรมด้วยเสียง')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('ได้ยิน: ${_heard.isEmpty ? '-' : _heard}'),
            const SizedBox(height: 8),
            Text(
              'Tim: $_reply',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            // พิมพ์แทนพูดได้ (emulator มักไม่มีไมค์)
            TextField(
              controller: _input,
              enabled: !_busy,
              decoration: const InputDecoration(
                labelText: 'หรือพิมพ์คำสั่ง',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (t) {
                _input.clear();
                _send(t);
              },
            ),
            const SizedBox(height: 16),
            const Text('รายการของฉัน (SQLite ในเครื่อง)'),
            const Divider(),
            if (_loadError != null)
              Text(
                _loadError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            Expanded(
              child: ListView(
                children: [for (final t in _titles) ListTile(title: Text(t))],
              ),
            ),
          ],
        ),
      ),
      // กดค้างเพื่อพูด ปล่อยเพื่อส่ง / แตะสั้นๆ = เริ่ม แตะอีกครั้ง = หยุด
      // ใช้ Listener (pointer ดิบ) เพราะ GestureDetector ครอบ FAB แพ้ gesture ของ FAB เอง
      floatingActionButton: Listener(
        onPointerDown: (_) => _pressDown(),
        onPointerUp: (_) => _pressUp(),
        onPointerCancel: (_) => _pressUp(),
        child: FloatingActionButton.large(
          onPressed: _micEnabled ? () {} : null,
          tooltip: _speechReady
              ? 'กดค้างแล้วพูด ปล่อยเพื่อส่ง'
              : 'เครื่องนี้ใช้เสียงไม่ได้',
          backgroundColor: _listening ? Colors.red.shade100 : null,
          child: Icon(_listening ? Icons.graphic_eq : Icons.mic),
        ),
      ),
    );
  }
}
