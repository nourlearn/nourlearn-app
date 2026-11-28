import 'package:flutter/foundation.dart';

/// Foundation placement (guide section 6): a short adaptive test. Each topic
/// starts at the middle level; a right answer goes up, a wrong one goes down.
@immutable
class PlacementQuestion {
  const PlacementQuestion({
    required this.id,
    required this.topic,
    required this.level,
    required this.text,
    required this.options,
    required this.correct,
  });

  final String id;
  final String topic;

  /// 1 easy, 2 middle, 3 hard.
  final int level;
  final String text;
  final List<String> options;
  final int correct;
}

enum TopicLevel {
  weak('تحتاج إلى تأسيس'),
  partial('تحتاج إلى مراجعة'),
  strong('ممتازة');

  const TopicLevel(this.label);
  final String label;
}

/// Walks the adaptive test: two questions per topic.
class PlacementSession {
  PlacementSession(this.bank) : topics = bank.map((q) => q.topic).toSet().toList();

  final List<PlacementQuestion> bank;
  final List<String> topics;
  final List<(PlacementQuestion, bool)> answered = [];

  int _topic = 0;
  int _level = 2;
  bool _second = false;

  bool get done => _topic >= topics.length;

  /// Number of questions this test will ask.
  int get length => topics.length * 2;

  PlacementQuestion get current =>
      bank.firstWhere((q) => q.topic == topics[_topic] && q.level == _level, orElse: () => bank.firstWhere((q) => q.topic == topics[_topic]));

  void answer(int option) {
    final q = current;
    final right = option == q.correct;
    answered.add((q, right));
    if (!_second) {
      _second = true;
      _level = right ? 3 : 1;
    } else {
      _second = false;
      _level = 2;
      _topic++;
    }
  }

  /// right-at-middle + right-at-hard = strong; one right = partial; none = weak.
  Map<String, TopicLevel> get results {
    final map = <String, TopicLevel>{};
    for (final t in topics) {
      final mine = answered.where((a) => a.$1.topic == t).toList();
      if (mine.isEmpty) continue;
      final rights = mine.where((a) => a.$2).length;
      final hardRight = mine.any((a) => a.$1.level == 3 && a.$2);
      map[t] = hardRight && rights == 2
          ? TopicLevel.strong
          : rights >= 1
              ? TopicLevel.partial
              : TopicLevel.weak;
    }
    return map;
  }

  String get overall {
    final r = results.values.toList();
    final strong = r.where((x) => x == TopicLevel.strong).length;
    final weak = r.where((x) => x == TopicLevel.weak).length;
    if (weak >= r.length / 2) return 'مبتدئ: نبدأ من الأساسيات';
    if (strong >= r.length / 2) return 'متقدّم: تستطيع البدء بمنهاج البكالوريا مباشرة';
    return 'متوسط: راجع نقاط الضعف ثم انتقل إلى البكالوريا';
  }
}
