import 'package:aljoodi/screens/share_reminder_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ics uses UTC time, escapes text and has an alarm', () {
    final ics = buildIcs(
      title: 'تذكير بصلاة الفجر',
      description: 'الساعة 4:52, بغداد; اليوم',
      start: DateTime.utc(2026, 12, 16, 1, 52),
    );
    expect(ics, contains('DTSTART:20261216T015200Z'));
    expect(ics, contains('DTEND:20261216T020700Z'));
    expect(ics, contains(r'4:52\, بغداد\; اليوم'));
    expect(ics, contains('BEGIN:VALARM'));
    expect(ics.split('\r\n').first, 'BEGIN:VCALENDAR');
  });
}
