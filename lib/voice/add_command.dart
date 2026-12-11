import 'package:timmy_rule/timmy_rule.dart';

/// คำสั่ง "เพิ่ม" ที่ Tim รู้จัก: [prefix][verb] {title}[suffix]
/// เช่น "เพิ่ม เดินเล่น", "สร้างเดินเล่น", "ช่วยจดวิ่งตอนเช้าให้หน่อย"
///
/// verb ยาวต้องมาก่อน verb สั้น ไม่งั้น "เพิ่มกิจกรรมเดินเล่น"
/// จะได้ title = "กิจกรรมเดินเล่น" (Tim ใช้ pattern แรกที่ตรง)
const addVerbs = [
  'เพิ่มกิจกรรม',
  'สร้างกิจกรรม',
  'เพิ่มรายการ',
  'เพิ่ม',
  'สร้าง',
  'ใส่',
  'จด',
  'บันทึก',
];
const _prefixes = ['ขอ', 'ช่วย', ''];
const _suffixes = [' ให้หน่อย', ' หน่อย', ''];

List<String> addPatterns() => [
  for (final v in addVerbs)
    for (final p in _prefixes)
      for (final s in _suffixes) '$p$v {title}$s',
];

// Tim ตัดคำลงท้ายเฉพาะท้ายประโยค แต่ช่อง {title} บางครั้งกินคำเหล่านี้ไปด้วย
final _politeTail = RegExp(r'(ครับ|ค่ะ|คะ|นะ|จ้า|จ้ะ|ด้วย|หน่อย|ให้หน่อย|\s)+$');

// ชื่อที่ไม่ใช่ชื่อกิจกรรมจริง เช่น "เพิ่มกิจกรรม" เฉยๆ ได้ title = "กิจกรรม"
const _notATitle = {'กิจกรรม', 'รายการ', 'อะไร', 'อันนี้'};

/// ทำ title ที่ Tim จับได้ให้สะอาด คืน null ถ้าไม่มีชื่อกิจกรรมจริง
///
/// "ว่า" นำหน้า ("จดว่าเดินเล่น") ตัดที่นี่แทนการใส่ใน pattern ของ Tim
/// เพราะ Tim แยก "จดว่า + เดินเล่น" กับ "จด + ว่ายน้ำ" ไม่ออก:
/// ตัดเมื่อตัวถัดไปไม่ใช่ "ย" จึงเก็บ "ว่ายน้ำ" ไว้ได้
String? cleanTitle(String raw) {
  var t = raw.trim().replaceFirst(_politeTail, '').trim();
  if (t.startsWith('ว่า') && !t.startsWith('ว่าย')) {
    t = t.substring('ว่า'.length).trim();
  }
  if (t.isEmpty || _notATitle.contains(t) || t.length > 60) return null;
  return t;
}

/// tool ของ Tim ที่เรียก [save] พร้อมชื่อกิจกรรม
TimTool addActivityTool(Future<void> Function(String title) save) {
  return TimTool(
    'add_activity',
    when: addPatterns(),
    reply: '{result}',
    failed: '{result}',
    run: (args) async {
      final title = cleanTitle(args['title'] ?? '');
      if (title == null) {
        throw 'ชื่อกิจกรรมอะไรครับ ลองพูดเช่น "เพิ่ม เดินเล่น"';
      }
      try {
        await save(title);
      } catch (e) {
        throw 'บันทึกไม่สำเร็จครับ ($e)';
      }
      return 'บันทึก "$title" แล้วครับ';
    },
  );
}
