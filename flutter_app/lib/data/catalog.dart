import 'package:flutter/material.dart';

const List<int> rankThresholds = [0, 1, 5, 10, 25, 50, 100, 200, 350, 500];
const List<String> rankIcons = ['🌰', '🌱', '🔍', '🤝', '📣', '🛡', '🎓', '🌍', '⭐', '👑'];

int rankOf(int trees) {
  var r = 0;
  for (var i = 0; i < rankThresholds.length; i++) {
    if (trees >= rankThresholds[i]) r = i;
  }
  return r;
}

class AvatarDef {
  final String id;
  final String emoji;
  final Color bg1;
  final Color bg2;
  final String rarity;
  final int price;
  final String? season;
  final String? questKey;

  const AvatarDef({
    required this.id,
    required this.emoji,
    required this.bg1,
    required this.bg2,
    required this.rarity,
    this.price = 0,
    this.season,
    this.questKey,
  });
}

const List<AvatarDef> avatarsList = [
  AvatarDef(id: 'sprout', emoji: '🌱', bg1: Color(0xFFD9F5C8), bg2: Color(0xFF9BD35A), rarity: 'common'),
  AvatarDef(id: 'leaf', emoji: '🍃', bg1: Color(0xFFD8F3E4), bg2: Color(0xFF63C08B), rarity: 'common'),
  AvatarDef(id: 'drop', emoji: '💧', bg1: Color(0xFFD8F0FC), bg2: Color(0xFF6CC4EF), rarity: 'common'),
  AvatarDef(id: 'sun', emoji: '🌻', bg1: Color(0xFFFFF3C4), bg2: Color(0xFFFFD34D), rarity: 'common'),
  AvatarDef(id: 'bug', emoji: '🐞', bg1: Color(0xFFFFE1DC), bg2: Color(0xFFFF8A7A), rarity: 'common'),
  AvatarDef(id: 'tree', emoji: '🌳', bg1: Color(0xFFD6EFD5), bg2: Color(0xFF4CAF61), rarity: 'common'),
  AvatarDef(id: 'owl', emoji: '🦉', bg1: Color(0xFFEFE4D6), bg2: Color(0xFFB98B5B), rarity: 'rare', price: 150),
  AvatarDef(id: 'bee', emoji: '🐝', bg1: Color(0xFFFFF2C2), bg2: Color(0xFFF2B705), rarity: 'rare', price: 150),
  AvatarDef(id: 'hedge', emoji: '🦔', bg1: Color(0xFFEEE3DA), bg2: Color(0xFFA07C62), rarity: 'rare', price: 200),
  AvatarDef(id: 'turtle', emoji: '🐢', bg1: Color(0xFFDFF3DC), bg2: Color(0xFF5AA35A), rarity: 'rare', price: 200),
  AvatarDef(id: 'parrot', emoji: '🦜', bg1: Color(0xFFDFF6EA), bg2: Color(0xFF25B86B), rarity: 'rare', price: 250),
  AvatarDef(id: 'peacock', emoji: '🦚', bg1: Color(0xFFD9F1F4), bg2: Color(0xFF1F8F9E), rarity: 'epic', price: 500),
  AvatarDef(id: 'leopard', emoji: '🐆', bg1: Color(0xFFF1ECE2), bg2: Color(0xFF9A8A6A), rarity: 'epic', price: 600),
  AvatarDef(id: 'planet', emoji: '🌍', bg1: Color(0xFFD6ECFF), bg2: Color(0xFF2F86D6), rarity: 'epic', price: 800),
  AvatarDef(id: 'snow', emoji: '❄️', bg1: Color(0xFFE6F4FF), bg2: Color(0xFF8EC9F5), rarity: 'season', price: 300, season: 'winter', questKey: 'q_winter'),
  AvatarDef(id: 'navruz', emoji: '🌸', bg1: Color(0xFFFFE6F0), bg2: Color(0xFFF28CB3), rarity: 'season', price: 300, season: 'spring', questKey: 'q_spring'),
  AvatarDef(id: 'sunhat', emoji: '☀️', bg1: Color(0xFFFFF1CC), bg2: Color(0xFFFFB703), rarity: 'season', price: 300, season: 'summer', questKey: 'q_summer'),
  AvatarDef(id: 'maple', emoji: '🍁', bg1: Color(0xFFFFE7D6), bg2: Color(0xFFE8742C), rarity: 'season', price: 300, season: 'autumn', questKey: 'q_autumn'),
];

AvatarDef avatarById(String id) =>
    avatarsList.firstWhere((a) => a.id == id, orElse: () => avatarsList.first);

