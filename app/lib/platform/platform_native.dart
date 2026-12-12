import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'corgininja.v1';
SharedPreferences? _prefs;

Future<String?> loadSave() async {
  _prefs ??= await SharedPreferences.getInstance();
  return _prefs!.getString(_key);
}

void writeSave(String json) {
  _prefs?.setString(_key, json);
}

const bool isWeb = false;

/// Phones and tablets get the on-screen buttons; desktop apps never do.
bool touchFirst() => defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;

/// kind: tap, slide, merge, big, stuck
void buzz(String kind) {
  switch (kind) {
    case 'tap':
    case 'slide':
      HapticFeedback.selectionClick();
    case 'merge':
      HapticFeedback.lightImpact();
    case 'stuck':
      HapticFeedback.heavyImpact();
      Future.delayed(const Duration(milliseconds: 120), HapticFeedback.heavyImpact);
    case 'big':
      HapticFeedback.mediumImpact();
      Future.delayed(const Duration(milliseconds: 140), HapticFeedback.mediumImpact);
      Future.delayed(const Duration(milliseconds: 300), HapticFeedback.heavyImpact);
  }
}
