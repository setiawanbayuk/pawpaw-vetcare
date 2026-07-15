import 'dart:async';

import 'package:flutter/foundation.dart';

/// Menunda pembaruan pencarian agar tidak rebuild UI setiap keystroke.
class SearchDebouncer {
  final Duration delay;
  Timer? _timer;

  SearchDebouncer({this.delay = const Duration(milliseconds: 300)});

  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(delay, action);
  }

  void dispose() {
    _timer?.cancel();
  }
}
