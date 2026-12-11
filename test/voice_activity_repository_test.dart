import 'package:activity_weather/data/voice_activity_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late VoiceActivityRepository repo;

  setUp(() async {
    repo = await VoiceActivityRepository.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });

  tearDown(() => repo.close());

  test('insert แล้วอ่านกลับได้ ล่าสุดก่อน', () async {
    await repo.insert('เดินเล่น');
    await repo.insert('ว่ายน้ำ');
    expect(await repo.latestTitles(), ['ว่ายน้ำ', 'เดินเล่น']);
  });

  test('db ไม่รับชื่อว่าง', () async {
    expect(() => repo.insert(''), throwsA(isA<DatabaseException>()));
  });
}
