// การจับคำสั่งของ Tim เองทดสอบด้วย Rust core แล้ว (ต้องใช้ native lib จึงรันใน flutter test ไม่ได้)
// ที่นี่ทดสอบส่วนที่เป็น Dart: ลำดับ pattern และการทำ title ให้สะอาด
import 'package:activity_weather/voice/add_command.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('cleanTitle', () {
    test('ตัดคำลงท้ายที่ติดมากับชื่อ', () {
      expect(cleanTitle('เดินเล่นครับ'), 'เดินเล่น');
      expect(cleanTitle('เดินเล่นให้หน่อยนะคะ'), 'เดินเล่น');
      expect(cleanTitle(' วิ่งตอนเช้า '), 'วิ่งตอนเช้า');
    });

    test('ตัด "ว่า" นำหน้า แต่เก็บ "ว่ายน้ำ"', () {
      expect(cleanTitle('ว่าเดินเล่น'), 'เดินเล่น');
      expect(cleanTitle('ว่า เดินเล่น'), 'เดินเล่น');
      expect(cleanTitle('ว่ายน้ำ'), 'ว่ายน้ำ');
    });

    test('ไม่มีชื่อกิจกรรมจริง -> null', () {
      expect(cleanTitle(''), isNull);
      expect(cleanTitle('ครับ'), isNull);
      expect(cleanTitle('กิจกรรม'), isNull);
      expect(cleanTitle('ก' * 61), isNull);
    });
  });

  test('verb ยาวมาก่อน verb สั้นที่เป็นคำขึ้นต้นของมัน', () {
    final patterns = addPatterns();
    int first(String verb) => patterns.indexOf('$verb {title}');
    expect(first('เพิ่มกิจกรรม'), lessThan(first('เพิ่ม')));
    expect(first('สร้างกิจกรรม'), lessThan(first('สร้าง')));
    expect(first('เพิ่มรายการ'), lessThan(first('เพิ่ม')));
  });
}
