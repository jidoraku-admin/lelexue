/// 按版本、年级、册导航的纯逻辑（S-52-c 第一步，依据
/// docs/architecture/shared/textbook-edition-contract.md 第 1.3、2.3 节）。
///
/// 不依赖 Flutter：解析各科 editions.json、记忆选择、单选项自动跳过、回落默认册。
/// 选项全部来自数据，代码不写死版本码、册码与显示名。
library;

/// 一个已发布的册。
class VolumeOption {
  const VolumeOption({
    required this.edition,
    required this.grade,
    required this.volume,
    required this.name,
  });

  final String edition;
  final int grade;
  final String volume;
  final String name;
}

/// 一个年级及其已发布的册。
class GradeOption {
  const GradeOption({
    required this.grade,
    required this.name,
    required this.volumes,
  });

  final int grade;
  final String name;
  final List<VolumeOption> volumes;
}

/// 一个版本及其年级。
class EditionOption {
  const EditionOption({
    required this.code,
    required this.name,
    required this.grades,
  });

  final String code;
  final String name;
  final List<GradeOption> grades;
}

/// 选定结果：版本、年级、册（传给学科入口的 edition、volume）。
class VolumeChoice {
  const VolumeChoice({
    required this.edition,
    required this.grade,
    required this.volume,
  });

  final String edition;
  final int grade;
  final String volume;

  Map<String, Object?> toJson() => {
    'edition': edition,
    'grade': grade,
    'volume': volume,
  };

  static VolumeChoice? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final edition = raw['edition'];
    final grade = raw['grade'];
    final volume = raw['volume'];
    if (edition is! String || grade is! int || volume is! String) return null;
    return VolumeChoice(edition: edition, grade: grade, volume: volume);
  }

  @override
  bool operator ==(Object other) =>
      other is VolumeChoice &&
      other.edition == edition &&
      other.grade == grade &&
      other.volume == volume;

  @override
  int get hashCode => Object.hash(edition, grade, volume);
}

/// 某科 editions.json 解析后的目录；只含 `published` 的册（契约 1.3）。
class EditionCatalog {
  EditionCatalog._(this.editions, this.defaultChoice);

  final List<EditionOption> editions;

  /// editions.json 的 defaultEdition + defaultVolume；指向无效时取第一个已发布册，
  /// 一个已发布册也没有时为 null。
  final VolumeChoice? defaultChoice;

  /// 解析 editions.json；格式不符的条目跳过，不抛异常（不白屏）。
  factory EditionCatalog.parse(Object? json) {
    final editions = <EditionOption>[];
    String? defEdition;
    String? defVolume;
    if (json is Map) {
      final de = json['defaultEdition'];
      final dv = json['defaultVolume'];
      if (de is String) defEdition = de;
      if (dv is String) defVolume = dv;
      final rawEditions = json['editions'];
      if (rawEditions is List) {
        for (final e in rawEditions) {
          final parsed = _parseEdition(e);
          if (parsed != null) editions.add(parsed);
        }
      }
    }
    final catalog = EditionCatalog._(editions, null);
    VolumeChoice? def;
    if (defEdition != null && defVolume != null) {
      def = catalog.find(edition: defEdition, volume: defVolume);
    }
    def ??= catalog._first();
    return EditionCatalog._(editions, def);
  }

  static EditionOption? _parseEdition(Object? e) {
    if (e is! Map) return null;
    final code = e['code'];
    final name = e['name'];
    final rawGrades = e['grades'];
    if (code is! String || name is! String || rawGrades is! List) return null;
    final grades = <GradeOption>[];
    for (final g in rawGrades) {
      if (g is! Map) continue;
      final grade = g['grade'];
      final gname = g['name'];
      final rawVolumes = g['volumes'];
      if (grade is! int || gname is! String || rawVolumes is! List) continue;
      final volumes = <VolumeOption>[];
      for (final v in rawVolumes) {
        if (v is! Map) continue;
        final vcode = v['code'];
        final vname = v['name'];
        if (vcode is! String || vname is! String) continue;
        if (v['status'] != 'published') continue;
        volumes.add(
          VolumeOption(edition: code, grade: grade, volume: vcode, name: vname),
        );
      }
      if (volumes.isNotEmpty) {
        grades.add(GradeOption(grade: grade, name: gname, volumes: volumes));
      }
    }
    if (grades.isEmpty) return null;
    return EditionOption(code: code, name: name, grades: grades);
  }

  VolumeChoice? _first() {
    for (final e in editions) {
      for (final g in e.grades) {
        final v = g.volumes.first;
        return VolumeChoice(
          edition: v.edition,
          grade: v.grade,
          volume: v.volume,
        );
      }
    }
    return null;
  }

  /// 在已发布的册中按版本码与册码查找；找不到返回 null。
  VolumeChoice? find({required String edition, required String volume}) {
    for (final e in editions) {
      if (e.code != edition) continue;
      for (final g in e.grades) {
        for (final v in g.volumes) {
          if (v.volume == volume) {
            return VolumeChoice(
              edition: edition,
              grade: g.grade,
              volume: volume,
            );
          }
        }
      }
    }
    return null;
  }

  /// 记忆的选择仍为已发布册则返回它，否则回落默认册（契约 2.3 第 2 条）。
  VolumeChoice? resolve(VolumeChoice? remembered) {
    if (remembered != null) {
      final still = find(
        edition: remembered.edition,
        volume: remembered.volume,
      );
      if (still != null) return still;
    }
    return defaultChoice;
  }
}