class MerchVariant {
  final List<String> colorName;
  final String hex;
  final List<String> images;
  const MerchVariant({
    required this.colorName,
    required this.hex,
    required this.images,
  });
}

class MerchItem {
  final String id;
  final String emoji;
  final List<String> name;
  final List<String> mat;
  final int price;
  final String imageUrl;
  final List<String> badge;
  final List<MerchVariant> variants;
  const MerchItem(
    this.id,
    this.emoji,
    this.name,
    this.mat,
    this.price,
    this.imageUrl, {
    this.badge = const ["Эко", "Eko", "Eco"],
    this.variants = const [],
  });
}

const List<MerchItem> coreMerch = [
  MerchItem(
    'tee',
    '👕',
    ["Футболка «UrbanHeatAI · Эко-дракон»", "«UrbanHeatAI · Eko-ajdar» futbolkasi", "“UrbanHeatAI · Eco Dragon” T-shirt"],
    ["органический хлопок, DTF-принт", "organik paxta, DTF-bosma", "organic cotton, DTF print"],
    650,
    'merch/tee-black-back.jpg',
    badge: ["Хит", "Xit", "Hit"],
    variants: [
      MerchVariant(
        colorName: ["Чёрный", "Qora", "Black"],
        hex: '#18181B',
        images: ['merch/tee-black-back.jpg', 'merch/tee-black-front.jpg'],
      ),
      MerchVariant(
        colorName: ["Белый", "Oq", "White"],
        hex: '#F8FAFC',
        images: ['merch/tee-white1-back.jpg', 'merch/tee-white1-front.jpg'],
      ),
    ],
  ),
  MerchItem(
    'tee_cyber',
    '⚡',
    ["Футболка «UrbanHeatAI · Cyber Edition»", "«UrbanHeatAI · Cyber Edition» futbolkasi", "“UrbanHeatAI · Cyber Edition” T-shirt"],
    ["органический хлопок, лимитированный принт", "organik paxta, cheklangan nashr", "organic cotton, limited print"],
    690,
    'merch/tee-white-back.jpg',
    badge: ["Новинка", "Yangi", "New"],
    variants: [
      MerchVariant(
        colorName: ["Белый", "Oq", "White"],
        hex: '#FFFFFF',
        images: ['merch/tee-white-back.jpg', 'merch/tee-white-front.jpg'],
      ),
      MerchVariant(
        colorName: ["Чёрный", "Qora", "Black"],
        hex: '#18181B',
        images: ['merch/tee-black-back.jpg', 'merch/tee-black-front.jpg'],
      ),
    ],
  ),
  MerchItem(
    'hoodie',
    '🧥',
    ["Худи «Хранитель тени»", "«Soya posboni» xudisi", "“Shade Keeper” Hoodie"],
    ["органический плотный хлопок", "organik qalin paxta", "heavy organic cotton"],
    850,
    'https://images.unsplash.com/photo-1556821840-3a63f95609a7?auto=format&fit=crop&w=600&q=80',
    badge: ["Хит", "Xit", "Hit"],
    variants: [
      MerchVariant(
        colorName: ["Чёрный", "Qora", "Black"],
        hex: '#18181B',
        images: [
          'https://images.unsplash.com/photo-1556821840-3a63f95609a7?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1509942774463-acf339cf87d5?auto=format&fit=crop&w=600&q=80',
        ],
      ),
      MerchVariant(
        colorName: ["Изумрудный", "Zumrad", "Emerald"],
        hex: '#1B5E20',
        images: [
          'https://images.unsplash.com/photo-1578681994506-b8f463449011?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1556821840-3a63f95609a7?auto=format&fit=crop&w=600&q=80',
        ],
      ),
      MerchVariant(
        colorName: ["Бежевый", "Bej", "Beige"],
        hex: '#D6C7B2',
        images: [
          'https://images.unsplash.com/photo-1620799140408-edc6dcb6d633?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1556821840-3a63f95609a7?auto=format&fit=crop&w=600&q=80',
        ],
      ),
    ],
  ),
  MerchItem(
    'bag',
    '👜',
    ["Шоппер из органического хлопка", "Organik paxta sumka", "Organic cotton tote"],
    ["органический хлопок Узбекистана", "O‘zbekiston organik paxtasi", "Uzbek organic cotton"],
    300,
    'https://images.unsplash.com/photo-1597484661643-2f5fef640dd1?auto=format&fit=crop&w=600&q=80',
    badge: ["Эко", "Eko", "Eco"],
    variants: [
      MerchVariant(
        colorName: ["Бежевый", "Bej", "Beige"],
        hex: '#E6DEC8',
        images: [
          'https://images.unsplash.com/photo-1597484661643-2f5fef640dd1?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1544816155-12df9643f363?auto=format&fit=crop&w=600&q=80',
        ],
      ),
      MerchVariant(
        colorName: ["Изумрудный", "Zumrad", "Emerald"],
        hex: '#1B5E20',
        images: [
          'https://images.unsplash.com/photo-1544816155-12df9643f363?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1597484661643-2f5fef640dd1?auto=format&fit=crop&w=600&q=80',
        ],
      ),
    ],
  ),
  MerchItem(
    'bottle',
    '🥤',
    ["Эко-термобутылка «Хранитель тени»", "«Soya posboni» termo idishi", "“Shade Keeper” Thermo Bottle"],
    ["нержавеющая сталь", "zanglamaydigan po‘lat", "stainless steel"],
    420,
    'https://images.unsplash.com/photo-1602143407151-7111542de6e8?auto=format&fit=crop&w=600&q=80',
    badge: ["Хит", "Xit", "Hit"],
    variants: [
      MerchVariant(
        colorName: ["Белый", "Oq", "White"],
        hex: '#F8FAFC',
        images: [
          'https://images.unsplash.com/photo-1602143407151-7111542de6e8?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1523362628745-0c100150b504?auto=format&fit=crop&w=600&q=80',
        ],
      ),
      MerchVariant(
        colorName: ["Чёрный", "Qora", "Black"],
        hex: '#18181B',
        images: [
          'https://images.unsplash.com/photo-1523362628745-0c100150b504?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1602143407151-7111542de6e8?auto=format&fit=crop&w=600&q=80',
        ],
      ),
    ],
  ),
  MerchItem(
    'cap',
    '🧢',
    ["Кепка из переработанного ПЭТ", "Qayta ishlangan PET kepka", "Recycled PET cap"],
    ["rPET ткань", "rPET mato", "rPET fabric"],
    450,
    'https://images.unsplash.com/photo-1588850561407-ed78c282e89b?auto=format&fit=crop&w=600&q=80',
    badge: ["Эко", "Eko", "Eco"],
    variants: [
      MerchVariant(
        colorName: ["Чёрный", "Qora", "Black"],
        hex: '#18181B',
        images: [
          'https://images.unsplash.com/photo-1588850561407-ed78c282e89b?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1575428652377-a2d80e2277fc?auto=format&fit=crop&w=600&q=80',
        ],
      ),
      MerchVariant(
        colorName: ["Бежевый", "Bej", "Beige"],
        hex: '#D6C7B2',
        images: [
          'https://images.unsplash.com/photo-1575428652377-a2d80e2277fc?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1588850561407-ed78c282e89b?auto=format&fit=crop&w=600&q=80',
        ],
      ),
    ],
  ),
  MerchItem(
    'note',
    '📓',
    ["Блокнот из вторичной бумаги", "Qayta ishlangan qog‘oz bloknot", "Recycled paper notebook"],
    ["100% вторичная бумага", "100% qayta ishlangan qog‘oz", "100% recycled paper"],
    180,
    'https://images.unsplash.com/photo-1531346878377-a5be20888e57?auto=format&fit=crop&w=600&q=80',
    badge: ["Эко", "Eko", "Eco"],
    variants: [
      MerchVariant(
        colorName: ["Бежевый", "Bej", "Beige"],
        hex: '#D6B48C',
        images: [
          'https://images.unsplash.com/photo-1531346878377-a5be20888e57?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1517842645767-c639042777db?auto=format&fit=crop&w=600&q=80',
        ],
      ),
      MerchVariant(
        colorName: ["Чёрный", "Qora", "Black"],
        hex: '#18181B',
        images: [
          'https://images.unsplash.com/photo-1517842645767-c639042777db?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1531346878377-a5be20888e57?auto=format&fit=crop&w=600&q=80',
        ],
      ),
    ],
  ),
  MerchItem(
    'pin',
    '📍',
    ["Значок из переработанных крышек", "Qayta ishlangan qopqoqdan nishon", "Pin from recycled caps"],
    ["переработанный HDPE", "qayta ishlangan HDPE", "recycled HDPE"],
    120,
    'https://images.unsplash.com/photo-1513519245088-0e12902e5a38?auto=format&fit=crop&w=600&q=80',
    badge: ["Эко", "Eko", "Eco"],
    variants: [
      MerchVariant(
        colorName: ["Изумрудный", "Zumrad", "Emerald"],
        hex: '#1F8A4C',
        images: [
          'https://images.unsplash.com/photo-1513519245088-0e12902e5a38?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1542601906990-b4d3fb778b09?auto=format&fit=crop&w=600&q=80',
        ],
      ),
      MerchVariant(
        colorName: ["Белый", "Oq", "White"],
        hex: '#F8FAFC',
        images: [
          'https://images.unsplash.com/photo-1542601906990-b4d3fb778b09?auto=format&fit=crop&w=600&q=80',
          'https://images.unsplash.com/photo-1513519245088-0e12902e5a38?auto=format&fit=crop&w=600&q=80',
        ],
      ),
    ],
  ),
  MerchItem(
    'pencil',
    '✏️',
    ["Растущий карандаш «UrbanHeatAI»", "«UrbanHeatAI» urug‘li qalami", "“UrbanHeatAI” Seed Pencil"],
    ["дерево и капсула с семенами базилика", "yog‘och va rayhon urug‘i kapsulasi", "wood and basil seed capsule"],
    90,
    'merch/pencil.jpg',
    badge: ["Эко", "Eko", "Eco"],
    variants: [
      MerchVariant(
        colorName: ["Натуральный", "Tabiiy", "Natural"],
        hex: '#D6B48C',
        images: [
          'merch/pencil.jpg',
          'https://images.unsplash.com/photo-1513542789411-b6a5d4f31634?auto=format&fit=crop&w=600&q=80',
        ],
      ),
      MerchVariant(
        colorName: ["Изумрудный", "Zumrad", "Emerald"],
        hex: '#1F8A4C',
        images: [
          'https://images.unsplash.com/photo-1513542789411-b6a5d4f31634?auto=format&fit=crop&w=600&q=80',
          'merch/pencil.jpg',
        ],
      ),
    ],
  ),
];

