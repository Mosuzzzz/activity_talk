import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// เก็บกิจกรรมของ POC เสียงใน SQLite บนเครื่อง (ไม่ใช้ Supabase / ไม่ต้องเข้าสู่ระบบ)
class VoiceActivityRepository {
  VoiceActivityRepository(this._db);

  final Database _db;

  static const _schema = '''
    CREATE TABLE voice_activities (
      id         INTEGER PRIMARY KEY AUTOINCREMENT,
      title      TEXT NOT NULL CHECK (length(title) BETWEEN 1 AND 60),
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    )
  ''';

  /// เปิด (หรือสร้าง) ไฟล์ db ของแอป
  static Future<VoiceActivityRepository> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final f = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await f.getDatabasesPath(), 'voice_poc.db');
    final db = await f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) => db.execute(_schema),
      ),
    );
    return VoiceActivityRepository(db);
  }

  Future<void> insert(String title) =>
      _db.insert('voice_activities', {'title': title});

  /// รายการล่าสุดก่อน
  Future<List<String>> latestTitles({int limit = 20}) async {
    final rows = await _db.query(
      'voice_activities',
      columns: ['title'],
      orderBy: 'id DESC',
      limit: limit,
    );
    return [for (final r in rows) r['title'] as String];
  }

  Future<void> close() => _db.close();
}
