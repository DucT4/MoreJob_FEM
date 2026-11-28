class NumerologyProfile {
  const NumerologyProfile({
    required this.title,
    required this.tagline,
    required this.strengths,
    required this.reminders,
  });

  final String title;
  final String tagline;
  final List<String> strengths;
  final List<String> reminders;
}

class NumerologyResult {
  const NumerologyResult({
    required this.lifePath,
    required this.birthday,
    required this.attitude,
    required this.expression,
    required this.soul,
    required this.profile,
  });

  final int lifePath;
  final int birthday;
  final int attitude;
  final int? expression;
  final int? soul;
  final NumerologyProfile profile;
}

const Set<int> _masterNumbers = {11, 22, 33};
const Set<String> _vowels = {'A', 'E', 'I', 'O', 'U'};

const Map<int, NumerologyProfile> numerologyProfiles = {
  1: NumerologyProfile(
    title: 'Người mở đường',
    tagline: 'Thích bắt đầu, tự chủ và biến ý tưởng thành hành động.',
    strengths: ['Chủ động', 'Quyết đoán', 'Có tinh thần tiên phong'],
    reminders: ['Lắng nghe thêm', 'Đừng ôm việc một mình'],
  ),
  2: NumerologyProfile(
    title: 'Người kết nối',
    tagline: 'Tinh tế với cảm xúc và giỏi tạo sự đồng thuận.',
    strengths: ['Hợp tác', 'Kiên nhẫn', 'Lắng nghe'],
    reminders: ['Nói rõ nhu cầu', 'Tránh do dự quá lâu'],
  ),
  3: NumerologyProfile(
    title: 'Người kể chuyện',
    tagline: 'Tỏa sáng khi được sáng tạo, biểu đạt và lan tỏa năng lượng.',
    strengths: ['Sáng tạo', 'Giao tiếp', 'Lạc quan'],
    reminders: ['Giữ kỷ luật', 'Hoàn thành điều đã bắt đầu'],
  ),
  4: NumerologyProfile(
    title: 'Người kiến tạo',
    tagline: 'Tin vào nền tảng vững, quy trình rõ và kết quả bền lâu.',
    strengths: ['Kỷ luật', 'Thực tế', 'Đáng tin cậy'],
    reminders: ['Linh hoạt hơn', 'Cho phép mình thử cái mới'],
  ),
  5: NumerologyProfile(
    title: 'Người khám phá',
    tagline: 'Học nhanh qua trải nghiệm, thay đổi và những điều mới mẻ.',
    strengths: ['Thích nghi', 'Tò mò', 'Đa năng'],
    reminders: ['Chọn trọng tâm', 'Đừng đổi hướng quá sớm'],
  ),
  6: NumerologyProfile(
    title: 'Người vun đắp',
    tagline: 'Quan tâm chất lượng, trách nhiệm và cảm giác thuộc về.',
    strengths: ['Trách nhiệm', 'Ấm áp', 'Có gu thẩm mỹ'],
    reminders: ['Đặt ranh giới', 'Không cần hoàn hảo'],
  ),
  7: NumerologyProfile(
    title: 'Người đào sâu',
    tagline: 'Thích quan sát, phân tích và tìm ý nghĩa phía sau vấn đề.',
    strengths: ['Phân tích', 'Độc lập', 'Tập trung sâu'],
    reminders: ['Chia sẻ suy nghĩ', 'Đừng phân tích quá mức'],
  ),
  8: NumerologyProfile(
    title: 'Người tạo thành tựu',
    tagline: 'Có động lực tổ chức nguồn lực và đưa mục tiêu về đích.',
    strengths: ['Quản lý', 'Tham vọng', 'Nhạy với kết quả'],
    reminders: ['Cân bằng nhịp sống', 'Đo thành công bằng nhiều cách'],
  ),
  9: NumerologyProfile(
    title: 'Người truyền cảm hứng',
    tagline: 'Nhìn bức tranh lớn và muốn tạo điều có ích cho người khác.',
    strengths: ['Nhân văn', 'Bao quát', 'Truyền cảm hứng'],
    reminders: ['Giữ giới hạn', 'Biến lý tưởng thành bước nhỏ'],
  ),
  11: NumerologyProfile(
    title: 'Trực giác truyền cảm hứng',
    tagline: 'Nhạy cảm với ý tưởng, con người và những khả năng mới.',
    strengths: ['Trực giác', 'Sáng tạo', 'Khơi gợi cảm hứng'],
    reminders: ['Giữ mình thực tế', 'Quản lý áp lực'],
  ),
  22: NumerologyProfile(
    title: 'Kiến trúc sư tầm nhìn',
    tagline: 'Kết hợp tham vọng lớn với khả năng xây dựng thực tế.',
    strengths: ['Tầm nhìn', 'Tổ chức', 'Tạo hệ thống'],
    reminders: ['Chia mục tiêu nhỏ', 'Không tự gây áp lực quá mức'],
  ),
  33: NumerologyProfile(
    title: 'Người nâng đỡ',
    tagline: 'Mang năng lượng chăm sóc, sáng tạo và phụng sự cộng đồng.',
    strengths: ['Đồng cảm', 'Dẫn dắt bằng giá trị', 'Chữa lành qua sáng tạo'],
    reminders: ['Chăm sóc bản thân', 'Không gánh thay tất cả'],
  ),
};