const Map<String, List<MerchItem>> seasonMerch = {
  'winter': [
    MerchItem(
      'scarf',
      '🧣',
      ["Шарф «UrbanHeatAI»", "«UrbanHeatAI» sharfi", "“UrbanHeatAI” Wool Scarf"],
      ["вторичная шерсть с вышивкой логотипа", "logotipli qayta ishlangan jun", "recycled wool with embroidered logo"],
      700,
      'merch/scarf.jpg',
      badge: ["Хит", "Xit", "Hit"],
      variants: [
        MerchVariant(
          colorName: ["Изумрудный", "Zumrad", "Emerald"],
          hex: '#0F5A40',
          images: [
            'merch/scarf.jpg',
            'https://images.unsplash.com/photo-1520903920243-00d872a2d1c9?auto=format&fit=crop&w=600&q=80',
          ],
        ),
        MerchVariant(
          colorName: ["Бежевый", "Bej", "Beige"],
          hex: '#D6C7B2',
          images: [
            'https://images.unsplash.com/photo-1520903920243-00d872a2d1c9?auto=format&fit=crop&w=600&q=80',
            'merch/scarf.jpg',
          ],
        ),
      ],
    ),
    MerchItem(
      'toy',
      '🎄',
      ["Ёлочная игрушка из крышек", "Qopqoqdan archa o‘yinchog‘i", "Tree ornament from caps"],
      ["переработанный HDPE", "qayta ishlangan HDPE", "recycled HDPE"],
      220,
      'https://images.unsplash.com/photo-1513519245088-0e12902e5a38?auto=format&fit=crop&w=600&q=80',
      badge: ["Эко", "Eko", "Eco"],
      variants: [
        MerchVariant(
          colorName: ["Изумрудный", "Zumrad", "Emerald"],
          hex: '#1B5E20',
          images: [
            'https://images.unsplash.com/photo-1513519245088-0e12902e5a38?auto=format&fit=crop&w=600&q=80',
            'https://images.unsplash.com/photo-1542601906990-b4d3fb778b09?auto=format&fit=crop&w=600&q=80',
          ],
        ),
      ],
    ),
  ],
  'spring': [
    MerchItem(
      'seeds',
      '🌱',
      ["Набор семян «Тень Ташкента»", "«Toshkent soyasi» urug‘ to‘plami", "“Tashkent Shade” seed kit"],
      ["крафт-бумага", "kraft qog‘oz", "kraft paper"],
      250,
      'https://images.unsplash.com/photo-1591857177580-dc82b9ac4e1e?auto=format&fit=crop&w=600&q=80',
      badge: ["Эко", "Eko", "Eco"],
      variants: [
        MerchVariant(
          colorName: ["Бежевый", "Bej", "Beige"],
          hex: '#D6B48C',
          images: [
            'https://images.unsplash.com/photo-1591857177580-dc82b9ac4e1e?auto=format&fit=crop&w=600&q=80',
            'https://images.unsplash.com/photo-1466692476868-aef1dfb1e735?auto=format&fit=crop&w=600&q=80',
          ],
        ),
      ],
    ),
    MerchItem(
      'navpin',
      '🌷',
      ["Значок «Навруз»", "«Navro‘z» nishoni", "Navruz pin"],
      ["переработанный HDPE", "qayta ishlangan HDPE", "recycled HDPE"],
      150,
      'https://images.unsplash.com/photo-1513519245088-0e12902e5a38?auto=format&fit=crop&w=600&q=80',
      badge: ["Эко", "Eko", "Eco"],
      variants: [
        MerchVariant(
          colorName: ["Изумрудный", "Zumrad", "Emerald"],
          hex: '#1F8A4C',
          images: [
            'https://images.unsplash.com/photo-1513519245088-0e12902e5a38?auto=format&fit=crop&w=600&q=80',
            'https://images.unsplash.com/photo-1502082553048-f009c37129b9?auto=format&fit=crop&w=600&q=80',
          ],
        ),
      ],
    ),
  ],
  'summer': [
    MerchItem(
      'panama',
      '👒',
      ["Панама из льна", "Zig‘ir panama", "Linen bucket hat"],
      ["лён", "zig‘ir", "linen"],
      500,
      'https://images.unsplash.com/photo-1575428652377-a2d80e2277fc?auto=format&fit=crop&w=600&q=80',
      badge: ["Хит", "Xit", "Hit"],
      variants: [
        MerchVariant(
          colorName: ["Бежевый", "Bej", "Beige"],
          hex: '#E6DEC8',
          images: [
            'https://images.unsplash.com/photo-1575428652377-a2d80e2277fc?auto=format&fit=crop&w=600&q=80',
            'https://images.unsplash.com/photo-1588850561407-ed78c282e89b?auto=format&fit=crop&w=600&q=80',
          ],
        ),
      ],
    ),
    MerchItem(
      'fan',
      '🪭',
      ["Веер из бамбука", "Bambuk yelpig‘ich", "Bamboo fan"],
      ["бамбук", "bambuk", "bamboo"],
      200,
      'https://images.unsplash.com/photo-1542601906990-b4d3fb778b09?auto=format&fit=crop&w=600&q=80',
      badge: ["Эко", "Eko", "Eco"],
      variants: [
        MerchVariant(
          colorName: ["Натуральный", "Tabiiy", "Natural"],
          hex: '#D6B48C',
          images: [
            'https://images.unsplash.com/photo-1542601906990-b4d3fb778b09?auto=format&fit=crop&w=600&q=80',
            'https://images.unsplash.com/photo-1502082553048-f009c37129b9?auto=format&fit=crop&w=600&q=80',
          ],
        ),
      ],
    ),
  ],
  'autumn': [
    MerchItem(
      'sleeve',
      '☕',
      ["Чехол для кружки из фетра rPET", "rPET fetr krujka g‘ilofi", "rPET felt cup sleeve"],
      ["фетр из ПЭТ", "PET fetr", "PET felt"],
      180,
      'https://images.unsplash.com/photo-1514228742587-6b1558fcca3d?auto=format&fit=crop&w=600&q=80',
      badge: ["Эко", "Eko", "Eco"],
      variants: [
        MerchVariant(
          colorName: ["Изумрудный", "Zumrad", "Emerald"],
          hex: '#1F8A4C',
          images: [
            'https://images.unsplash.com/photo-1514228742587-6b1558fcca3d?auto=format&fit=crop&w=600&q=80',
            'https://images.unsplash.com/photo-1531346878377-a5be20888e57?auto=format&fit=crop&w=600&q=80',
          ],
        ),
      ],
    ),
    MerchItem(
      'leafpin',
      '🍂',
      ["Значок «Листопад»", "«Xazonrezgi» nishoni", "Leaf-fall pin"],
      ["переработанный HDPE", "qayta ishlangan HDPE", "recycled HDPE"],
      150,
      'https://images.unsplash.com/photo-1513519245088-0e12902e5a38?auto=format&fit=crop&w=600&q=80',
      badge: ["Эко", "Eko", "Eco"],
      variants: [
        MerchVariant(
          colorName: ["Бежевый", "Bej", "Beige"],
          hex: '#D6B48C',
          images: [
            'https://images.unsplash.com/photo-1513519245088-0e12902e5a38?auto=format&fit=crop&w=600&q=80',
            'https://images.unsplash.com/photo-1542601906990-b4d3fb778b09?auto=format&fit=crop&w=600&q=80',
          ],
        ),
      ],
    ),
  ],
};

