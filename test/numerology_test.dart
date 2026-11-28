import 'package:flutter_test/flutter_test.dart';
import 'package:more_job_fem/numerology.dart';

void main() {
  group('numerology entertainment calculator', () {
    test('preserves common master numbers', () {
      expect(reduceNumber(29), 11);
      expect(reduceNumber(22), 22);
      expect(reduceNumber(39), 3);
    });

    test('calculates the same name numbers with Vietnamese diacritics', () {
      final accented = calculateNumerology('Đặng Ánh', '2000-01-01');
      final plain = calculateNumerology('Dang Anh', '2000-01-01');
      expect(accented.expression, plain.expression);
      expect(accented.soul, plain.soul);
    });

    test('returns a profile and date-derived numbers', () {
      final result = calculateNumerology('Nguyễn Minh Anh', '2001-12-25');
      expect(result.lifePath, 4);
      expect(result.birthday, 7);
      expect(result.attitude, 1);
      expect(result.profile.title, 'Người kiến tạo');
    });

    final goldenCases = <(
      String name,
      String birthDate,
      int lifePath,
      int birthday,
      int attitude,
      int? expression,
      int? soul,
      String title,
    )>[
      ('Nguyễn Minh Anh', '2001-12-25', 4, 7, 1, 9, 9, 'Người kiến tạo'),
      ('Đặng Ánh', '2000-01-01', 4, 1, 2, 4, 2, 'Người kiến tạo'),
      ('Trần Thị Bích Ngọc', '1999-11-29', 5, 11, 4, 7, 7, 'Người khám phá'),
      ('Lê Văn Đức', '1988-02-29', 3, 11, 4, 1, 9, 'Người kể chuyện'),
      ('Phạm Quỳnh', '2004-07-04', 8, 4, 11, 6, 4, 'Người tạo thành tựu'),
      ('123 !!', '1990-09-09', 1, 9, 9, null, null, 'Người mở đường'),
      ('Hoàng Yến Nhi', '1993-03-11', 9, 11, 5, 3, 3, 'Người truyền cảm hứng'),
    ];

    for (final c in goldenCases) {
      test('matches golden case for ${c.$1} (${c.$2})', () {
        final result = calculateNumerology(c.$1, c.$2);
        expect(result.lifePath, c.$3);
        expect(result.birthday, c.$4);
        expect(result.attitude, c.$5);
        expect(result.expression, c.$6);
        expect(result.soul, c.$7);
        expect(result.profile.title, c.$8);
      });
    }
  });
}
