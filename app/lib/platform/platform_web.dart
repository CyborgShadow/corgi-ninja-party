import 'dart:js_interop';

import 'package:web/web.dart' as web;

// Progress lives only in this browser's localStorage.
const _key = 'corgininja.v1';

Future<String?> loadSave() async {
  try {
    return web.window.localStorage.getItem(_key);
  } catch (_) {
    return null;
  }
}

void writeSave(String json) {
  try {
    web.window.localStorage.setItem(_key, json);
  } catch (_) {}
}

const bool isWeb = true;

/// True on phones and tablets: no mouse hover and a coarse (finger) pointer.
/// A PC browser, even with a touchscreen, says false.
bool touchFirst() {
  try {
    return web.window.matchMedia('(hover: none) and (pointer: coarse)').matches;
  } catch (_) {
    return false;
  }
}

void buzz(String kind) {
  final ms = switch (kind) {
    'stuck' => [60, 60, 60],
    'big' => [30, 60, 30, 60, 80],
    'merge' => [14],
    'slide' => [6],
    _ => <int>[],
  };
  if (ms.isEmpty) return;
  try {
    web.window.navigator.vibrate(ms.map((e) => e.toJS).toList().toJS);
  } catch (_) {}
}
