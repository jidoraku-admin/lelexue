/// 版本、年级、册选择的本地持久化（S-52-c）。
///
/// 键含 userId 与学科；登录后随进度同步由 progress-store 接口承接，不在本类处理。
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'edition_nav.dart';

class PrefsEditionMemory implements EditionMemory {
  PrefsEditionMemory(this._prefs);

  static const keyPrefix = 'lelexue.edition.';
  final SharedPreferences _prefs;

  @override
  VolumeChoice? read(String userId, String subject) {
    final raw = _prefs.getString('$keyPrefix$userId|$subject');
    if (raw == null) return null;
    try {
      return VolumeChoice.fromJson(jsonDecode(raw));
    } on FormatException {
      return null;
    }
  }

  @override
  void write(String userId, String subject, VolumeChoice choice) {
    _prefs.setString('$keyPrefix$userId|$subject', jsonEncode(choice.toJson()));
  }
}