/// 选择记忆（契约 2.3 第 1 条）：键为 (userId, subject)。本地存储，
/// 登录后随进度同步由 progress-store 接口承接，不在本类处理。
abstract class EditionMemory {
  VolumeChoice? read(String userId, String subject);
  void write(String userId, String subject, VolumeChoice choice);

  /// 登录后从进度存储取回已记住的选择（本地没有时才取）；默认什么也不做。
  Future<void> restore(String userId, String subject) async {}
}

class InMemoryEditionMemory implements EditionMemory {
  final Map<String, VolumeChoice> _data = {};

  @override
  VolumeChoice? read(String userId, String subject) =>
      _data['$userId|$subject'];

  @override
  void write(String userId, String subject, VolumeChoice choice) {
    _data['$userId|$subject'] = choice;
  }

  @override
  Future<void> restore(String userId, String subject) async {}
}

/// 导航层级。
enum NavLevel { edition, grade, volume }

/// 下一步：要么需要用户在某一层选择，要么已选定。
class NavStep {
  const NavStep.choose(this.level, this.options) : choice = null;
  const NavStep.done(VolumeChoice this.choice)
    : level = null,
      options = const [];

  final NavLevel? level;

  /// 该层可选项（版本码 / 年级数 / 册码对应的 [VolumeOption] 等，见 [NavOption]）。
  final List<NavOption> options;
  final VolumeChoice? choice;

  bool get isDone => choice != null;
}

/// 某一层的一个选项：`key` 为版本码、年级数字符串或册码，`name` 为数据中的显示名。
class NavOption {
  const NavOption(this.key, this.name);
  final String key;
  final String name;
}

/// 逐层选择：版本 → 年级 → 册，只有一个选项的层级自动跳过（契约 2.3 第 3 条）。
class EditionNavigator {
  EditionNavigator(this.catalog);

  final EditionCatalog catalog;
  String? _edition;
  int? _grade;
  String? _volume;

  void selectEdition(String code) {
    _edition = code;
    _grade = null;
    _volume = null;
  }

  void selectGrade(int grade) {
    _grade = grade;
    _volume = null;
  }

  void selectVolume(String code) => _volume = code;

  /// 从头重选（页头「改选」）。
  void reset() {
    _edition = null;
    _grade = null;
    _volume = null;
  }

  NavStep next() {
    final editions = catalog.editions;
    if (editions.isEmpty) {
      final def = catalog.defaultChoice;
      if (def != null) return NavStep.done(def);
      throw StateError('没有已发布的册');
    }
    EditionOption? edition;
    if (_edition != null) {
      for (final e in editions) {
        if (e.code == _edition) edition = e;
      }
    }
    if (edition == null) {
      if (editions.length > 1) {
        return NavStep.choose(NavLevel.edition, [
          for (final e in editions) NavOption(e.code, e.name),
        ]);
      }
      edition = editions.first;
    }
    GradeOption? grade;
    if (_grade != null) {
      for (final g in edition.grades) {
        if (g.grade == _grade) grade = g;
      }
    }
    if (grade == null) {
      if (edition.grades.length > 1) {
        return NavStep.choose(NavLevel.grade, [
          for (final g in edition.grades) NavOption('${g.grade}', g.name),
        ]);
      }
      grade = edition.grades.first;
    }
    VolumeOption? volume;
    if (_volume != null) {
      for (final v in grade.volumes) {
        if (v.volume == _volume) volume = v;
      }
    }
    if (volume == null) {
      if (grade.volumes.length > 1) {
        return NavStep.choose(NavLevel.volume, [
          for (final v in grade.volumes) NavOption(v.volume, v.name),
        ]);
      }
      volume = grade.volumes.first;
    }
    return NavStep.done(
      VolumeChoice(
        edition: volume.edition,
        grade: volume.grade,
        volume: volume.volume,
      ),
    );
  }
}

/// 进入科目时的落点：有有效记忆直达该册，否则默认册（契约 2.3 第 2 条）。
/// 返回 null 表示该科没有任何已发布册（学科尚未迁移，沿用旧入口，不传 edition）。
VolumeChoice? landingChoice({
  required EditionCatalog catalog,
  required EditionMemory memory,
  required String userId,
  required String subject,
}) => catalog.resolve(memory.read(userId, subject));

/// 记住选择；之后 [landingChoice] 直达该册。
void rememberChoice({
  required EditionMemory memory,
  required String userId,
  required String subject,
  required VolumeChoice choice,
}) => memory.write(userId, subject, choice);

/// 「今日小任务」直达：任务携带 edition、volume（契约 2.3 第 5 条）。
/// 任务指向的册已不是已发布册时回落到 [landingChoice]。不写入记忆，不走逐层选择。
VolumeChoice? taskChoice({
  required EditionCatalog catalog,
  required EditionMemory memory,
  required String userId,
  required String subject,
  required String? taskEdition,
  required String? taskVolume,
}) {
  if (taskEdition != null && taskVolume != null) {
    final c = catalog.find(edition: taskEdition, volume: taskVolume);
    if (c != null) return c;
  }
  return landingChoice(
    catalog: catalog,
    memory: memory,
    userId: userId,
    subject: subject,
  );
}
