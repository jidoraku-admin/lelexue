// CH-137：文字找茬数据读取。短文原创，错字为形近字或同音字；坏条目跳过，不抛错。
import 'dart:convert';

import 'package:flutter/services.dart';

import 'asset_paths.dart';

List<String> spotAssetKeys({
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) => chineseAssetKeys(
  'chinese-g3a-spot-items.json',
  edition: edition,
  volume: volume,
);

/// 短文里的一个错字：第 [at] 个字应改为 [right]；[options] 含 [right]。
class SpotError {
  const SpotError({
    required this.at,
    required this.wrong,
    required this.right,
    required this.options,
  });

  final int at;
  final String wrong;
  final String right;
  final List<String> options;
}

class SpotPassage {
  const SpotPassage({
    required this.id,
    required this.unit,
    required this.text,
    required this.errors,
  });

  final String id;
  final int unit;
  final String text;
  final List<SpotError> errors;
}

List<SpotPassage> parseSpotItems(Map<String, dynamic> data) {
  final out = <SpotPassage>[];
  for (final u in (data['units'] as List? ?? const [])) {
    if (u is! Map || u['unit'] is! int) continue;
    for (final i in (u['items'] as List? ?? const [])) {
      if (i is! Map || i['id'] is! String || i['text'] is! String) continue;
      final text = i['text'] as String;
      final chars = text.runes.toList();
      final errs = <SpotError>[];
      var ok = true;
      for (final e in (i['errors'] as List? ?? const [])) {
        if (e is! Map || e['at'] is! int || e['right'] is! String) {
          ok = false;
          break;
        }
        final at = e['at'] as int;
        final options = [
          for (final o in (e['options'] as List? ?? const [])) '$o',
        ];
        if (at < 0 ||
            at >= chars.length ||
            String.fromCharCode(chars[at]) != e['wrong'] ||
            !options.contains(e['right'])) {
          ok = false;
          break;
        }
        errs.add(
          SpotError(
            at: at,
            wrong: e['wrong'] as String,
            right: e['right'] as String,
            options: options,
          ),
        );
      }
      if (!ok || errs.isEmpty) continue;
      out.add(
        SpotPassage(
          id: i['id'] as String,
          unit: u['unit'] as int,
          text: text,
          errors: errs,
        ),
      );
    }
  }
  return out;
}

Future<List<SpotPassage>> loadSpotItems(
  AssetBundle bundle, {
  String edition = defaultChineseEdition,
  String volume = defaultChineseVolume,
}) async {
  for (final key in spotAssetKeys(edition: edition, volume: volume)) {
    try {
      return parseSpotItems(
        jsonDecode(await bundle.loadString(key)) as Map<String, dynamic>,
      );
    } catch (_) {}
  }
  return const [];
}