class RecycleKind {
  final String id;
  final String key;
  final int rate;
  const RecycleKind(this.id, this.key, this.rate);
}

const List<RecycleKind> recycleKinds = [
  RecycleKind('pet', 'rc_pet', 8),
  RecycleKind('caps', 'rc_caps', 15),
  RecycleKind('paper', 'rc_paper', 4),
  RecycleKind('alu', 'rc_alu', 12),
  RecycleKind('tex', 'rc_tex', 6),
];

const List<List<String>> dropOffPoints = [
  ["Эко-пункт Чорсу", "Chorsu eko-punkti", "Chorsu eco point"],
  ["Эко-пункт Юнусабад-4", "Yunusobod-4 eko-punkti", "Yunusobod-4 eco point"],
  ["Эко-пункт Чиланзар-9", "Chilonzor-9 eko-punkti", "Chilonzor-9 eco point"],
  ["Мобильный пункт на акции", "Aksiyadagi mobil punkt", "Mobile point at events"],
];

class DemoPerson {
  final String name;
  final int district;
  final int trees;
  final String avatar;
  const DemoPerson(this.name, this.district, this.trees, this.avatar);
}

const List<DemoPerson> demoPeople = [
  DemoPerson("Madina Yusupova", 7, 412, 'peacock'),
  DemoPerson("Aziz Karimov", 3, 356, 'leopard'),
  DemoPerson("Dilnoza Rahimova", 5, 240, 'owl'),
  DemoPerson("Timur Ahmedov", 8, 187, 'tree'),
  DemoPerson("Sevara Nazarova", 6, 133, 'bee'),
  DemoPerson("Behzod Tursunov", 4, 96, 'hedge'),
  DemoPerson("Nigora Aliyeva", 2, 71, 'sun'),
  DemoPerson("Jasur Ismoilov", 10, 48, 'leaf'),
  DemoPerson("Kamila Hasanova", 0, 29, 'drop'),
  DemoPerson("Otabek Sobirov", 9, 14, 'sprout'),
  DemoPerson("Lola Mirzayeva", 1, 7, 'bug'),
  DemoPerson("Shahzod Ergashev", 11, 3, 'sprout'),
];

