// توابع کمکی نمایش: ارقام فارسی، تاریخ شمسی، برچسب‌ها.

String faDigits(Object? value) {
  const en = '0123456789';
  const fa = '۰۱۲۳۴۵۶۷۸۹';
  var text = '$value';
  for (var i = 0; i < 10; i++) {
    text = text.replaceAll(en[i], fa[i]);
  }
  return text;
}

String _two(int n) => n.toString().padLeft(2, '0');

/// نمره/میانگین را با حداکثر دو رقم اعشار و ارقام فارسی برمی‌گرداند.
String formatNumber(num? value) {
  if (value == null) return '-';
  final rounded = double.parse(value.toStringAsFixed(2));
  final text = rounded == rounded.roundToDouble()
      ? rounded.toInt().toString()
      : rounded.toString();
  return faDigits(text).replaceAll('.', '٫');
}

List<int> gregorianToJalali(int gy, int gm, int gd) {
  const gdm = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
  final gy2 = gm > 2 ? gy + 1 : gy;
  var days = 355666 +
      (365 * gy) +
      ((gy2 + 3) ~/ 4) -
      ((gy2 + 99) ~/ 100) +
      ((gy2 + 399) ~/ 400) +
      gd +
      gdm[gm - 1];
  var jy = -1595 + (33 * (days ~/ 12053));
  days %= 12053;
  jy += 4 * (days ~/ 1461);
  days %= 1461;
  if (days > 365) {
    jy += (days - 1) ~/ 365;
    days = (days - 1) % 365;
  }
  int jm;
  int jd;
  if (days < 186) {
    jm = 1 + (days ~/ 31);
    jd = 1 + (days % 31);
  } else {
    jm = 7 + ((days - 186) ~/ 30);
    jd = 1 + ((days - 186) % 30);
  }
  return [jy, jm, jd];
}

/// زمان یونیکس (ثانیه) را به «۱۴۰۵/۰۹/۰۷  ۱۴:۳۰» تبدیل می‌کند.
String formatTimestamp(num seconds) {
  final d = DateTime.fromMillisecondsSinceEpoch(seconds.toInt() * 1000);
  final j = gregorianToJalali(d.year, d.month, d.day);
  return faDigits(
      '${j[0]}/${_two(j[1])}/${_two(j[2])}  ${_two(d.hour)}:${_two(d.minute)}');
}

const Map<String, String> kAttendanceLabels = {
  'present': 'حاضر',
  'absent': 'غایب',
  'late': 'تأخیر',
  'excused': 'موجه',
};

const Map<String, String> kRoleLabels = {
  'admin': 'مدیر',
  'teacher': 'دبیر',
  'parent': 'والد',
  'student': 'دانش‌آموز',
};

String audienceText(Map<String, dynamic> a) {
  switch (a['audience']) {
    case 'teachers':
      return 'دبیران';
    case 'families':
      final cls = a['class_name'];
      return cls == null ? 'والدین و دانش‌آموزان' : 'والدین کلاس $cls';
    default:
      return 'همه';
  }
}
