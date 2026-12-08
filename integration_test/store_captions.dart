// Mağaza görsellerinin başlıkları: her görselin gerçekten gösterdiği ekrana
// göre (Ana Sayfa: merkezin kısa tanıtımı; Keşfet; Detay / Oyun / Araç /
// Sonuç: kabuğun öne çıkardığı oyunun ya da aracın adı ve tanıtımı).
import 'package:studio_core/core/strings.dart';
import 'package:studio_core/redesign/rd_design.dart' show T;

/// Oyun sonucu ekranı (süre, yıldız, puan kutuları).
const _gameResult = <String>[
  'Süreni ve puanını gör',
  'See your time and score',
  'Sieh deine Zeit und Punkte',
  'Mira tu tiempo y tu puntuación',
  'Voyez votre temps et votre score',
  'شاهد وقتك ونقاطك',
  'زمان و امتیازت را ببین',
  'ראו את הזמן והניקוד שלכם',
  'اپنا وقت اور اسکور دیکھیں',
  'Смотрите своё время и очки',
  'Дивіться свій час і очки',
  'Zobacz swój czas i wynik',
  'Podívej se na svůj čas a skóre',
  'Vezi-ți timpul și scorul',
  'Nézd meg az idődet és a pontszámodat',
  'Δες τον χρόνο και τη βαθμολογία σου',
  'Guarda il tuo tempo e il punteggio',
  'Veja seu tempo e sua pontuação',
  'Bekijk je tijd en score',
  'Se din tid och poäng',
  'Se din tid og dine point',
  'Se tiden og poengene dine',
  'Katso aikasi ja pisteesi',
  'タイムとスコアをチェック',
  '시간과 점수를 확인하세요',
  '查看你的用时和得分',
  'अपना समय और स्कोर देखें',
  'আপনার সময় ও স্কোর দেখুন',
  'Lihat waktu dan skormu',
  'Lihat masa dan skor anda',
  'ดูเวลาและคะแนนของคุณ',
  'Xem thời gian và điểm số của bạn',
  'Tingnan ang iyong oras at iskor',
];

/// Başlık iki satırda okunaklı kalsın: uzun metinde önce ":" / ";" öncesi
/// ilk bölüm, o da sığmazsa yedek metin.
String _short(String text, String fallback, {int max = 60}) {
  final t = text.trim();
  if (t.isNotEmpty && t.runes.length <= max) return t;
  final head = t.split(RegExp(r'[:;：；]')).first.trim();
  if (head.isNotEmpty && head.runes.length <= max) return head;
  return fallback;
}

/// "Ad · tanıtım"; uzunsa "Ad · tanıtımın ilk bölümü", o da uzunsa tanıtım ya da ad.
String _join(String name, String tagline, {int max = 50}) {
  final tag = tagline.trim();
  if (tag.isEmpty || tag == name.trim()) return name;
  final head = tag.split(RegExp(r'[:;：；]')).first.trim();
  for (final c in ['$name · $tag', '$name · $head', tag, head]) {
    if (c.runes.length <= max) return c;
  }
  return name;
}

/// Oyun merkezi: ekran adı -> başlık (home, explore, detail, play, result).
Map<String, String> storeGameCaptions(String lang, {required String hubTagline, required String game, required String gameTagline, String hubTitle = ''}) => {
      'home': _short(hubTagline, hubTitle.isEmpty ? hubTagline : hubTitle),
      'explore': const T('Tüm oyunları keşfet', 'Discover all games').of(lang),
      'detail': game,
      'play': _join(game, gameTagline),
      'result': Strings.pick(_gameResult, lang),
    };

/// Uygulama merkezi: ekran adı -> başlık (home, detail, tool, explore, result).
Map<String, String> storeAppCaptions(String lang, {required String hubTagline, required String tool, required String toolTagline, String hubTitle = ''}) => {
      'home': _short(hubTagline, hubTitle.isEmpty ? hubTagline : hubTitle),
      'detail': tool,
      'tool': _join(tool, toolTagline),
      'explore': const T('Tüm araçları keşfet, favorilerine ekle', 'Discover all tools, add favourites').of(lang),
      'result': const T('Çevrimdışı, hızlı ve sade araçlar', 'Offline, fast and simple tools').of(lang),
    };
