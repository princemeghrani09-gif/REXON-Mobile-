/// Snow Catcher event: what can fall, what it is worth, what the reward shop sells.
/// The server (server/snow_event.pwn) is the source of truth for the inventory and the shop; the lists here are the
/// defaults shown until the server answers, and what the mini-game drops.
library;

const String kSnowAssets = 'assets/snow/';

String snowAsset(String name) => '$kSnowAssets$name.webp';

/// Inventory currencies (server keys) in display order.
class SnowCurrency {
  final String key, name, asset;
  const SnowCurrency(this.key, this.name, this.asset);
}

const List<SnowCurrency> kSnowCurrencies = <SnowCurrency>[
  SnowCurrency('flakes', 'Snowflakes', 'sc_flake_blue'),
  SnowCurrency('candy', 'Candy Canes', 'sc_candy'),
  SnowCurrency('ice', 'Ice Crystals', 'sc_ice'),
  SnowCurrency('diamond', 'Diamonds', 'sc_diamond'),
  SnowCurrency('gift', 'Gift Boxes', 'sc_gift'),
];

SnowCurrency snowCurrency(String key) =>
    kSnowCurrencies.firstWhere((c) => c.key == key, orElse: () => kSnowCurrencies.first);

enum SnowKind { flake, gold, candy, ice, diamond, gift, cocoa, bell, mitten, bomb }

/// One falling thing in the mini-game.
class SnowItemDef {
  final SnowKind kind;
  final String asset, name, info;
  final int points; // score when caught
  final String currency; // inventory key it adds to ('' = none)
  final int amount; // how many of that currency
  final double weight; // spawn weight at the start (bombs get more frequent with time)
  final double size; // relative to a normal flake
  const SnowItemDef({
    required this.kind,
    required this.asset,
    required this.name,
    required this.info,
    this.points = 0,
    this.currency = '',
    this.amount = 0,
    required this.weight,
    this.size = 1,
  });
}

const List<SnowItemDef> kSnowItems = <SnowItemDef>[
  SnowItemDef(kind: SnowKind.flake, asset: 'sc_flake_blue', name: 'Snowflake', info: '+1 point, +1 snowflake', points: 1, currency: 'flakes', amount: 1, weight: 58),
  SnowItemDef(kind: SnowKind.gold, asset: 'sc_flake_gold', name: 'Golden Flake', info: '+5 points, +5 snowflakes', points: 5, currency: 'flakes', amount: 5, weight: 9),
  SnowItemDef(kind: SnowKind.candy, asset: 'sc_candy', name: 'Candy Cane', info: '+3 points, +1 candy cane', points: 3, currency: 'candy', amount: 1, weight: 6),
  SnowItemDef(kind: SnowKind.ice, asset: 'sc_ice', name: 'Ice Crystal', info: '+8 points, +1 ice crystal', points: 8, currency: 'ice', amount: 1, weight: 4.5),
  SnowItemDef(kind: SnowKind.diamond, asset: 'sc_diamond', name: 'Diamond', info: '+20 points, +1 diamond', points: 20, currency: 'diamond', amount: 1, weight: 1.1, size: 1.05),
  SnowItemDef(kind: SnowKind.gift, asset: 'sc_gift', name: 'Gift Box', info: '+15 points, +1 gift box', points: 15, currency: 'gift', amount: 1, weight: 1.0, size: 1.1),
  SnowItemDef(kind: SnowKind.cocoa, asset: 'sc_cocoa', name: 'Hot Cocoa', info: '+5 seconds', weight: 1.8, size: 1.05),
  SnowItemDef(kind: SnowKind.bell, asset: 'sc_bell', name: 'Golden Bell', info: 'Double points for 8 s', weight: 1.4, size: 1.05),
  SnowItemDef(kind: SnowKind.mitten, asset: 'sc_mitten', name: 'Warm Mitten', info: 'Bigger basket for 8 s', weight: 1.4, size: 1.05),
  SnowItemDef(kind: SnowKind.bomb, asset: 'sc_bomb', name: 'Frost Bomb', info: 'Lose a life - avoid it!', weight: 9, size: 1.1),
];

SnowItemDef snowItem(SnowKind k) => kSnowItems.firstWhere((d) => d.kind == k);

/// A reward in the shop. type: 'money' (value = amount) or 'skin' (value = skin id).
class SnowReward {
  final int id;
  final String type, name, desc, icon;
  final int value;
  final Map<String, int> cost;
  const SnowReward({
    required this.id,
    required this.type,
    required this.name,
    required this.desc,
    required this.icon,
    required this.value,
    required this.cost,
  });

  bool get isSkin => type == 'skin';

  static SnowReward? fromJson(Map<String, dynamic> j) {
    final id = j['id'];
    if (id is! num) return null;
    final cost = <String, int>{};
    final c = j['cost'];
    if (c is Map) {
      c.forEach((k, v) {
        if (v is num && v > 0) cost['$k'] = v.toInt();
      });
    }
    final type = '${j['type'] ?? 'money'}';
    return SnowReward(
      id: id.toInt(),
      type: type,
      name: '${j['name'] ?? 'Reward'}',
      desc: '${j['desc'] ?? ''}',
      icon: '${j['icon'] ?? (type == 'skin' ? 'sc_outfit_frost' : 'sc_cash')}',
      value: (j['value'] is num) ? (j['value'] as num).toInt() : 0,
      cost: cost,
    );
  }
}

/// Same as the defaults in server/snow_event.pwn (shown until the server sends its own list).
const List<SnowReward> kDefaultShop = <SnowReward>[
  SnowReward(id: 1, type: 'money', name: '\$5,000', desc: 'Cash to your pocket', icon: 'sc_cash', value: 5000, cost: {'flakes': 60}),
  SnowReward(id: 2, type: 'money', name: '\$25,000', desc: 'Cash to your pocket', icon: 'sc_cash', value: 25000, cost: {'flakes': 220, 'ice': 4}),
  SnowReward(id: 3, type: 'money', name: '\$100,000', desc: 'Cash to your pocket', icon: 'sc_cash', value: 100000, cost: {'flakes': 600, 'ice': 10, 'diamond': 2}),
  SnowReward(id: 4, type: 'money', name: '\$250,000', desc: 'Cash to your pocket', icon: 'sc_cash', value: 250000, cost: {'candy': 20, 'diamond': 5, 'gift': 3}),
  SnowReward(id: 11, type: 'skin', name: 'Frost Outfit', desc: 'Winter skin', icon: 'sc_outfit_frost', value: 101, cost: {'flakes': 350, 'candy': 8}),
  SnowReward(id: 12, type: 'skin', name: 'Polar Outfit', desc: 'Winter skin', icon: 'sc_outfit_polar', value: 170, cost: {'ice': 14, 'diamond': 2}),
  SnowReward(id: 13, type: 'skin', name: 'Holiday Outfit', desc: 'Winter skin', icon: 'sc_outfit_holiday', value: 188, cost: {'candy': 15, 'gift': 3}),
  SnowReward(id: 14, type: 'skin', name: 'Glacier Outfit', desc: 'Legendary winter skin', icon: 'sc_outfit_glacier', value: 250, cost: {'diamond': 8, 'gift': 5}),
];

/// What one run collected (sent to the server as snow:result).
class SnowRunStats {
  final int score, caught, seconds;
  final Map<String, int> got; // currency key -> amount
  const SnowRunStats({required this.score, required this.caught, required this.seconds, required this.got});
}
