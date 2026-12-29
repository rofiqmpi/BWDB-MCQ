import 'package:bwdb_mcq/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DayData parses the published JSON shape', () {
    final DayData day = DayData.fromJson(<String, dynamic>{
      'day': 1,
      'date': '২৯ ডিসেম্বর ২০২৬',
      'questions': <Map<String, dynamic>>[
        <String, dynamic>{
          's': 'বাংলা',
          'q': 'প্রশ্ন?',
          'o': <String>['ক', 'খ', 'গ', 'ঘ'],
          'a': 1,
          'e': 'ব্যাখ্যা।',
        },
      ],
    });
    expect(day.day, 1);
    expect(day.questions.single.answer, 1);
    expect(day.toJson()['day'], 1);
  });

  test('bn converts digits to Bengali', () {
    expect(bn(20), '২০');
    expect(bn('05:09'), '০৫:০৯');
  });
}
