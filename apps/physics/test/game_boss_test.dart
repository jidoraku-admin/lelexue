import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart' show GameBoss;
import 'package:lelexue_physics/templates/template_common.dart';

void main() {
  testWidgets('GameBoss：命中的场景够数才过 Boss，只回调一次，未命中和重复场景不计', (t) async {
    var passed = 0;
    late TemplateDone done;
    await t.pumpWidget(
      MaterialApp(
        home: GameBoss(
          needed: 3,
          onPassed: () => passed++,
          pageOf: (d) {
            done = d;
            return const SizedBox();
          },
        ),
      ),
    );
    TemplateResult r(String id, bool hit) =>
        TemplateResult(templateId: 't', sceneId: id, hit: hit);
    done(r('a', true));
    done(r('a', true)); // 同一场景重复不计
    done(r('b', false)); // 未命中不计
    expect(passed, 0);
    done(r('b', true));
    expect(passed, 0);
    done(r('c', true));
    expect(passed, 1);
    done(r('d', true));
    expect(passed, 1);
  });
}
