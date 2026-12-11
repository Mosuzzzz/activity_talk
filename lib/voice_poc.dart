// POC เพิ่มกิจกรรมด้วยเสียง แยกจากแอปหลัก (lib/main.dart)
// เก็บลง SQLite ในเครื่อง ไม่ใช้ Supabase
//
// flutter run -t lib/voice_poc.dart
import 'package:flutter/material.dart';
import 'package:timmy_rule/timmy_rule.dart';

import 'data/voice_activity_repository.dart';
import 'screens/voice_add_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RustLib.init();
  final repo = await VoiceActivityRepository.open();
  runApp(
    MaterialApp(title: 'Voice POC', home: VoiceAddPage(repository: repo)),
  );
}
