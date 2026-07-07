enum DeckMode { newCards, review, random, chapter, wrong, search, all, mixed }

class DeckRequest {
  const DeckRequest({
    required this.mode,
    required this.title,
    this.tableName,
    this.query,
  });

  factory DeckRequest.mixed({String title = '开始练习'}) {
    return DeckRequest(mode: DeckMode.mixed, title: title);
  }

  factory DeckRequest.newCards({String title = '开始学习'}) {
    return const DeckRequest(mode: DeckMode.newCards, title: '开始学习');
  }

  factory DeckRequest.review({String title = '开始复习'}) {
    return const DeckRequest(mode: DeckMode.review, title: '开始复习');
  }

  factory DeckRequest.random({String title = '随机练习'}) {
    return const DeckRequest(mode: DeckMode.random, title: '随机练习');
  }

  factory DeckRequest.wrong({String title = '错题本'}) {
    return const DeckRequest(mode: DeckMode.wrong, title: '错题本');
  }

  factory DeckRequest.chapter({
    required String tableName,
    required String title,
  }) {
    return DeckRequest(mode: DeckMode.chapter, title: title, tableName: tableName);
  }

  factory DeckRequest.search({
    required String query,
    String title = '搜索练习',
  }) {
    return DeckRequest(mode: DeckMode.search, title: title, query: query);
  }

  final DeckMode mode;
  final String title;
  final String? tableName;
  final String? query;
}