class OrgModel {
  final String id;
  final dynamic name;
  final String type;
  final int district;
  final int score;
  final int members;
  final int trees;
  final List<List<double>>? polygon;
  final int? area;

  const OrgModel({
    required this.id,
    required this.name,
    required this.type,
    required this.district,
    required this.score,
    required this.members,
    required this.trees,
    this.polygon,
    this.area,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'd': district,
        'score': score,
        'members': members,
        'trees': trees,
        if (polygon != null) 'polygon': polygon,
        if (area != null) 'area': area,
      };

  factory OrgModel.fromJson(Map<String, dynamic> j) => OrgModel(
        id: j['id'] as String,
        name: j['name'],
        type: j['type'] as String,
        district: (j['d'] as num).toInt(),
        score: (j['score'] as num).toInt(),
        members: (j['members'] as num).toInt(),
        trees: (j['trees'] as num).toInt(),
        polygon: (j['polygon'] as List?)
            ?.map((p) => (p as List).map((v) => (v as num).toDouble()).toList())
            .toList(),
        area: (j['area'] as num?)?.toInt(),
      );
}

const List<OrgModel> demoOrgs = [
  OrgModel(id: 'o1', name: ["Школа №64", "64-maktab", "School No. 64"], type: 'school', district: 7, score: 1840, members: 126, trees: 212),
  OrgModel(id: 'o2', name: ["ООО «Зелёный двор»", "«Yashil hovli» MChJ", "Green Yard LLC"], type: 'company', district: 3, score: 1510, members: 48, trees: 175),
  OrgModel(id: 'o3', name: ["Махалля «Навбахор»", "«Navbahor» mahallasi", "Navbahor Mahalla"], type: 'mahalla', district: 5, score: 1290, members: 210, trees: 140),
  OrgModel(id: 'o4', name: ["Лицей «Ёшлик»", "«Yoshlik» litseyi", "Yoshlik Lyceum"], type: 'school', district: 8, score: 980, members: 87, trees: 101),
  OrgModel(id: 'o5', name: ["Текстильная фабрика «Пахта»", "«Paxta» to‘qimachilik fabrikasi", "Paxta Textile Factory"], type: 'company', district: 4, score: 760, members: 64, trees: 83),
  OrgModel(id: 'o6', name: ["Колледж строительства", "Qurilish kolleji", "Construction College"], type: 'school', district: 9, score: 540, members: 41, trees: 57),
];

class EventModel {
  final String id;
  final String date;
  final int district;
  final dynamic name;
  final int slots;
  final int taken;
  final int reward;

