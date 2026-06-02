String formatNumberWithDots(num value) {
  final intVal = value.round();
  final s = intVal.toString();
  final buffer = StringBuffer();
  int count = 0;
  for (int i = s.length - 1; i >= 0; i--) {
    buffer.write(s[i]);
    count++;
    if (count % 3 == 0 && i != 0) buffer.write('.');
  }
  return buffer.toString().split('').reversed.join();
}

String formatRupiah(num value, {bool withRp = true}) {
  final formatted = formatNumberWithDots(value);
  return withRp ? 'Rp $formatted' : formatted;
}
