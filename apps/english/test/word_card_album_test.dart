import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/knowledge_points.dart';
import 'package:lelexue_english/domain/word_card_album.dart';

void main() {
  const pts = [
    KnowledgePoint(id: 'a', name: 'A', pattern: 'p'),
    KnowledgePoint(id: 'b', name: 'B', pattern: 'p'),
    KnowledgePoint(id: 'c', name: 'C', pattern: 'p'),
    KnowledgePoint(id: 'd', name: 'D', pattern: 'p'),
  ];

  test('星级到状态：0 未解锁，1、2 线条，3 彩色', () {
    expect(albumStateForStars(0), AlbumCardState.locked);
    expect(albumStateForStars(1), AlbumCardState.lineArt);
    expect(albumStateForStars(2), AlbumCardState.lineArt);
    expect(albumStateForStars(3), AlbumCardState.color);
    expect(albumStateForStars(-1), AlbumCardState.locked);
  });

  test('按知识点顺序生成，缺省为 0★，星级夹在 0 到 3', () {
    final cards = buildWordCardAlbum(pts, {'a': 1, 'b': 3, 'c': 9});
    expect(cards.map((c) => c.knowledgePointId), ['a', 'b', 'c', 'd']);
    expect(cards.map((c) => c.state), [
      AlbumCardState.lineArt,
      AlbumCardState.color,
      AlbumCardState.color,
      AlbumCardState.locked,
    ]);
    expect(cards[2].stars, 3);
    expect(cards[3].stars, 0);
  });

  test('汇总', () {
    final s = summarizeAlbum(buildWordCardAlbum(pts, {'a': 2, 'b': 3}));
    expect(s.total, 4);
    expect(s.lineArt, 1);
    expect(s.color, 1);
    expect(s.lit, 2);
  });
}