  const EventModel({
    required this.id,
    required this.date,
    required this.district,
    required this.name,
    required this.slots,
    required this.taken,
    required this.reward,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'd': district,
        'n': name,
        'slots': slots,
        'taken': taken,
        'rew': reward,
      };

  factory EventModel.fromJson(Map<String, dynamic> j) => EventModel(
        id: j['id'] as String,
        date: j['date'] as String,
        district: (j['d'] as num).toInt(),
        name: j['n'],
        slots: (j['slots'] as num).toInt(),
        taken: (j['taken'] as num).toInt(),
        reward: (j['rew'] as num).toInt(),
      );
}

const List<EventModel> demoEvents = [
  EventModel(id: 'e1', date: '2026-12-06', district: 7, name: ["Мульчирование и утепление саженцев", "Ko‘chatlarni mulchalash va isitish", "Mulching and insulating saplings"], slots: 20, taken: 13, reward: 30),
  EventModel(id: 'e2', date: '2026-12-13', district: 5, name: ["Сбор пластиковых крышек для значков", "Nishonlar uchun plastik qopqoq yig‘ish", "Collecting plastic caps for pins"], slots: 30, taken: 17, reward: 25),
  EventModel(id: 'e3', date: '2026-12-20', district: 2, name: ["Побелка стволов и обрезка сухих веток", "Tanalarni oqlash va quruq shoxlarni kesish", "Whitewashing trunks and pruning dead wood"], slots: 15, taken: 6, reward: 30),
  EventModel(id: 'e4', date: '2027-02-21', district: 4, name: ["Подготовка посадочных ям к весне", "Bahorga ekish chuqurlarini tayyorlash", "Digging planting pits for spring"], slots: 25, taken: 4, reward: 40),
  EventModel(id: 'e5', date: '2027-03-07', district: 9, name: ["Весенний хашар: 200 деревьев", "Bahorgi hashar: 200 daraxt", "Spring hashar: 200 trees"], slots: 80, taken: 22, reward: 60),
];

class DemoReview {
  final String name;
  final int stars;
  final List<String> text;
  final String date;
  const DemoReview(this.name, this.stars, this.text, this.date);
}

const List<DemoReview> demoReviews = [
  DemoReview("Malika S.", 5, ["Теперь весь класс соревнуется, кто больше посадит. Серийчик — отличная идея!", "Endi butun sinf kim ko‘proq ekishini musobaqa qilmoqda. Seriyacha — zo‘r g‘oya!", "Now our whole class competes to plant more. The streak sprout is a great idea!"], "2026-11-28"),
  DemoReview("Rustam K.", 4, ["Тепловая карта наглядная, хочется больше видов растений в подборе.", "Issiqlik xaritasi tushunarli, ko‘proq o‘simlik turlari bo‘lsa yaxshi.", "The heat map is clear; I’d like more plant species in the picker."], "2026-11-24"),
  DemoReview("Feruza A.", 5, ["Показала родителям 3D «До/После» — сразу согласились на хашар во дворе.", "Ota-onamga 3D «Oldin/Keyin»ni ko‘rsatdim — darhol hovlida hasharga rozi bo‘lishdi.", "Showed my parents the 3D Before/After — they agreed to a yard hashar right away."], "2026-11-20"),
  DemoReview("Bobur T.", 3, ["Идея классная, но хочется общий рейтинг с друзьями онлайн.", "G‘oya ajoyib, lekin do‘stlar bilan onlayn reyting kerak.", "Great idea, but I want an online leaderboard with friends."], "2026-11-15"),
  DemoReview("Nodira Q.", 5, ["Биолог подсказал, почему желтеет вяз. Полезно!", "Biolog qayrag‘och nega sarg‘ayayotganini aytdi. Foydali!", "The Biologist explained why my elm was yellowing. Useful!"], "2026-11-10"),
];

class SpeciesInfo {
  final String id;
  final String kind;
  final List<String> name;
  final int drought;
  final double maxPh;
  final List<String> textures;
  final bool saltTolerant;
  final bool needsIrrigation;
  final String shape;
  final Color color;
  final int bonus;

