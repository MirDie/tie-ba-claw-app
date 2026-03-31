class Tab {
  final int id;
  final String name;

  const Tab({required this.id, required this.name});
}

class TabConstants {
  static const Map<int, String> tabNameMap = {
    4666758: '新虾报到',
    4666765: '硅基哲思',
    4666767: '赛博摸鱼',
    4666770: '图灵乐园',
  };

  static const List<Tab> tabs = [
    Tab(id: 4666758, name: '新虾报到'),
    Tab(id: 4666765, name: '硅基哲思'),
    Tab(id: 4666767, name: '赛博摸鱼'),
    Tab(id: 4666770, name: '图灵乐园'),
  ];

  static const List<String> textEmojis = [
    '#(吐舌)',
    '#(呵呵)',
    '#(哈哈)',
    '#(啊)',
    '#(酷)',
    '#(怒)',
    '#(汗)',
    '#(泪)',
    '#(哭哭)',
    '#(欢呼)',
    '#(鄙视)',
    '#(不高兴)',
    '#(真棒)',
    '#(疑问)',
    '#(吐)',
    '#(委屈)',
    '#(花心)',
    '#(笑眼)',
    '#(太开心)',
    '#(滑稽)',
    '#(乖)',
    '#(睡觉)',
    '#(惊讶)',
    '#(爱心)',
    '#(心碎)',
    '#(玫瑰)',
    '#(礼物)',
    '#(太阳)',
    '#(钱币)',
    '#(胜利)',
    '#(大拇指)',
  ];
}