const Map<String, String> _vietnameseCharMap = {
  // A / a
  'À': 'A', 'Á': 'A', 'Â': 'A', 'Ã': 'A', 'Ă': 'A',
  'Ạ': 'A', 'Ả': 'A', 'Ấ': 'A', 'Ầ': 'A', 'Ẩ': 'A', 'Ẫ': 'A', 'Ậ': 'A',
  'Ắ': 'A', 'Ằ': 'A', 'Ẳ': 'A', 'Ẵ': 'A', 'Ặ': 'A',
  'à': 'a', 'á': 'a', 'â': 'a', 'ã': 'a', 'ă': 'a',
  'ạ': 'a', 'ả': 'a', 'ấ': 'a', 'ầ': 'a', 'ẩ': 'a', 'ẫ': 'a', 'ậ': 'a',
  'ắ': 'a', 'ằ': 'a', 'ẳ': 'a', 'ẵ': 'a', 'ặ': 'a',
  // E / e
  'È': 'E', 'É': 'E', 'Ê': 'E',
  'Ẹ': 'E', 'Ẻ': 'E', 'Ẽ': 'E', 'Ế': 'E', 'Ề': 'E', 'Ể': 'E', 'Ễ': 'E', 'Ệ': 'E',
  'è': 'e', 'é': 'e', 'ê': 'e',
  'ẹ': 'e', 'ẻ': 'e', 'ẽ': 'e', 'ế': 'e', 'ề': 'e', 'ể': 'e', 'ễ': 'e', 'ệ': 'e',
  // I / i
  'Ì': 'I', 'Í': 'I', 'Ĩ': 'I', 'Ỉ': 'I', 'Ị': 'I',
  'ì': 'i', 'í': 'i', 'ĩ': 'i', 'ỉ': 'i', 'ị': 'i',
  // O / o
  'Ò': 'O', 'Ó': 'O', 'Ô': 'O', 'Õ': 'O', 'Ơ': 'O',
  'Ọ': 'O', 'Ỏ': 'O', 'Ố': 'O', 'Ồ': 'O', 'Ổ': 'O', 'Ỗ': 'O', 'Ộ': 'O',
  'Ớ': 'O', 'Ờ': 'O', 'Ở': 'O', 'Ỡ': 'O', 'Ợ': 'O',
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'õ': 'o', 'ơ': 'o',
  'ọ': 'o', 'ỏ': 'o', 'ố': 'o', 'ồ': 'o', 'ổ': 'o', 'ỗ': 'o', 'ộ': 'o',
  'ớ': 'o', 'ờ': 'o', 'ở': 'o', 'ỡ': 'o', 'ợ': 'o',
  // U / u
  'Ù': 'U', 'Ú': 'U', 'Ũ': 'U', 'Ư': 'U',
  'Ụ': 'U', 'Ủ': 'U', 'Ứ': 'U', 'Ừ': 'U', 'Ử': 'U', 'Ữ': 'U', 'Ự': 'U',
  'ù': 'u', 'ú': 'u', 'ũ': 'u', 'ư': 'u',
  'ụ': 'u', 'ủ': 'u', 'ứ': 'u', 'ừ': 'u', 'ử': 'u', 'ữ': 'u', 'ự': 'u',
  // Y / y
  'Ỳ': 'Y', 'Ý': 'Y', 'Ỵ': 'Y', 'Ỷ': 'Y', 'Ỹ': 'Y',
  'ỳ': 'y', 'ý': 'y', 'ỵ': 'y', 'ỷ': 'y', 'ỹ': 'y',
  // D / d
  'Đ': 'D', 'đ': 'd',
};

final RegExp _combiningMarks = RegExp(r'[\u0300-\u036f]');

int reduceNumber(int value, {bool preserveMaster = true}) {
  var current = value.abs();
  while (current > 9 && !(preserveMaster && _masterNumbers.contains(current))) {
    var sum = 0;
    for (final unit in current.toString().codeUnits) {
      sum += unit - 48;
    }
    current = sum;
  }
  return current;
}

String _normalizeName(String name) {
  final stripped = name.replaceAll(_combiningMarks, '');
  final buffer = StringBuffer();
  for (final rune in stripped.runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_vietnameseCharMap[char] ?? char);
  }
  return buffer.toString().toUpperCase();
}

int _letterValue(int codeUnit) {
  final code = codeUnit - 64;
  return code >= 1 && code <= 26 ? ((code - 1) % 9) + 1 : 0;
}

int? _nameNumber(String name, {bool Function(String letter)? filter}) {
  final normalized = _normalizeName(name);
  var sum = 0;
  var count = 0;
  for (final unit in normalized.codeUnits) {
    if (unit < 65 || unit > 90) continue;
    final letter = String.fromCharCode(unit);
    if (filter != null && !filter(letter)) continue;
    sum += _letterValue(unit);
    count++;
  }
  if (count == 0) return null;
  return reduceNumber(sum);
}

NumerologyResult calculateNumerology(String fullName, String birthDate) {
  final parts = birthDate.split('-');
  final year = int.parse(parts[0]);
  final month = int.parse(parts[1]);
  final day = int.parse(parts[2]);

  var dateDigits = 0;
  for (final unit in '$year$month$day'.codeUnits) {
    dateDigits += unit - 48;
  }
  final lifePath = reduceNumber(dateDigits);

  return NumerologyResult(
    lifePath: lifePath,
    birthday: reduceNumber(day),
    attitude: reduceNumber(day + month),
    expression: _nameNumber(fullName),
    soul: _nameNumber(fullName, filter: _vowels.contains),
    profile: numerologyProfiles[lifePath] ?? numerologyProfiles[9]!,
  );
}