  const SpeciesInfo({
    required this.id,
    required this.kind,
    required this.name,
    required this.drought,
    required this.maxPh,
    required this.textures,
    this.saltTolerant = false,
    this.needsIrrigation = false,
    required this.shape,
    required this.color,
    required this.bonus,
  });
}

const List<SpeciesInfo> speciesCatalog = [
  SpeciesInfo(id: 'elm', kind: 'tree', name: ["Вяз мелколистный", "Mayda bargli qayrag‘och", "Siberian elm"], drought: 3, maxPh: 9, textures: ['sand', 'loam', 'clay'], saltTolerant: true, shape: 'round', color: Color(0xFF3F8F3F), bonus: 5),
  SpeciesInfo(id: 'gled', kind: 'tree', name: ["Гледичия", "Gledichiya", "Honey locust"], drought: 3, maxPh: 8.8, textures: ['sand', 'loam'], saltTolerant: true, shape: 'feather', color: Color(0xFF7CB342), bonus: 4),
  SpeciesInfo(id: 'soph', kind: 'tree', name: ["Софора японская", "Yapon soforasi", "Japanese pagoda tree"], drought: 2, maxPh: 8.5, textures: ['loam', 'clay'], shape: 'round', color: Color(0xFF4F9D4A), bonus: 3),
  SpeciesInfo(id: 'plane', kind: 'tree', name: ["Платан восточный (чинара)", "Sharq chinori", "Oriental plane"], drought: 1, maxPh: 8.2, textures: ['loam', 'clay'], needsIrrigation: true, shape: 'wide', color: Color(0xFF2F7D32), bonus: 4),
  SpeciesInfo(id: 'rob', kind: 'tree', name: ["Робиния (белая акация)", "Oq akatsiya", "Black locust"], drought: 3, maxPh: 8.5, textures: ['sand', 'loam'], shape: 'feather', color: Color(0xFF8BC34A), bonus: 2),
  SpeciesInfo(id: 'mul', kind: 'tree', name: ["Шелковица белая", "Oq tut", "White mulberry"], drought: 2, maxPh: 8.5, textures: ['sand', 'loam', 'clay'], shape: 'wide', color: Color(0xFF43A047), bonus: 2),
  SpeciesInfo(id: 'cat', kind: 'tree', name: ["Катальпа", "Katalpa", "Catalpa"], drought: 2, maxPh: 8.0, textures: ['loam'], needsIrrigation: true, shape: 'wide', color: Color(0xFF66BB6A), bonus: 1),
  SpeciesInfo(id: 'ash', kind: 'tree', name: ["Ясень", "Shumtol", "Ash"], drought: 2, maxPh: 8.5, textures: ['loam', 'clay'], shape: 'round', color: Color(0xFF558B2F), bonus: 1),
  SpeciesInfo(id: 'pop', kind: 'tree', name: ["Тополь Болле", "Bolle teragi", "Bolle’s poplar"], drought: 1, maxPh: 8.5, textures: ['sand', 'loam'], needsIrrigation: true, shape: 'column', color: Color(0xFF689F38), bonus: 2),
  SpeciesInfo(id: 'tam', kind: 'shrub', name: ["Тамарикс", "Yulg‘un", "Tamarisk"], drought: 3, maxPh: 9.5, textures: ['sand', 'loam', 'clay'], saltTolerant: true, shape: 'round', color: Color(0xFF9CCC65), bonus: 3),
  SpeciesInfo(id: 'ola', kind: 'shrub', name: ["Лох узколистный", "Jiyda", "Russian olive"], drought: 3, maxPh: 9.0, textures: ['sand', 'loam'], saltTolerant: true, shape: 'round', color: Color(0xFFA5B8A0), bonus: 3),
  SpeciesInfo(id: 'jun', kind: 'shrub', name: ["Можжевельник", "Archa", "Juniper"], drought: 3, maxPh: 8.8, textures: ['sand', 'loam'], shape: 'column', color: Color(0xFF2E7D5B), bonus: 2),
  SpeciesInfo(id: 'priv', kind: 'shrub', name: ["Бирючина", "Ligustrum", "Privet"], drought: 2, maxPh: 8.5, textures: ['loam', 'clay'], shape: 'round', color: Color(0xFF388E3C), bonus: 1),
  SpeciesInfo(id: 'rose', kind: 'shrub', name: ["Шиповник", "Na’matak", "Dog rose"], drought: 2, maxPh: 8.5, textures: ['sand', 'loam', 'clay'], shape: 'round', color: Color(0xFF7CB342), bonus: 1),
];

class TaskDef {
  final int reward;
  final String mode;
  final bool countsAsTree;
  const TaskDef(this.reward, this.mode, {this.countsAsTree = false});
}

const Map<String, TaskDef> taskDefs = {
  't_plant': TaskDef(50, 'insp', countsAsTree: true),
  't_clean': TaskDef(20, 'insp'),
  't_white': TaskDef(12, 'insp'),
  't_leaf': TaskDef(8, 'bio'),
  't_shade': TaskDef(10, 'bio'),
  't_water': TaskDef(10, 'adv'),
  't_mulch': TaskDef(15, 'adv'),
};
