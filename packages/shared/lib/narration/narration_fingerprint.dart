// 朗读文字的指纹：sha1(页面交给朗读的原文，UTF-8) 的前 16 位十六进制。
// 与 scripts/narration/export_narration.py 的 fingerprint() 必须一致（测试里有固定样例）。
import 'dart:convert';

import 'package:crypto/crypto.dart';

String narrationFingerprint(String text) =>
    sha1.convert(utf8.encode(text)).toString().substring(0, 16);
