import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;


import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// =============================================================================
//  OCULA - Монгол дохионы хэл сурах апп
//  Бүх дэлгэц жинхэнэ Flutter widget-ээр хийгдсэн (зураг ашиглаагүй).
// =============================================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  prefs = await SharedPreferences.getInstance();
  Auth.restore();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  ));
  runApp(const OculaApp());
}

// ---------------------------------------------------------------------------
//  Өнгө, текстийн загвар
// ---------------------------------------------------------------------------
class C {
  static const bg = Color(0xFFFFF8F5);
  static const ink = Color(0xFF4A3A7C);
  static const inkSoft = Color(0xFF8A7FA8);
  static const primary = Color(0xFFB9A4E6);
  static const lavender = Color(0xFFEAE3FA);
  static const pink = Color(0xFFF8DCE7);
  static const blue = Color(0xFFDCE7F8);
  static const good = Color(0xFF4FB286);
  static const goodBg = Color(0xFFE0F4EB);
  static const bad = Color(0xFFDE6B86);
  static const badBg = Color(0xFFFBE3E9);
}

TextStyle ts(double size,
        {FontWeight w = FontWeight.w700,
        Color c = C.ink,
        double? h,
        double? ls}) =>
    TextStyle(
        fontSize: size, fontWeight: w, color: c, height: h, letterSpacing: ls);

BoxDecoration cardDeco(
        {Color color = Colors.white, double r = 22, bool shadow = true}) =>
    BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(r),
      boxShadow: shadow
          ? [
              BoxShadow(
                color: const Color(0xFF7C61B6).withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ]
          : null,
    );

void push(BuildContext c, Widget page) =>
    Navigator.of(c).push(MaterialPageRoute(builder: (_) => page));

void toast(BuildContext c, String msg) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg, style: ts(14, c: Colors.white, w: FontWeight.w600)),
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.ink,
      duration: const Duration(milliseconds: 1800),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ));
}

void buzz() {
  if (app.haptics) HapticFeedback.selectionClick();
}

Future<bool> confirmDialog(
    BuildContext context, String title, String msg, String ok) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(title, style: ts(20)),
      content: Text(msg, style: ts(14, w: FontWeight.w500, c: C.inkSoft)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text('Болих', style: ts(14, c: C.inkSoft)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ok, style: ts(14)),
        ),
      ],
    ),
  );
  return r ?? false;
}

// ---------------------------------------------------------------------------
//  Өгөгдөл
// ---------------------------------------------------------------------------
class Category {
  const Category(this.id, this.title, this.icon, this.color, this.blurb);
  final String id;
  final String title;
  final IconData icon;
  final Color color;
  final String blurb;
}

const categories = <Category>[
  Category('alpha', 'Монгол цагаан толгой', Icons.abc_rounded, C.lavender,
      'Үсэг бүрийн дохио'),
  Category('greet', 'Мэндчилгээ', Icons.waving_hand_rounded, C.pink,
      'Өдөр тутмын мэндчилгээ'),
  Category('daily', 'Өдөр тутмын хэрэглээ', Icons.local_cafe_rounded, C.blue,
      'Хоол, ундаа, гэр ахуй'),
  Category('family', 'Гэр бүл', Icons.home_rounded, Color(0xFFF3DDF0),
      'Хамгийн дотны хүмүүс'),
];

Category catOf(String id) => categories.firstWhere((c) => c.id == id);

class Sign {
  const Sign(this.id, this.word, this.catId, this.meaning, this.emoji,
      this.hint, this.example);
  final String id;
  final String word;
  final String catId;
  final String meaning;
  final String emoji;
  final String hint;
  final String example;
}

const _core = <Sign>[
  // Мэндчилгээ
  Sign('g1', 'Сайн уу', 'greet', 'Мэндчилгээний үг', '👋',
      'Гараа дээш өргөөд хөнгөн даллана.',
      'Сайн уу, чамтай танилцахад таатай байна.'),
  Sign('g2', 'Баярлалаа', 'greet', 'Талархлаа илэрхийлэх', '🙏',
      'Хуруунуудаа хамтад нь аманд ойртуулж, урагш уулзуулна.',
      'Тусалсанд маш их баярлалаа.'),
  Sign('g3', 'Баяртай', 'greet', 'Үдэлтийн үг', '🚶',
      'Алгаа нээгээд гараа хоёр тийш хөдөлгөнө.',
      'Маргааш уулзъя, баяртай.'),
  Sign('g4', 'Өглөөний мэнд', 'greet', 'Өглөөний мэндчилгээ', '🌅',
      'Гараа духан дээрээс дээш өргөж, нар мандахыг дүрсэлнэ.',
      'Өглөөний мэнд, сайхан нойрсов уу?'),
  Sign('g5', 'Уучлаарай', 'greet', 'Өршөөл хүсэх', '🙇',
      'Нударгаа цээжин дээр дугуй хөдөлгөнө.', 'Хоцорсонд уучлаарай.'),
  Sign('g6', 'Тавтай морил', 'greet', 'Угтах үг', '🤝',
      'Хоёр гараа урагш дэлгээд өөрлүүгээ татна.',
      'Манай гэрт тавтай морилно уу.'),
  // Өдөр тутмын хэрэглээ
  Sign('d1', 'Ус', 'daily', 'Уух зүйл', '💧',
      'Гурван хуруугаараа «W» үсэг үүсгээд аманд ойртуулна.',
      'Надад ус өгөөч.'),
  Sign('d2', 'Хоол', 'daily', 'Идэх зүйл', '🍲',
      'Хуруунуудаа нийлүүлээд аманд хэд хэдэн удаа ойртуулна.',
      'Хоол идэх цаг боллоо.'),
  Sign('d3', 'Тусламж', 'daily', 'Тусламж хүсэх', '🆘',
      'Нэг гарын алгыг нөгөө гарын нударгаар дээш өргөнө.',
      'Надад тусламж хэрэгтэй байна.'),
  Sign('d4', 'Унтах', 'daily', 'Амрах, нойрсох', '😴',
      'Алгаа хацар дээрээ наагаад толгойгоо хазайлгана.',
      'Би одоо унтах гэж байна.'),
  Sign('d5', 'Цай', 'daily', 'Халуун ундаа', '🍵',
      'Нэг гараар аяга барьж, нөгөөгөөр хутгах хөдөлгөөн хийнэ.',
      'Танд цай хийж өгье.'),
  Sign('d6', 'Сургууль', 'daily', 'Суралцах газар', '🏫',
      'Алгаа хоёр удаа алгадаж, дараа нь дээвэр дүрсэлнэ.',
      'Би сургуульд явж байна.'),
  Sign('d7', 'Ажил', 'daily', 'Хөдөлмөр', '💼',
      'Хоёр нударгаа бие биен дээр нь хэд тогшино.',
      'Өнөөдөр ажил их байна.'),
  // Гэр бүл
  Sign('f1', 'Гэр бүл', 'family', 'Хамгийн дотны хүмүүс', '🏡',
      'Хоёр гараараа дугуй зурж, бүгдийг тойруулна.',
      'Миний гэр бүл их дулаахан.'),
  Sign('f2', 'Ээж', 'family', 'Эх', '👩',
      'Нээлттэй алгаа эрүүндээ хоёр удаа хүргэнэ.',
      'Ээж маань хоол хийж байна.'),
  Sign('f3', 'Аав', 'family', 'Эцэг', '👨',
      'Нээлттэй алгаа духандаа хоёр удаа хүргэнэ.', 'Аав ажлаасаа ирлээ.'),
  Sign('f4', 'Ах', 'family', 'Эрэгтэй ах', '🧑',
      'Нударгаа өргөөд гараа дээш татна.', 'Миний ах их өндөр.'),
  Sign('f5', 'Эгч', 'family', 'Эмэгтэй эгч', '👩‍🦰',
      'Хуруугаараа хацрыг мялааж, дараа нь гараа дээш татна.',
      'Эгч надад ном өгсөн.'),
  Sign('f6', 'Охин', 'family', 'Охин хүүхэд', '👧',
      'Эрхий хуруугаараа хацрыг дагуулан доош татна.',
      'Манай охин сургуульд сурдаг.'),
  Sign('f7', 'Хүү', 'family', 'Хөвгүүн хүүхэд', '👦',
      'Эрхий хуруугаараа духыг товшоод гараа доош буулгана.',
      'Манай хүү футбол тоглож байна.'),
];

const _alphabet = 'АБВГДЕЁЖЗИЙКЛМНОӨПРСТУҮФХЦЧШЩЪЫЬЭЮЯ';

final List<Sign> allSigns = [
  ..._core,
  for (final ch in _alphabet.split(''))
    Sign('l_$ch', ch, 'alpha', 'Монгол цагаан толгойн үсэг', '🔤',
        '«$ch» үсгийн дохиог хуруугаараа дүрсэл.',
        '«$ch» үсгээр эхэлсэн үгийг дохиогоор үзүүлье.'),
];

List<Sign> signsOf(String catId) =>
    allSigns.where((s) => s.catId == catId).toList();

List<Sign> get wordSigns => allSigns.where((s) => s.catId != 'alpha').toList();

// ---------------------------------------------------------------------------
//  Аппын төлөв
// ---------------------------------------------------------------------------
class HistoryItem {
  HistoryItem(this.title, this.when);
  final String title;
  final DateTime when;

  String get label {
    final now = DateTime.now();
    final d0 = DateTime(now.year, now.month, now.day);
    final d1 = DateTime(when.year, when.month, when.day);
    final diff = d0.difference(d1).inDays;
    if (diff <= 0) {
      return 'Өнөөдөр ${when.hour.toString().padLeft(2, '0')}:${when.minute.toString().padLeft(2, '0')}';
    }
    if (diff == 1) return 'Өчигдөр';
    return '$diff өдрийн өмнө';
  }
}

late SharedPreferences prefs;

// ---------------------------------------------------------------------------
//  Бүртгэл / нэвтрэлт (энэ төхөөрөмж дээр хадгалагдана)
// ---------------------------------------------------------------------------
class Auth {
  static Map<String, dynamic> _users() {
    final raw = prefs.getString('users');
    if (raw == null) return {};
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  static Future<void> _saveUsers(Map<String, dynamic> m) =>
      prefs.setString('users', jsonEncode(m));

  static String _hash(String salt, String pass) =>
      sha256.convert(utf8.encode('$salt:$pass')).toString();

  static String normalize(String s) => s.trim().toLowerCase();

  static Future<String?> register(String name, String id, String pass) async {
    final key = normalize(id);
    final users = _users();
    if (users.containsKey(key)) {
      return 'Энэ нэвтрэх нэр бүртгэлтэй байна. Нэвтрэх хэсгээр орно уу.';
    }
    final r = math.Random.secure();
    final salt = List.generate(12, (_) => r.nextInt(36).toRadixString(36)).join();
    users[key] = {'name': name.trim(), 'salt': salt, 'hash': _hash(salt, pass)};
    await _saveUsers(users);
    await prefs.setString('session', key);
    app.loadFor(key, name.trim());
    return null;
  }

  static Future<String?> login(String id, String pass) async {
    final key = normalize(id);
    final u = _users()[key];
    if (u == null) return 'Ийм бүртгэл олдсонгүй. Эхлээд бүртгүүлнэ үү.';
    final m = Map<String, dynamic>.from(u as Map);
    if (_hash(m['salt'] as String, pass) != m['hash']) {
      return 'Нууц үг буруу байна.';
    }
    await prefs.setString('session', key);
    app.loadFor(key, m['name'] as String);
    return null;
  }

  static void restore() {
    final k = prefs.getString('session');
    if (k == null) return;
    final u = _users()[k];
    if (u == null) return;
    app.loadFor(k, (u as Map)['name'] as String);
  }

  static Future<void> rename(String id, String name) async {
    final users = _users();
    final u = users[id];
    if (u == null) return;
    final m = Map<String, dynamic>.from(u as Map);
    m['name'] = name;
    users[id] = m;
    await _saveUsers(users);
  }

  static Future<void> signOut() => prefs.remove('session');
}

// ---------------------------------------------------------------------------
//  Аппын төлөв (хэрэглэгч бүрээр хадгалагдана)
// ---------------------------------------------------------------------------
class AppState extends ChangeNotifier {
  String? uid;
  String userName = '';
  bool get loggedIn => uid != null;
  Uint8List? avatar;

  Set<String> learned = {};
  Set<String> favorites = {};
  Set<String> favLessons = {};
  List<HistoryItem> history = [];

  int points = 0;
  int baseAnswered = 0;
  int baseCorrect = 0;
  int answered = 0;
  int correct = 0;
  int streak = 0;
  int minutes = 0;
  int todayLearned = 0;
  final int dailyGoal = 5;
  List<int> week = List.filled(7, 0);
  String lastActive = '';
  String weekStart = '';
  String todayKey = '';

  bool notifications = true;
  bool sound = true;
  bool haptics = true;
  double speed = 1.0;

  Timer? _saveTimer;

  int get todayIndex => DateTime.now().weekday - 1;

  int get accuracy {
    final a = baseAnswered + answered;
    if (a == 0) return 0;
    return ((baseCorrect + correct) * 100 / a).round();
  }

  int get level => learned.length ~/ 12 + 1;
  String get levelName => level <= 3 ? 'Анхан шат' : 'Дунд шат';
  int get toNextLevel => 12 - learned.length % 12;
  int get weekTotal => week.fold(0, (a, b) => a + b);

  // ---- огноо
  static String _ymd(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void _rollover() {
    final now = DateTime.now();
    final today = _ymd(now);
    if (todayKey != today) {
      todayLearned = 0;
      todayKey = today;
    }
    final monday = _ymd(now.subtract(Duration(days: now.weekday - 1)));
    if (weekStart != monday) {
      week = List.filled(7, 0);
      weekStart = monday;
    }
    if (lastActive.isNotEmpty) {
      final y = _ymd(now.subtract(const Duration(days: 1)));
      if (lastActive != today && lastActive != y) streak = 0;
    }
  }

  void _markActive() {
    _rollover();
    final now = DateTime.now();
    final today = _ymd(now);
    if (lastActive != today) {
      final y = _ymd(now.subtract(const Duration(days: 1)));
      streak = lastActive == y ? streak + 1 : 1;
      lastActive = today;
    }
  }

  // ---- хадгалалт
  @override
  void notifyListeners() {
    super.notifyListeners();
    _scheduleSave();
  }

  void _scheduleSave() {
    if (uid == null) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), flush);
  }

  void flush() {
    final id = uid;
    if (id == null) return;
    prefs.setString('data_$id', jsonEncode(_toJson()));
  }

  Map<String, dynamic> _toJson() => {
        'learned': learned.toList(),
        'favorites': favorites.toList(),
        'favLessons': favLessons.toList(),
        'history': [
          for (final h in history)
            {'t': h.title, 'w': h.when.millisecondsSinceEpoch}
        ],
        'points': points,
        'answered': answered,
        'correct': correct,
        'streak': streak,
        'minutes': minutes,
        'todayLearned': todayLearned,
        'week': week,
        'lastActive': lastActive,
        'weekStart': weekStart,
        'todayKey': todayKey,
        'notifications': notifications,
        'sound': sound,
        'haptics': haptics,
        'speed': speed,
      };

  void _clear() {
    learned = {};
    favorites = {};
    favLessons = {};
    history = [];
    points = 0;
    answered = 0;
    correct = 0;
    baseAnswered = 0;
    baseCorrect = 0;
    streak = 0;
    minutes = 0;
    todayLearned = 0;
    week = List.filled(7, 0);
    lastActive = '';
    weekStart = '';
    todayKey = '';
    avatar = null;
  }

  void loadFor(String id, String name) {
    _clear();
    uid = id;
    userName = name;
    final raw = prefs.getString('data_$id');
    if (raw != null) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        learned = Set<String>.from(m['learned'] as List);
        favorites = Set<String>.from(m['favorites'] as List);
        favLessons = Set<String>.from(m['favLessons'] as List);
        history = [
          for (final h in (m['history'] as List))
            HistoryItem((h as Map)['t'] as String,
                DateTime.fromMillisecondsSinceEpoch(h['w'] as int))
        ];
        points = m['points'] as int;
        answered = m['answered'] as int;
        correct = m['correct'] as int;
        streak = m['streak'] as int;
        minutes = m['minutes'] as int;
        todayLearned = m['todayLearned'] as int;
        week = List<int>.from(m['week'] as List);
        lastActive = m['lastActive'] as String;
        weekStart = m['weekStart'] as String;
        todayKey = m['todayKey'] as String;
        notifications = m['notifications'] as bool;
        sound = m['sound'] as bool;
        haptics = m['haptics'] as bool;
        speed = (m['speed'] as num).toDouble();
      } catch (_) {
        // эвдэрсэн өгөгдөл бол хоосноос эхэлнэ
      }
    }
    final av = prefs.getString('avatar_$id');
    if (av != null) {
      try {
        avatar = base64Decode(av);
      } catch (_) {}
    }
    _rollover();
    notifyListeners();
  }

  void logout() {
    _saveTimer?.cancel();
    flush();
    uid = null;
    userName = '';
    _clear();
    super.notifyListeners();
  }

  void setAvatar(Uint8List? bytes) {
    final id = uid;
    avatar = bytes;
    if (id != null) {
      if (bytes == null) {
        prefs.remove('avatar_$id');
      } else {
        prefs.setString('avatar_$id', base64Encode(bytes));
      }
    }
    notifyListeners();
  }

  void rename(String n) {
    userName = n;
    if (uid != null) Auth.rename(uid!, n);
    notifyListeners();
  }

  // ---- үйлдлүүд
  void addHistory(String title) {
    history.insert(0, HistoryItem(title, DateTime.now()));
    if (history.length > 30) history.removeLast();
    notifyListeners();
  }

  bool markLearned(Sign s) {
    if (learned.contains(s.id)) return false;
    _markActive();
    learned.add(s.id);
    todayLearned++;
    week[todayIndex] = week[todayIndex] + 1;
    points += 10;
    notifyListeners();
    return true;
  }

  void unlearn(Sign s) {
    if (learned.remove(s.id)) {
      _rollover();
      if (todayLearned > 0) todayLearned--;
      if (week[todayIndex] > 0) week[todayIndex] = week[todayIndex] - 1;
      notifyListeners();
    }
  }

  int finishLesson(Category c) {
    var added = 0;
    for (final s in signsOf(c.id)) {
      if (markLearned(s)) added++;
    }
    _markActive();
    minutes += 4;
    addHistory('${c.title} — видео хичээл');
    return added;
  }

  void toggleFav(Sign s) {
    if (!favorites.remove(s.id)) favorites.add(s.id);
    notifyListeners();
  }

  void toggleFavLesson(Category c) {
    if (!favLessons.remove(c.id)) favLessons.add(c.id);
    notifyListeners();
  }

  void recordAnswer(bool ok) {
    _markActive();
    answered++;
    if (ok) correct++;
    notifyListeners();
  }

  void addPoints(int p) {
    points += p;
    notifyListeners();
  }

  void setSettings({bool? n, bool? s, bool? h, double? sp}) {
    notifications = n ?? notifications;
    sound = s ?? sound;
    haptics = h ?? haptics;
    speed = sp ?? speed;
    notifyListeners();
  }

  void resetProgress() {
    final keepAvatar = avatar;
    final n = notifications, so = sound, h = haptics, sp = speed;
    _clear();
    avatar = keepAvatar;
    notifications = n;
    sound = so;
    haptics = h;
    speed = sp;
    notifyListeners();
  }
}

final AppState app = AppState();
final ValueNotifier<int> currentTab = ValueNotifier<int>(0);

class Watch extends StatelessWidget {
  const Watch({super.key, required this.builder});
  final WidgetBuilder builder;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (c, _) => builder(c),
      );
}

// ---------------------------------------------------------------------------
//  Апп
// ---------------------------------------------------------------------------
/// true бол жинхэнэ утсан дээр ч iPhone хүрээ харагдана.
const bool kForcePhoneFrame = false;

class OculaApp extends StatelessWidget {
  const OculaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'OCULA',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7C61B6)),
        scaffoldBackgroundColor: C.bg,
      ),
      // Компьютер/вэб дээр (өргөн дэлгэц) demo-д зориулж iPhone хүрээтэй харуулна.
      // Жинхэнэ утсан дээр бүтэн дэлгэц, өөрийн статус бартай.
      builder: (context, child) {
        final w = MediaQuery.of(context).size.width;
        final inner = child ?? const SizedBox.shrink();
        if (w > 600 || kForcePhoneFrame) return PhoneFrame(child: inner);
        return inner;
      },
      home: app.loggedIn
          ? const Shell()
          : ((prefs.getBool('seenOnboarding') ?? false)
              ? const LoginPage()
              : const OnboardingFlow()),
    );
  }
}

// ---------------------------------------------------------------------------
//  Дахин ашиглах жижиг widget-үүд
// ---------------------------------------------------------------------------
class Surface extends StatelessWidget {
  const Surface({
    super.key,
    required this.child,
    this.onTap,
    this.color = Colors.white,
    this.radius = 22,
    this.padding = const EdgeInsets.all(16),
    this.shadow = true,
  });
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final double radius;
  final EdgeInsets padding;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: cardDeco(color: color, r: radius, shadow: shadow),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap == null
              ? null
              : () {
                  buzz();
                  onTap!();
                },
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class BigButton extends StatelessWidget {
  const BigButton(
      {super.key,
      required this.label,
      required this.onTap,
      this.filled = true,
      this.busy = false,
      this.icon});
  final String label;
  final VoidCallback? onTap;
  final bool filled;
  final bool busy;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: Surface(
        radius: 28,
        color: filled ? C.primary : Colors.white,
        shadow: !filled,
        padding: EdgeInsets.zero,
        onTap: busy ? null : onTap,
        child: Center(
          child: busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.6, color: C.ink))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, color: C.ink, size: 20),
                      const SizedBox(width: 8),
                    ],
                    Text(label, style: ts(16, w: FontWeight.w800)),
                  ],
                ),
        ),
      ),
    );
  }
}

class RoundBtn extends StatelessWidget {
  const RoundBtn(
      {super.key,
      required this.icon,
      required this.onTap,
      this.active = false,
      this.color});
  final IconData icon;
  final VoidCallback onTap;
  final bool active;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? C.lavender : Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          buzz();
          onTap();
        },
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 26, color: color ?? C.ink),
        ),
      ),
    );
  }
}

class Tag extends StatelessWidget {
  const Tag(this.text,
      {super.key, this.bg = C.lavender, this.fg = C.ink, this.size = 12});
  final String text;
  final Color bg;
  final Color fg;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Text(text, style: ts(size, c: fg)),
      );
}

class Bar extends StatelessWidget {
  const Bar(this.value,
      {super.key,
      this.height = 8,
      this.color = C.primary,
      this.track = C.lavender});
  final double value;
  final double height;
  final Color color;
  final Color track;
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
      builder: (_, v, _) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: LinearProgressIndicator(
          value: v,
          minHeight: height,
          backgroundColor: track,
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      ),
    );
  }
}

class PageHeader extends StatelessWidget {
  const PageHeader(this.title, {super.key, this.onBack, this.trailing});
  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          if (onBack != null)
            RoundBtn(icon: Icons.arrow_back_ios_new_rounded, onTap: onBack!)
          else
            const SizedBox(width: 8),
          Expanded(
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(onBack != null ? 22 : 28)),
          ),
          trailing ?? const SizedBox(width: 44),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 12),
        child: Row(
          children: [
            Expanded(child: Text(title, style: ts(18))),
            if (action != null)
              GestureDetector(
                onTap: onAction,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Text(action!, style: ts(13, c: C.inkSoft)),
                ),
              ),
          ],
        ),
      );
}

/// Бүх хуудсын суурь: Scaffold + SafeArea
class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.child, this.bottom = false});
  final Widget child;
  final bool bottom;
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: C.bg,
        body: SafeArea(bottom: bottom, child: child),
      );
}

// ---------------------------------------------------------------------------
//  Муур (mascot) - assets/cat/*.png
// ---------------------------------------------------------------------------
enum Pose { wave, book, heart, think, cheer }

class CatMascot extends StatefulWidget {
  const CatMascot(
      {super.key, this.size = 160, this.pose = Pose.wave, this.bob = true});
  final double size;
  final Pose pose;
  final bool bob;
  @override
  State<CatMascot> createState() => _CatMascotState();
}

class _CatMascotState extends State<CatMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void initState() {
    super.initState();
    if (widget.bob) _ctl.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant CatMascot old) {
    super.didUpdateWidget(old);
    if (widget.bob && !_ctl.isAnimating) {
      _ctl.repeat(reverse: true);
    } else if (!widget.bob && _ctl.isAnimating) {
      _ctl.stop();
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctl,
      builder: (_, _) {
        final dy = Curves.easeInOut.transform(_ctl.value) * -6;
        return Transform.translate(
          offset: Offset(0, dy),
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Image.asset(
              'assets/cat/cat_${widget.pose.name}.png',
              width: widget.size,
              height: widget.size,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              gaplessPlayback: true,
            ),
          ),
        );
      },
    );
  }
}

class MascotPanel extends StatelessWidget {
  const MascotPanel({super.key, this.pose = Pose.wave});
  final Pose pose;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: C.lavender,
        borderRadius: BorderRadius.circular(56),
      ),
      child: LayoutBuilder(builder: (context, box) {
        final s = math.min(box.maxWidth, box.maxHeight) * 0.82;
        return Center(child: CatMascot(size: s, pose: pose));
      }),
    );
  }
}

// ---------------------------------------------------------------------------
//  Видео хэсэг (симуляци: бодит видео файл холбох хүртэл)
// ---------------------------------------------------------------------------
class VideoSurface extends StatelessWidget {
  const VideoSurface({
    super.key,
    required this.playing,
    required this.onToggle,
    this.label,
    this.emoji,
    this.height = 230,
  });
  final bool playing;
  final VoidCallback onToggle;
  final String? label;
  final String? emoji;
  final double height;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        buzz();
        onToggle();
      },
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFEFE8FC), Color(0xFFD9CCF5)],
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: CatMascot(
                  size: height * 0.8,
                  pose: playing ? Pose.cheer : Pose.wave,
                  bob: playing),
            ),
            if (label != null)
              Positioned(left: 14, top: 14, child: Tag(label!, bg: Colors.white)),
            if (emoji != null)
              Positioned(
                right: 14,
                top: 14,
                child: Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                      color: Colors.white, shape: BoxShape.circle),
                  child: Text(emoji!, style: const TextStyle(fontSize: 28)),
                ),
              ),
            Center(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: playing ? 0 : 1,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    child: const Icon(Icons.play_arrow_rounded,
                        size: 36, color: C.ink),
                  ),
                ),
              ),
            ),
            if (playing)
              const Positioned(
                right: 14,
                bottom: 12,
                child: Icon(Icons.pause_circle_filled_rounded,
                    color: C.ink, size: 28),
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  Onboarding
// ---------------------------------------------------------------------------
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key});
  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  final _ctl = PageController();
  int _page = 0;

  static const _pages = <_OnbData>[
    _OnbData(Pose.wave, 'Хар. Сур. Ойлголц.',
        'Монгол дохионы хэлийг\nхамтдаа сурцгаая.'),
    _OnbData(Pose.book, 'Дохионы хэлийг\nхялбархан сур.',
        'Жижиг алхам бүр чамайг\nшинэ харилцаанд ойртуулна.'),
    _OnbData(Pose.cheer, 'Видео хичээлээр\nхөдөлгөөн бүрийг ойлго.',
        'Өөрийн хурдаар давтаж,\nгарын хөдөлгөөн бүрийг ажиглаарай.'),
    _OnbData(Pose.heart, 'Хүн бүртэй ойлголцох\nболомжийг бүтээ.',
        'Нэг шинэ дохио.\nНэг шинэ холбоо.'),
  ];

  void _finish() {
    prefs.setBool('seenOnboarding', true);
    Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => const LoginPage(startOnRegister: true)));
  }

  void _next() {
    if (_page >= _pages.length - 1) {
      _finish();
    } else {
      _ctl.nextPage(
          duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final first = _page == 0;
    final last = _page == _pages.length - 1;
    return AppPage(
      bottom: true,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
            child: Row(
              children: [
                Text('OCULA', style: ts(22, ls: 0.5)),
                const Spacer(),
                if (!first)
                  GestureDetector(
                    onTap: _finish,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Text('Алгасах', style: ts(14, c: C.inkSoft)),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _ctl,
              itemCount: _pages.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) {
                final d = _pages[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      const SizedBox(height: 18),
                      Expanded(child: MascotPanel(pose: d.pose)),
                      const SizedBox(height: 26),
                      Text(d.title,
                          textAlign: TextAlign.center,
                          style: ts(i == 0 ? 30 : 26, h: 1.25)),
                      const SizedBox(height: 14),
                      Text(d.sub,
                          textAlign: TextAlign.center,
                          style: ts(15, w: FontWeight.w500, c: C.inkSoft, h: 1.5)),
                      const SizedBox(height: 16),
                    ],
                  ),
                );
              },
            ),
          ),
          if (!first)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(3, (i) {
                final active = i == _page - 1;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 26 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? C.ink : C.lavender,
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }),
            ),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                BigButton(
                  label: first
                      ? 'Эхлэх'
                      : last
                          ? 'Хамтдаа эхэлцгээе'
                          : 'Үргэлжлүүлэх',
                  onTap: _next,
                ),
                const SizedBox(height: 12),
                if (first)
                  BigButton(
                    label: 'Нэвтрэх',
                    filled: false,
                    onTap: () => push(context, const LoginPage()),
                  )
                else
                  Text('Өдөрт 5 минут өөртөө зориулаарай',
                      style: ts(12, w: FontWeight.w500, c: C.inkSoft)),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _OnbData {
  const _OnbData(this.pose, this.title, this.sub);
  final Pose pose;
  final String title;
  final String sub;
}

// ---------------------------------------------------------------------------
//  Нэвтрэх
// ---------------------------------------------------------------------------
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.startOnRegister = false});
  final bool startOnRegister;
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  late bool _register = widget.startOnRegister;
  final _name = TextEditingController();
  final _id = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _nameErr, _idErr, _passErr, _pass2Err, _formErr;

  @override
  void dispose() {
    _name.dispose();
    _id.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  void _switch(bool reg) {
    setState(() {
      _register = reg;
      _nameErr = _idErr = _passErr = _pass2Err = _formErr = null;
    });
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final id = _id.text.trim();
    final p = _pass.text;
    setState(() {
      _nameErr = _register && name.length < 2 ? 'Нэрээ оруулна уу' : null;
      _idErr = id.length < 3
          ? 'Нэвтрэх нэр / имэйл хамгийн багадаа 3 тэмдэгт'
          : null;
      _passErr = p.length < 6 ? 'Нууц үг хамгийн багадаа 6 тэмдэгт' : null;
      _pass2Err =
          _register && _pass2.text != p ? 'Нууц үг таарахгүй байна' : null;
      _formErr = null;
    });
    if (_nameErr != null ||
        _idErr != null ||
        _passErr != null ||
        _pass2Err != null) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final err = _register
        ? await Auth.register(name, id, p)
        : await Auth.login(id, p);
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      setState(() => _formErr = err);
      return;
    }
    prefs.setBool('seenOnboarding', true);
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const Shell()), (r) => false);
  }

  Widget _field(String label, TextEditingController c, String hint,
      {bool obscure = false,
      String? err,
      Widget? suffix,
      TextInputType? type,
      TextInputAction action = TextInputAction.next,
      VoidCallback? onSubmit}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8, top: 14),
          child: Text(label, style: ts(13)),
        ),
        Container(
          decoration: cardDeco(r: 20),
          child: TextField(
            controller: c,
            obscureText: obscure,
            keyboardType: type,
            textInputAction: action,
            onSubmitted: (_) => onSubmit?.call(),
            style: ts(15, w: FontWeight.w600),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: ts(15, w: FontWeight.w500, c: C.inkSoft),
              border: InputBorder.none,
              suffixIcon: suffix,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            ),
          ),
        ),
        if (err != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 6),
            child: Text(err, style: ts(12, c: C.bad, w: FontWeight.w600)),
          ),
      ],
    );
  }

  Widget _tab(String label, bool reg) {
    final sel = _register == reg;
    return Expanded(
      child: GestureDetector(
        onTap: () => _switch(reg),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: sel ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(22),
            boxShadow: sel
                ? [
                    BoxShadow(
                        color: const Color(0xFF7C61B6).withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 3))
                  ]
                : null,
          ),
          child: Text(label, style: ts(14, c: sel ? C.ink : C.inkSoft)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      bottom: true,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          if (Navigator.of(context).canPop())
            Align(
              alignment: Alignment.centerLeft,
              child: RoundBtn(
                  icon: Icons.arrow_back_ios_new_rounded,
                  onTap: () => Navigator.of(context).pop()),
            ),
          const Center(child: CatMascot(size: 130, pose: Pose.wave)),
          const SizedBox(height: 8),
          Text(_register ? 'Шинэ бүртгэл үүсгэе' : 'Эргээд тавтай морил!',
              textAlign: TextAlign.center, style: ts(26)),
          const SizedBox(height: 8),
          Text(
              _register
                  ? 'Бүртгүүлээд суралцах аяллаа эхлүүлээрэй.'
                  : 'Нэвтэрч хичээлээ үргэлжлүүлээрэй.',
              textAlign: TextAlign.center,
              style: ts(14, w: FontWeight.w500, c: C.inkSoft)),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
                color: C.lavender, borderRadius: BorderRadius.circular(26)),
            child: Row(children: [_tab('Нэвтрэх', false), _tab('Бүртгүүлэх', true)]),
          ),
          if (_register) _field('Таны нэр', _name, 'Жишээ: Ану', err: _nameErr),
          _field('Нэвтрэх нэр эсвэл имэйл', _id, 'anu@mail.com',
              err: _idErr, type: TextInputType.emailAddress),
          _field('Нууц үг', _pass, '••••••••',
              obscure: _hide,
              err: _passErr,
              action: _register ? TextInputAction.next : TextInputAction.done,
              onSubmit: _register ? null : _submit,
              suffix: IconButton(
                icon: Icon(
                    _hide
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: C.inkSoft),
                onPressed: () => setState(() => _hide = !_hide),
              )),
          if (_register)
            _field('Нууц үг давтах', _pass2, '••••••••',
                obscure: _hide,
                err: _pass2Err,
                action: TextInputAction.done,
                onSubmit: _submit),
          if (_formErr != null)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: C.badBg, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded,
                        color: C.bad, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Text(_formErr!,
                            style: ts(13, c: C.bad, w: FontWeight.w600))),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 22),
          BigButton(
              label: _register ? 'Бүртгүүлэх' : 'Нэвтрэх',
              busy: _busy,
              onTap: _submit),
          const SizedBox(height: 16),
          Text('Бүртгэл болон ахиц энэ төхөөрөмж дээр хадгалагдана.',
              textAlign: TextAlign.center,
              style: ts(12, w: FontWeight.w500, c: C.inkSoft, h: 1.5)),
          const SizedBox(height: 4),
          Center(
            child: TextButton(
              onPressed: () => _switch(!_register),
              child: Text(
                  _register ? 'Бүртгэлтэй юу? Нэвтрэх' : 'Шинэ хэрэглэгч үү? Бүртгүүлэх',
                  style: ts(13)),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  Shell: доод цэс + таб тус бүрийн Navigator
// ---------------------------------------------------------------------------
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final _keys = List.generate(5, (_) => GlobalKey<NavigatorState>());
  int _index = 0;

  static const _roots = <Widget>[
    HomeTab(),
    LearnTab(),
    DictionaryTab(),
    PracticeTab(),
    ProfileTab(),
  ];

  @override
  void initState() {
    super.initState();
    currentTab.value = 0;
    currentTab.addListener(_onTab);
  }

  void _onTab() {
    if (currentTab.value != _index && mounted) {
      setState(() => _index = currentTab.value);
    }
  }

  @override
  void dispose() {
    currentTab.removeListener(_onTab);
    super.dispose();
  }

  void _tap(int i) {
    if (i == _index) {
      _keys[i].currentState?.popUntil((r) => r.isFirst);
    } else {
      currentTab.value = i;
      setState(() => _index = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.of(context).viewInsets.bottom > 0;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final nav = _keys[_index].currentState;
        if (nav != null && nav.canPop()) {
          nav.pop();
        } else if (_index != 0) {
          currentTab.value = 0;
          setState(() => _index = 0);
        } else {
          SystemNavigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: C.bg,
        body: IndexedStack(
          index: _index,
          children: List.generate(5, (i) {
            return Navigator(
              key: _keys[i],
              onGenerateRoute: (_) => MaterialPageRoute(
                builder: (_) => AppPage(child: _roots[i]),
              ),
            );
          }),
        ),
        bottomNavigationBar: keyboard ? null : BottomBar(index: _index, onTap: _tap),
      ),
    );
  }
}

class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  static const _items = <(IconData, IconData, String)>[
    (Icons.home_outlined, Icons.home_rounded, 'Нүүр'),
    (Icons.menu_book_outlined, Icons.menu_book_rounded, 'Сурах'),
    (Icons.article_outlined, Icons.article_rounded, 'Толь'),
    (Icons.add_box_outlined, Icons.add_box_rounded, 'Дасгал'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Профайл'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: C.bg,
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
      child: SafeArea(
        top: false,
        child: Container(
          height: 68,
          padding: const EdgeInsets.all(5),
          decoration: cardDeco(r: 30),
          child: Row(
            children: List.generate(_items.length, (i) {
              final sel = i == index;
              final it = _items[i];
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    buzz();
                    onTap(i);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    decoration: BoxDecoration(
                      color: sel ? C.lavender : Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(sel ? it.$2 : it.$1, size: 24, color: C.ink),
                        const SizedBox(height: 2),
                        Text(it.$3, style: ts(11)),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  Нүүр
// ---------------------------------------------------------------------------
void showNotifications(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: C.bg,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Мэдэгдэл', style: ts(22)),
          const SizedBox(height: 14),
          _note('🔥', '${app.streak} өдөр дараалан суралцлаа!',
              'Цувралаа таслахгүй байгаарай.'),
          _note('⭐', 'Өдрийн зорилго', 'Өнөөдөр ${app.dailyGoal} дохио сурахаар зорьсон байна.'),
          _note('🐱', 'Шинэ хичээл', 'Гэр бүлийн дохионууд нэмэгдлээ.'),
        ],
      ),
    ),
  );
}

Widget _note(String e, String t, String s) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Surface(
        child: Row(
          children: [
            Text(e, style: const TextStyle(fontSize: 26)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t, style: ts(15)),
                  const SizedBox(height: 2),
                  Text(s, style: ts(12, w: FontWeight.w500, c: C.inkSoft)),
                ],
              ),
            ),
          ],
        ),
      ),
    );

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Watch(builder: (context) {
      final goal = app.todayLearned / app.dailyGoal;
      final cont = categories.firstWhere(
          (c) => c.id != 'alpha' && _progress(c) < 1,
          orElse: () => categories[1]);
      final contIdx = categories.indexOf(cont) + 1;
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => currentTab.value = 4,
                child: const Avatar(size: 52),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Сайн уу, ${app.userName}! 👋',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(24)),
                    const SizedBox(height: 4),
                    Text('Өнөөдөр хамтдаа юу сурах вэ?',
                        style: ts(14, w: FontWeight.w500, c: C.inkSoft)),
                  ],
                ),
              ),
              RoundBtn(
                  icon: Icons.notifications_none_rounded,
                  onTap: () => showNotifications(context)),
            ],
          ),
          const SizedBox(height: 18),
          Surface(
            color: C.lavender,
            shadow: false,
            radius: 28,
            padding: const EdgeInsets.fromLTRB(18, 18, 8, 18),
            onTap: () => push(context, const ProgressPage()),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Tag('ӨДРИЙН ЗОРИЛГО', bg: Colors.white, size: 11),
                      const SizedBox(height: 12),
                      Text('Бага багаар,\nөдөр бүр.', style: ts(23, h: 1.2)),
                      const SizedBox(height: 10),
                      Text(
                          '${app.dailyGoal} дохиоос ${math.min(app.todayLearned, app.dailyGoal)}-г сурлаа',
                          style: ts(12, w: FontWeight.w600, c: C.inkSoft)),
                      const SizedBox(height: 8),
                      Bar(goal),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const CatMascot(size: 112, pose: Pose.wave),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Surface(
                  color: C.blue,
                  shadow: false,
                  radius: 24,
                  onTap: () => push(context, const ProgressPage()),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${app.learned.length}', style: ts(32)),
                      const SizedBox(height: 4),
                      Text('Сурсан дохио', style: ts(13)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Surface(
                  color: C.pink,
                  shadow: false,
                  radius: 24,
                  onTap: () => push(context, const ProgressPage()),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${app.streak} өдөр', style: ts(32)),
                      const SizedBox(height: 4),
                      Text('Дараалал', style: ts(13)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SectionTitle('Үргэлжлүүлэн сурах',
              action: 'Бүгд', onAction: () => currentTab.value = 1),
          Surface(
            radius: 24,
            onTap: () => push(context, VideoLessonPage(cat: cont)),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                      color: C.lavender,
                      borderRadius: BorderRadius.circular(20)),
                  child: const Icon(Icons.play_arrow_outlined,
                      size: 34, color: C.ink),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cont.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(17)),
                      const SizedBox(height: 4),
                      Text('$contIdx-р хичээл • 4 минут',
                          style: ts(12, w: FontWeight.w500, c: C.inkSoft)),
                      const SizedBox(height: 10),
                      Bar(_progress(cont)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _QuickTile(Icons.article_outlined, 'Үгийн сан',
                    () => currentTab.value = 2),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickTile(Icons.play_arrow_outlined, 'Видео хичээл',
                    () => push(context, VideoLessonPage(cat: cont))),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickTile(Icons.add_box_outlined, 'Дасгал',
                    () => push(context, const QuizPage(mode: QuizMode.quiz))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickTile(Icons.star_border_rounded, 'Тоглоом',
                    () => push(context, const MatchingPage())),
              ),
            ],
          ),
          SectionTitle('Санал болгож буй хичээлүүд',
              action: 'Бүгд', onAction: () => currentTab.value = 1),
          SizedBox(
            height: 150,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final c = categories[i];
                return SizedBox(
                  width: 150,
                  child: Surface(
                    onTap: () => push(context, CategoryPage(cat: c)),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 62,
                          width: double.infinity,
                          decoration: BoxDecoration(
                              color: c.color,
                              borderRadius: BorderRadius.circular(16)),
                          child: Icon(c.icon, size: 32, color: C.ink),
                        ),
                        const SizedBox(height: 10),
                        Text(c.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: ts(13, h: 1.2)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    });
  }
}

double _progress(Category c) {
  final list = signsOf(c.id);
  if (list.isEmpty) return 0;
  return list.where((s) => app.learned.contains(s.id)).length / list.length;
}

int _learnedIn(Category c) =>
    signsOf(c.id).where((s) => app.learned.contains(s.id)).length;

class _QuickTile extends StatelessWidget {
  const _QuickTile(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Surface(
        radius: 20,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        onTap: onTap,
        child: Row(
          children: [
            Icon(icon, size: 24, color: C.ink),
            const SizedBox(width: 10),
            Expanded(
              child: Text(label,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14)),
            ),
          ],
        ),
      );
}

// ---------------------------------------------------------------------------
//  Суралцах
// ---------------------------------------------------------------------------
class LearnTab extends StatelessWidget {
  const LearnTab({super.key});
  @override
  Widget build(BuildContext context) {
    return Watch(builder: (context) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Row(
            children: [
              Expanded(child: Text('Суралцах', style: ts(28))),
              RoundBtn(
                  icon: Icons.search_rounded,
                  onTap: () => push(context, const SearchPage())),
            ],
          ),
          const SizedBox(height: 4),
          Text('Өөрийн хурдаар, өөрийн замаар.',
              style: ts(14, w: FontWeight.w500, c: C.inkSoft)),
          const SizedBox(height: 18),
          Surface(
            color: C.lavender,
            shadow: false,
            radius: 28,
            padding: const EdgeInsets.fromLTRB(18, 16, 8, 16),
            onTap: () => push(context, CategoryPage(cat: categories[0])),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Tag('АНХАН ШАТ', bg: Colors.white, size: 11),
                      const SizedBox(height: 12),
                      Text('Эхний алхмаа\nхамтдаа хийе.', style: ts(21, h: 1.25)),
                    ],
                  ),
                ),
                const CatMascot(size: 104, pose: Pose.book),
              ],
            ),
          ),
          const SizedBox(height: 18),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: categories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              mainAxisExtent: 214,
            ),
            itemBuilder: (_, i) {
              final c = categories[i];
              final total = signsOf(c.id).length;
              return Surface(
                radius: 26,
                padding: const EdgeInsets.all(12),
                onTap: () => push(context, CategoryPage(cat: c)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 88,
                      width: double.infinity,
                      decoration: BoxDecoration(
                          color: c.color,
                          borderRadius: BorderRadius.circular(18)),
                      child: Icon(c.icon, size: 44, color: C.ink),
                    ),
                    const SizedBox(height: 10),
                    Text(c.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ts(15, h: 1.2)),
                    const SizedBox(height: 4),
                    Text('${_learnedIn(c)} / $total дохио',
                        style: ts(12, w: FontWeight.w500, c: C.inkSoft)),
                    const Spacer(),
                    Bar(_progress(c)),
                  ],
                ),
              );
            },
          ),
        ],
      );
    });
  }
}

class SignTile extends StatelessWidget {
  const SignTile(this.sign, {super.key});
  final Sign sign;
  @override
  Widget build(BuildContext context) {
    final cat = catOf(sign.catId);
    final done = app.learned.contains(sign.id);
    final fav = app.favorites.contains(sign.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Surface(
        radius: 24,
        padding: const EdgeInsets.all(12),
        onTap: () => push(context, SignDetailPage(sign: sign)),
        child: Row(
          children: [
            Container(
              width: 62,
              height: 62,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: cat.color, borderRadius: BorderRadius.circular(18)),
              child: sign.catId == 'alpha'
                  ? Text(sign.word, style: ts(26))
                  : Text(sign.emoji, style: const TextStyle(fontSize: 30)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sign.word,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(18)),
                  const SizedBox(height: 3),
                  Text(sign.meaning,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(12, w: FontWeight.w500, c: C.inkSoft)),
                ],
              ),
            ),
            if (fav)
              const Padding(
                padding: EdgeInsets.only(right: 6),
                child: Icon(Icons.favorite_rounded, size: 18, color: C.bad),
              ),
            Icon(done ? Icons.check_circle_rounded : Icons.play_arrow_outlined,
                color: done ? C.good : C.ink, size: 26),
          ],
        ),
      ),
    );
  }
}

class CategoryPage extends StatelessWidget {
  const CategoryPage({super.key, required this.cat});
  final Category cat;
  @override
  Widget build(BuildContext context) {
    return AppPage(
      child: Watch(builder: (context) {
        final list = signsOf(cat.id);
        return Column(
          children: [
            PageHeader(cat.title, onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                children: [
                  Surface(
                    color: cat.color,
                    shadow: false,
                    radius: 26,
                    child: Row(
                      children: [
                        Icon(cat.icon, size: 40, color: C.ink),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${_learnedIn(cat)} / ${list.length} дохио сурсан',
                                  style: ts(15)),
                              const SizedBox(height: 4),
                              Text(cat.blurb,
                                  style: ts(12, w: FontWeight.w500, c: C.inkSoft)),
                              const SizedBox(height: 10),
                              Bar(_progress(cat), color: C.ink, track: Colors.white),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: BigButton(
                          label: 'Видео хичээл',
                          icon: Icons.play_arrow_rounded,
                          onTap: () => push(context, VideoLessonPage(cat: cat)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: BigButton(
                          label: 'Дасгал',
                          filled: false,
                          icon: Icons.add_box_outlined,
                          onTap: () => push(context, const QuizPage(mode: QuizMode.quiz)),
                        ),
                      ),
                    ],
                  ),
                  SectionTitle('Дохионууд (${list.length})'),
                  if (cat.id == 'alpha')
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final s in list)
                          GestureDetector(
                            onTap: () => push(context, SignDetailPage(sign: s)),
                            child: Container(
                              width: 54,
                              height: 54,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: app.learned.contains(s.id)
                                    ? C.primary
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                      color: const Color(0xFF7C61B6)
                                          .withValues(alpha: 0.08),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4)),
                                ],
                              ),
                              child: Text(s.word, style: ts(20)),
                            ),
                          ),
                      ],
                    )
                  else
                    for (final s in list) SignTile(s),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ---------------------------------------------------------------------------
//  Видео хичээл
// ---------------------------------------------------------------------------
class VideoLessonPage extends StatefulWidget {
  const VideoLessonPage({super.key, required this.cat});
  final Category cat;
  @override
  State<VideoLessonPage> createState() => _VideoLessonPageState();
}

class _VideoLessonPageState extends State<VideoLessonPage> {
  static const _total = 260.0;
  static const _speeds = [0.5, 0.75, 1.0, 1.25, 1.5];
  bool _playing = false;
  bool _done = false;
  double _pos = 0;
  late double _speed = _speeds.contains(app.speed) ? app.speed : 1.0;
  Timer? _timer;

  void _toggle() {
    setState(() => _playing = !_playing);
    _timer?.cancel();
    if (_playing) {
      if (_pos >= _total) _pos = 0;
      _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (!mounted) return;
        setState(() {
          _pos += 0.1 * _speed;
          if (_pos >= _total) {
            _pos = _total;
            _playing = false;
            _timer?.cancel();
            _complete();
          }
        });
      });
    }
  }

  void _complete() {
    if (_done) return;
    _done = true;
    final n = app.finishLesson(widget.cat);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        toast(context, n > 0 ? 'Хичээл дууслаа! +$n шинэ дохио' : 'Хичээл дахин үзлээ');
      }
    });
  }

  String _fmt(double s) =>
      '${s ~/ 60}:${(s % 60).floor().toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cat = widget.cat;
    final list = signsOf(cat.id);
    final idx = categories.indexOf(cat) + 1;
    return AppPage(
      child: Watch(builder: (context) {
        final fav = app.favLessons.contains(cat.id);
        return Column(
          children: [
            PageHeader(
              'Видео хичээл',
              onBack: () => Navigator.of(context).pop(),
              trailing: RoundBtn(
                icon: fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                active: fav,
                onTap: () => app.toggleFavLesson(cat),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  Row(
                    children: [
                      Tag(cat.title),
                      const Spacer(),
                      Text('$idx / ${categories.length} хичээл',
                          style: ts(12, w: FontWeight.w600, c: C.inkSoft)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  VideoSurface(
                      playing: _playing,
                      onToggle: _toggle,
                      label: 'Танилцуулгын дүрс',
                      height: 230),
                  const SizedBox(height: 12),
                  Surface(
                    radius: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    child: Row(
                      children: [
                        Text(_fmt(_pos), style: ts(12)),
                        Expanded(
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 6,
                              activeTrackColor: C.primary,
                              inactiveTrackColor: C.lavender,
                              thumbColor: C.ink,
                              thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 7),
                              overlayShape: SliderComponentShape.noOverlay,
                            ),
                            child: Slider(
                              value: _pos.clamp(0.0, _total),
                              max: _total,
                              onChanged: (v) => setState(() => _pos = v),
                            ),
                          ),
                        ),
                        Text(_fmt(_total), style: ts(12)),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: () => setState(() {
                            _speed = _speeds[(_speeds.indexOf(_speed) + 1) % _speeds.length];
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                                color: C.lavender,
                                borderRadius: BorderRadius.circular(10)),
                            child: Text(_speed == 1.0 ? '1×' : '$_speed×',
                                style: ts(12)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(cat.title, style: ts(28)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      const Tag('Анхан шат', bg: C.blue),
                      const Tag('4 минут'),
                      Tag('${list.length} дохио', bg: C.pink),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                      'Шинэ дохиог өөрийн хурдаар сураарай. Багшийн нүүрний хувирал, гарын байрлал, хөдөлгөөнийг хамтад нь ажиглаарай.',
                      style: ts(14, w: FontWeight.w500, c: C.inkSoft, h: 1.5)),
                  const SizedBox(height: 14),
                  Surface(
                    color: C.lavender,
                    shadow: false,
                    radius: 18,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Багшийн баталгаажсан бичлэг нэмэгдэнэ.',
                            style: ts(13)),
                        const SizedBox(height: 3),
                        Text('Одоогоор энэ нь загвар тоглуулагч юм.',
                            style: ts(12, w: FontWeight.w500, c: C.inkSoft)),
                      ],
                    ),
                  ),
                  SectionTitle('Энэ хичээлийн дохионууд'),
                  for (final s in list) SignTile(s),
                  const SizedBox(height: 6),
                  BigButton(
                    label: 'Хичээлийг дуусгах',
                    icon: Icons.check_rounded,
                    onTap: () {
                      final n = app.finishLesson(cat);
                      _done = true;
                      toast(context,
                          n > 0 ? 'Баяр хүргэе! +$n шинэ дохио' : 'Энэ хичээлийг аль хэдийн дуусгасан');
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ---------------------------------------------------------------------------
//  Дохионы толь
// ---------------------------------------------------------------------------
class DictionaryTab extends StatefulWidget {
  const DictionaryTab({super.key});
  @override
  State<DictionaryTab> createState() => _DictionaryTabState();
}

class _DictionaryTabState extends State<DictionaryTab> {
  final _search = TextEditingController();
  int _chip = 0;
  String? _letter;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Sign> _results() {
    Iterable<Sign> l = wordSigns;
    if (_chip == 1) l = l.where((s) => s.catId == 'greet');
    if (_chip == 2) l = l.where((s) => app.favorites.contains(s.id));
    if (_letter != null) {
      l = l.where((s) => s.word.toUpperCase().startsWith(_letter!));
    }
    final q = _search.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      l = l.where((s) =>
          s.word.toLowerCase().contains(q) || s.meaning.toLowerCase().contains(q));
    }
    return l.toList();
  }

  @override
  Widget build(BuildContext context) {
    return Watch(builder: (context) {
      final res = _results();
      const chips = ['Бүгд', 'Мэндчилгээ', 'Дуртай ♡'];
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Row(
            children: [
              Expanded(child: Text('Дохионы толь', style: ts(28))),
              RoundBtn(
                  icon: Icons.favorite_border_rounded,
                  onTap: () => push(context, const FavoritesPage())),
            ],
          ),
          const SizedBox(height: 10),
          SearchField(
              controller: _search,
              hint: 'Дохио хайх...',
              onChanged: (_) => setState(() {})),
          const SizedBox(height: 14),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: chips.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => GestureDetector(
                onTap: () => setState(() => _chip = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _chip == i ? C.lavender : Colors.white,
                    borderRadius: BorderRadius.circular(19),
                  ),
                  child: Text(chips[i], style: ts(13)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _alphabet.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final ch = _alphabet[i];
                final sel = _letter == ch;
                return GestureDetector(
                  onTap: () => setState(() => _letter = sel ? null : ch),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: sel ? C.primary : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(ch, style: ts(15)),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 12),
            child: Row(
              children: [
                Expanded(child: Text('Түгээмэл дохио', style: ts(18))),
                Text('${res.length} үг', style: ts(12, c: C.inkSoft)),
              ],
            ),
          ),
          if (res.isEmpty)
            const EmptyState('Илэрц олдсонгүй', 'Өөр үг эсвэл үсгээр хайж үзээрэй.')
          else
            for (final s in res) SignTile(s),
        ],
      );
    });
  }
}

class SearchField extends StatelessWidget {
  const SearchField(
      {super.key,
      required this.controller,
      required this.hint,
      this.onChanged,
      this.autofocus = false});
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: cardDeco(r: 22),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          const Icon(Icons.search_rounded, color: C.ink),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: autofocus,
              onChanged: onChanged,
              style: ts(15, w: FontWeight.w600),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: ts(15, w: FontWeight.w500, c: C.inkSoft),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 18),
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                controller.clear();
                onChanged?.call('');
              },
              child: const Icon(Icons.close_rounded, color: C.inkSoft, size: 20),
            ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.title, this.sub, {super.key});
  final String title;
  final String sub;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          children: [
            const CatMascot(size: 120, pose: Pose.think),
            const SizedBox(height: 10),
            Text(title, style: ts(18)),
            const SizedBox(height: 6),
            Text(sub,
                textAlign: TextAlign.center,
                style: ts(13, w: FontWeight.w500, c: C.inkSoft)),
          ],
        ),
      );
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _c.text.trim().toLowerCase();
    final res = q.isEmpty
        ? <Sign>[]
        : allSigns
            .where((s) =>
                s.word.toLowerCase().contains(q) ||
                s.meaning.toLowerCase().contains(q))
            .toList();
    return AppPage(
      child: Watch(builder: (context) {
        return Column(
          children: [
            PageHeader('Хайлт', onBack: () => Navigator.of(context).pop()),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: SearchField(
                  controller: _c,
                  hint: 'Дохио, үсэг хайх...',
                  autofocus: true,
                  onChanged: (_) => setState(() {})),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  if (q.isEmpty) ...[
                    Text('Түгээмэл хайлт', style: ts(16)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final w in ['Сайн уу', 'Ус', 'Ээж', 'Хоол', 'Баярлалаа', 'Гэр бүл'])
                          GestureDetector(
                            onTap: () {
                              _c.text = w;
                              _c.selection = TextSelection.collapsed(offset: w.length);
                              setState(() {});
                            },
                            child: Tag(w, bg: Colors.white, size: 13),
                          ),
                      ],
                    ),
                  ] else if (res.isEmpty)
                    const EmptyState('Илэрц олдсонгүй', 'Өөр түлхүүр үгээр хайж үзээрэй.')
                  else ...[
                    Text('${res.length} илэрц', style: ts(14, c: C.inkSoft)),
                    const SizedBox(height: 12),
                    for (final s in res) SignTile(s),
                  ],
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ---------------------------------------------------------------------------
//  Дохионы дэлгэрэнгүй
// ---------------------------------------------------------------------------
class SignDetailPage extends StatefulWidget {
  const SignDetailPage({super.key, required this.sign});
  final Sign sign;
  @override
  State<SignDetailPage> createState() => _SignDetailPageState();
}

class _SignDetailPageState extends State<SignDetailPage> {
  bool _playing = false;
  Timer? _t;

  void _toggle() {
    _t?.cancel();
    setState(() => _playing = !_playing);
    if (_playing) {
      _t = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _playing = false);
      });
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.sign;
    final cat = catOf(s.catId);
    return AppPage(
      child: Watch(builder: (context) {
        final fav = app.favorites.contains(s.id);
        final done = app.learned.contains(s.id);
        final steps = [
          ('Гарын байрлал', s.hint),
          ('Хөдөлгөөний дараалал',
              'Бичлэгийг удаан хурдаар үзэж, эхлэл, чиглэл, төгсгөлийг ажиглаарай.'),
          ('Нүүрний хувирал',
              'Нүүрний хувирал нь дохионы утгыг баяжуулдаг тул инээмсэглэж дохиолоорой.'),
        ];
        return Column(
          children: [
            PageHeader(
              'Дохионы дэлгэрэнгүй',
              onBack: () => Navigator.of(context).pop(),
              trailing: RoundBtn(
                icon: fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                active: fav,
                onTap: () {
                  app.toggleFav(s);
                  toast(context, fav ? 'Дуртайгаас хаслаа' : 'Дуртай дохиондоо нэмлээ');
                },
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  VideoSurface(
                    playing: _playing,
                    onToggle: _toggle,
                    label: 'Танилцуулгын дүрс',
                    emoji: s.emoji,
                    height: 210,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(s.word,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: ts(32)),
                      ),
                      Tag(cat.title, size: 11),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(s.meaning, style: ts(14, w: FontWeight.w500, c: C.inkSoft)),
                  const SizedBox(height: 18),
                  Text('Жишээ өгүүлбэр', style: ts(13, c: C.inkSoft)),
                  const SizedBox(height: 8),
                  Surface(
                    color: C.lavender,
                    shadow: false,
                    radius: 18,
                    child: Text('«${s.example}»', style: ts(17, h: 1.35)),
                  ),
                  const SizedBox(height: 14),
                  for (var i = 0; i < steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Surface(
                        radius: 20,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('0${i + 1}', style: ts(20)),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(steps[i].$1, style: ts(16)),
                                  const SizedBox(height: 4),
                                  Text(steps[i].$2,
                                      style: ts(13,
                                          w: FontWeight.w500, c: C.inkSoft, h: 1.4)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),
                  BigButton(
                    label: done ? 'Сурсан ✓ (буцаах)' : 'Сурсан гэж тэмдэглэх',
                    onTap: () {
                      if (done) {
                        app.unlearn(s);
                        toast(context, 'Сурах жагсаалтад буцаалаа');
                      } else {
                        app.markLearned(s);
                        toast(context, 'Сайн байна! +10 оноо');
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  BigButton(
                    label: 'Дасгал хийх',
                    filled: false,
                    onTap: () => push(context, const QuizPage(mode: QuizMode.quiz)),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ---------------------------------------------------------------------------
//  Дасгал ба тоглоом
// ---------------------------------------------------------------------------
class PracticeTab extends StatelessWidget {
  const PracticeTab({super.key});
  @override
  Widget build(BuildContext context) {
    return Watch(builder: (context) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text('Дасгал ба тоглоом', style: ts(26)),
          const SizedBox(height: 6),
          Text('Алдаа бүр суралцахын нэг хэсэг.',
              style: ts(14, w: FontWeight.w500, c: C.inkSoft)),
          const SizedBox(height: 18),
          Surface(
            color: C.lavender,
            shadow: false,
            radius: 28,
            padding: const EdgeInsets.fromLTRB(18, 16, 8, 16),
            onTap: () => push(context, const QuizPage(mode: QuizMode.quiz)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Tag('ӨДРИЙН СОРИЛ', bg: Colors.white, size: 11),
                      const SizedBox(height: 12),
                      Text('Сурсан зүйлээ\nбататгая!', style: ts(22, h: 1.2)),
                      const SizedBox(height: 8),
                      Text('Багахан дасгал, том ахиц.',
                          style: ts(12, w: FontWeight.w500, c: C.inkSoft)),
                    ],
                  ),
                ),
                const CatMascot(size: 110, pose: Pose.think),
              ],
            ),
          ),
          const SizedBox(height: 14),
          BigButton(
            label: 'Дасгалаа эхлэх',
            onTap: () => push(context, const QuizPage(mode: QuizMode.quiz)),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Surface(
                  color: C.pink,
                  shadow: false,
                  radius: 24,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${app.points}', style: ts(30)),
                      const SizedBox(height: 4),
                      Text('Нийт оноо', style: ts(13)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Surface(
                  color: C.blue,
                  shadow: false,
                  radius: 24,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${app.accuracy}%', style: ts(30)),
                      const SizedBox(height: 4),
                      Text('Зөв хариулт', style: ts(13)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SectionTitle('Яаж дасгал хийх вэ?'),
          _GameRow(Icons.check_rounded, C.lavender, 'Зөв дохиог сонгох',
              '4 сонголтоос зөвийг олоорой.',
              () => push(context, const QuizPage(mode: QuizMode.quiz))),
          const SizedBox(height: 12),
          _GameRow(Icons.favorite_border_rounded, C.pink, 'Үг ба дохиог тааруулах',
              'Хос бүрийг холбоорой.', () => push(context, const MatchingPage())),
          const SizedBox(height: 12),
          _GameRow(Icons.play_arrow_rounded, C.blue, 'Видео хараад үгийг таах',
              'Дохиог хараад зөв үгийг сонгоорой.',
              () => push(context, const QuizPage(mode: QuizMode.video))),
        ],
      );
    });
  }
}

class _GameRow extends StatelessWidget {
  const _GameRow(this.icon, this.color, this.title, this.sub, this.onTap);
  final IconData icon;
  final Color color;
  final String title;
  final String sub;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Surface(
        radius: 24,
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(16)),
              child: Icon(icon, color: C.ink, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ts(16)),
                  const SizedBox(height: 3),
                  Text(sub, style: ts(12, w: FontWeight.w500, c: C.inkSoft)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: C.ink),
          ],
        ),
      );
}

// ---------------------------------------------------------------------------
//  Асуулт (quiz) ба видео таах тоглоом
// ---------------------------------------------------------------------------
enum QuizMode { quiz, video }

class QuizQ {
  QuizQ({
    required this.chip,
    required this.prompt,
    required this.options,
    required this.answer,
    required this.explain,
    this.sub = 'Нэг зөв хариултыг сонгоорой.',
    this.hint,
    this.emoji,
  });
  final String chip;
  final String prompt;
  final String sub;
  final String? hint;
  final String? emoji;
  final List<String> options;
  final int answer;
  final String explain;
}

List<QuizQ> buildQuestions(QuizMode mode) {
  final r = math.Random();
  final pool = wordSigns..shuffle(r);
  final qs = <QuizQ>[];
  if (mode == QuizMode.quiz) {
    qs.add(QuizQ(
      chip: 'ТАНИЛЦАХ АСУУЛТ',
      prompt: 'Дохиог сурахдаа юуг хамтад нь ажиглах вэ?',
      options: const [
        'Зөвхөн гарын хурдыг',
        'Гар, хөдөлгөөн, нүүрний хувирлыг',
        'Зөвхөн амны хөдөлгөөнийг',
        'Зөвхөн биеийн хувцсыг',
      ],
      answer: 1,
      explain:
          'Дохионы хэлэнд гарын хэлбэр, хөдөлгөөн, нүүрний хувирал хамт утга үүсгэдэг.',
    ));
  }
  final count = mode == QuizMode.quiz ? 5 : 6;
  for (final s in pool.take(count)) {
    final wrong = wordSigns.where((x) => x.id != s.id).toList()..shuffle(r);
    final opts = <String>[s.word, ...wrong.take(3).map((e) => e.word)]..shuffle(r);
    if (mode == QuizMode.quiz) {
      qs.add(QuizQ(
        chip: 'ДОХИО ТААХ',
        prompt: 'Энэ тайлбарт аль дохио таарах вэ?',
        hint: s.hint,
        options: opts,
        answer: opts.indexOf(s.word),
        explain: '«${s.word}» — ${s.meaning}.',
      ));
    } else {
      qs.add(QuizQ(
        chip: 'ТОГЛООМ',
        prompt: 'Энэ дохио ямар үг вэ?',
        sub: 'Бичлэгийг хараад зөв үгийг сонгоорой.',
        emoji: s.emoji,
        hint: s.hint,
        options: opts,
        answer: opts.indexOf(s.word),
        explain: '«${s.word}» — ${s.meaning}.',
      ));
    }
  }
  return qs;
}

class QuizPage extends StatefulWidget {
  const QuizPage({super.key, required this.mode});
  final QuizMode mode;
  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  late final List<QuizQ> _qs = buildQuestions(widget.mode);
  int _i = 0;
  int? _sel;
  int _score = 0;
  bool _missed = false;
  bool _playing = true;

  static const _letters = ['А', 'Б', 'В', 'Г'];

  Future<void> _choose(int i) async {
    if (_sel != null) return;
    final q = _qs[_i];
    final ok = i == q.answer;
    setState(() => _sel = i);
    app.recordAnswer(ok);
    if (ok && !_missed) _score++;
    if (app.haptics) {
      ok ? HapticFeedback.lightImpact() : HapticFeedback.heavyImpact();
    }
    await showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _FeedbackSheet(
        ok: ok,
        text: q.explain,
        last: _i == _qs.length - 1,
        onDone: () => Navigator.of(ctx).pop(),
      ),
    );
    if (!mounted) return;
    if (ok) {
      if (_i == _qs.length - 1) {
        _finish();
      } else {
        setState(() {
          _i++;
          _sel = null;
          _missed = false;
        });
      }
    } else {
      setState(() {
        _sel = null;
        _missed = true;
      });
    }
  }

  void _finish() {
    final isQuiz = widget.mode == QuizMode.quiz;
    app.addPoints(_score * 10);
    app.minutes += 2;
    app.addHistory(
        '${isQuiz ? 'Зөв дохиог сонгох' : 'Видео хараад таах'}: $_score/${_qs.length}');
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => ResultPage(
        title: isQuiz ? 'Зөв дохиог сонгох' : 'Видео хараад үгийг таах',
        score: _score,
        total: _qs.length,
        onRetry: (c) => QuizPage(mode: widget.mode),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final q = _qs[_i];
    final isQuiz = widget.mode == QuizMode.quiz;
    return AppPage(
      child: Column(
        children: [
          PageHeader(isQuiz ? 'Дасгал' : 'Тоглоом',
              onBack: () => Navigator.of(context).pop()),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: [
                Row(
                  children: [
                    Tag(q.chip, size: 11),
                    const Spacer(),
                    Text('${_i + 1} / ${_qs.length}',
                        style: ts(13, c: C.inkSoft)),
                  ],
                ),
                const SizedBox(height: 12),
                Bar((_i + (_sel == _qs[_i].answer ? 1 : 0)) / _qs.length, height: 10),
                const SizedBox(height: 14),
                if (q.emoji != null)
                  VideoSurface(
                    playing: _playing,
                    onToggle: () => setState(() => _playing = !_playing),
                    emoji: q.emoji,
                    height: 190,
                  )
                else
                  const Center(child: CatMascot(size: 130, pose: Pose.think)),
                const SizedBox(height: 12),
                Text(q.prompt,
                    textAlign: TextAlign.center, style: ts(22, h: 1.3)),
                const SizedBox(height: 8),
                Text(q.sub,
                    textAlign: TextAlign.center,
                    style: ts(13, w: FontWeight.w500, c: C.inkSoft)),
                if (q.hint != null && q.emoji == null) ...[
                  const SizedBox(height: 14),
                  Surface(
                    color: C.lavender,
                    shadow: false,
                    radius: 18,
                    child: Text('«${q.hint}»',
                        textAlign: TextAlign.center, style: ts(15, h: 1.4)),
                  ),
                ],
                const SizedBox(height: 18),
                for (var i = 0; i < q.options.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _OptionTile(
                      letter: _letters[i],
                      text: q.options[i],
                      state: _sel == null
                          ? _OptState.idle
                          : _sel == i
                              ? (i == q.answer ? _OptState.right : _OptState.wrong)
                              : _OptState.idle,
                      onTap: () => _choose(i),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _OptState { idle, right, wrong }

class _OptionTile extends StatelessWidget {
  const _OptionTile(
      {required this.letter,
      required this.text,
      required this.state,
      required this.onTap});
  final String letter;
  final String text;
  final _OptState state;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final bg = switch (state) {
      _OptState.idle => Colors.white,
      _OptState.right => C.goodBg,
      _OptState.wrong => C.badBg,
    };
    final badge = switch (state) {
      _OptState.idle => C.lavender,
      _OptState.right => C.good,
      _OptState.wrong => C.bad,
    };
    return Surface(
      color: bg,
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: badge, borderRadius: BorderRadius.circular(12)),
            child: state == _OptState.idle
                ? Text(letter, style: ts(16))
                : Icon(
                    state == _OptState.right
                        ? Icons.check_rounded
                        : Icons.close_rounded,
                    color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: ts(15, h: 1.25))),
        ],
      ),
    );
  }
}

class _FeedbackSheet extends StatelessWidget {
  const _FeedbackSheet(
      {required this.ok,
      required this.text,
      required this.last,
      required this.onDone});
  final bool ok;
  final String text;
  final bool last;
  final VoidCallback onDone;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        color: ok ? C.goodBg : C.badBg,
        borderRadius: BorderRadius.circular(32),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CatMascot(size: 96, pose: ok ? Pose.cheer : Pose.think),
            const SizedBox(height: 4),
            Text(ok ? 'Зөв хариулт!' : 'Дахин оролдоорой.', style: ts(22)),
            const SizedBox(height: 8),
            Text(text,
                textAlign: TextAlign.center,
                style: ts(14, w: FontWeight.w500, c: C.inkSoft, h: 1.4)),
            const SizedBox(height: 16),
            BigButton(
              label: ok ? (last ? 'Дүн харах' : 'Үргэлжлүүлэх') : 'Дахин оролдох',
              onTap: onDone,
            ),
          ],
        ),
      ),
    );
  }
}

class ResultPage extends StatelessWidget {
  const ResultPage(
      {super.key,
      required this.title,
      required this.score,
      required this.total,
      required this.onRetry});
  final String title;
  final int score;
  final int total;
  final Widget Function(BuildContext) onRetry;
  @override
  Widget build(BuildContext context) {
    final great = score >= (total * 0.7).ceil();
    return AppPage(
      bottom: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          children: [
            const Spacer(),
            Container(
              width: 240,
              height: 240,
              decoration: const BoxDecoration(
                  color: C.lavender, shape: BoxShape.circle),
              child: Center(
                  child: CatMascot(
                      size: 200, pose: great ? Pose.cheer : Pose.heart)),
            ),
            const SizedBox(height: 22),
            Text(great ? 'Гайхалтай!' : 'Сайн оролдлоо!', style: ts(28)),
            const SizedBox(height: 8),
            Text(title, style: ts(14, w: FontWeight.w500, c: C.inkSoft)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Surface(
                    color: C.blue,
                    shadow: false,
                    radius: 22,
                    child: Column(
                      children: [
                        Text('$score / $total', style: ts(26)),
                        const SizedBox(height: 4),
                        Text('Эхний оролдлогоор', style: ts(12)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Surface(
                    color: C.pink,
                    shadow: false,
                    radius: 22,
                    child: Column(
                      children: [
                        Text('+${score * 10}', style: ts(26)),
                        const SizedBox(height: 4),
                        Text('Оноо', style: ts(12)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            BigButton(
              label: 'Дахин тоглох',
              onTap: () => Navigator.of(context)
                  .pushReplacement(MaterialPageRoute(builder: onRetry)),
            ),
            const SizedBox(height: 12),
            BigButton(
              label: 'Дасгал руу буцах',
              filled: false,
              onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  Үг ба дохиог тааруулах
// ---------------------------------------------------------------------------
class MatchingPage extends StatefulWidget {
  const MatchingPage({super.key});
  @override
  State<MatchingPage> createState() => _MatchingPageState();
}

class _MatchingPageState extends State<MatchingPage> {
  late final List<Sign> _pairs = (wordSigns..shuffle()).take(4).toList();
  late final List<Sign> _left = List.of(_pairs)..shuffle();
  late final List<Sign> _right = List.of(_pairs)..shuffle();
  final Set<String> _matched = {};
  String? _selected;
  String? _wrongRight;
  int _mistakes = 0;

  void _pickLeft(Sign s) {
    if (_matched.contains(s.id)) return;
    setState(() => _selected = s.id);
  }

  Future<void> _pickRight(Sign s) async {
    if (_matched.contains(s.id) || _selected == null) return;
    if (_selected == s.id) {
      app.recordAnswer(true);
      setState(() {
        _matched.add(s.id);
        _selected = null;
      });
      if (_matched.length == _pairs.length) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;
        final score = math.max(0, _pairs.length - _mistakes);
        app.addPoints(score * 10);
        app.addHistory('Үг ба дохиог тааруулах: $score/${_pairs.length}');
        Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => ResultPage(
            title: 'Үг ба дохиог тааруулах',
            score: score,
            total: _pairs.length,
            onRetry: (c) => const MatchingPage(),
          ),
        ));
      }
    } else {
      app.recordAnswer(false);
      _mistakes++;
      if (app.haptics) HapticFeedback.heavyImpact();
      setState(() => _wrongRight = s.id);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (mounted) setState(() => _wrongRight = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      child: Column(
        children: [
          PageHeader('Үг ба дохио', onBack: () => Navigator.of(context).pop()),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: [
                Row(
                  children: [
                    const Tag('ТООГЛООМ', size: 11),
                    const Spacer(),
                    Text('${_matched.length} / ${_pairs.length}',
                        style: ts(13, c: C.inkSoft)),
                  ],
                ),
                const SizedBox(height: 12),
                Bar(_matched.length / _pairs.length, height: 10),
                const SizedBox(height: 16),
                Text('Үг сонгоод, тохирох дохиог дарна уу.',
                    textAlign: TextAlign.center,
                    style: ts(14, w: FontWeight.w500, c: C.inkSoft)),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          for (final s in _left)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _MatchCard(
                                height: 96,
                                state: _matched.contains(s.id)
                                    ? _MState.done
                                    : _selected == s.id
                                        ? _MState.selected
                                        : _MState.idle,
                                onTap: () => _pickLeft(s),
                                child: Text(s.word,
                                    textAlign: TextAlign.center,
                                    style: ts(17)),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        children: [
                          for (final s in _right)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _MatchCard(
                                height: 96,
                                state: _matched.contains(s.id)
                                    ? _MState.done
                                    : _wrongRight == s.id
                                        ? _MState.wrong
                                        : _MState.idle,
                                onTap: () => _pickRight(s),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(s.emoji,
                                        style: const TextStyle(fontSize: 28)),
                                    const SizedBox(height: 2),
                                    Text(s.hint,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: ts(9.5,
                                            w: FontWeight.w500,
                                            c: C.inkSoft,
                                            h: 1.2)),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _MState { idle, selected, done, wrong }

class _MatchCard extends StatelessWidget {
  const _MatchCard(
      {required this.child,
      required this.state,
      required this.onTap,
      required this.height});
  final Widget child;
  final _MState state;
  final VoidCallback onTap;
  final double height;
  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      _MState.idle => Colors.white,
      _MState.selected => C.lavender,
      _MState.done => C.goodBg,
      _MState.wrong => C.badBg,
    };
    return SizedBox(
      height: height,
      child: Surface(
        color: color,
        radius: 22,
        padding: const EdgeInsets.all(8),
        onTap: state == _MState.done ? null : onTap,
        child: Center(
          child: state == _MState.done
              ? const Icon(Icons.check_circle_rounded, color: C.good, size: 34)
              : child,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
//  Ахиц
// ---------------------------------------------------------------------------
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});
  @override
  Widget build(BuildContext context) {
    const days = ['Да', 'Мя', 'Лх', 'Пү', 'Ба', 'Бя', 'Ня'];
    return AppPage(
      child: Watch(builder: (context) {
        final maxV = math.max(1, app.week.reduce(math.max));
        final avg = app.weekTotal / 7;
        return Column(
          children: [
            PageHeader('Миний ахиц', onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  Surface(
                    color: C.lavender,
                    shadow: false,
                    radius: 28,
                    padding: const EdgeInsets.fromLTRB(18, 18, 8, 18),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Tag('${app.level}-Р ТҮВШИН',
                                  bg: Colors.white, size: 11),
                              const SizedBox(height: 12),
                              Text('Өдөр бүр\nилүү ойрхон.', style: ts(23, h: 1.2)),
                              const SizedBox(height: 8),
                              Text(
                                  'Дараагийн түвшин хүртэл ${app.toNextLevel} дохио',
                                  style: ts(12, w: FontWeight.w500, c: C.inkSoft)),
                            ],
                          ),
                        ),
                        const CatMascot(size: 108, pose: Pose.heart),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: _Stat('${app.learned.length}', 'Сурсан дохио', C.blue)),
                      const SizedBox(width: 10),
                      Expanded(child: _Stat('${app.history.length}', 'Хичээл', C.pink)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: _Stat('${app.minutes ~/ 60}ц ${app.minutes % 60}м',
                              'Хугацаа', C.lavender)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Surface(
                    radius: 28,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text('Энэ долоо хоног', style: ts(19))),
                            Tag('${app.weekTotal} дохио', bg: C.blue, size: 11),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('Шинээр сурсан дохионы тоо',
                            style: ts(12, w: FontWeight.w500, c: C.inkSoft)),
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 190,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (var i = 0; i < 7; i++)
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Text('${app.week[i]}', style: ts(12)),
                                      const SizedBox(height: 6),
                                      TweenAnimationBuilder<double>(
                                        tween: Tween<double>(
                                            begin: 0,
                                            end: app.week[i] / maxV * 110),
                                        duration: const Duration(milliseconds: 600),
                                        curve: Curves.easeOut,
                                        builder: (_, h, _) => Container(
                                          width: 28,
                                          height: math.max(h, 10),
                                          decoration: BoxDecoration(
                                            color: i == app.todayIndex
                                                ? C.ink
                                                : app.week[i] >= avg
                                                    ? C.primary
                                                    : C.lavender,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(days[i],
                                          style: ts(12,
                                              c: i == app.todayIndex
                                                  ? C.ink
                                                  : C.inkSoft)),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Surface(
                    color: C.pink,
                    shadow: false,
                    radius: 22,
                    onTap: () => push(context, const AchievementsPage()),
                    child: Row(
                      children: [
                        Expanded(
                            child: Text('${app.streak} өдөр дараалан суралцлаа',
                                style: ts(15))),
                        const Icon(Icons.star_border_rounded, color: C.ink),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, this.color);
  final String value;
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Surface(
        color: color,
        shadow: false,
        radius: 22,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        child: Column(
          children: [
            FittedBox(child: Text(value, style: ts(24))),
            const SizedBox(height: 4),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(11, w: FontWeight.w600)),
          ],
        ),
      );
}

// ---------------------------------------------------------------------------
//  Профайл
// ---------------------------------------------------------------------------
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});
  @override
  Widget build(BuildContext context) {
    return Watch(builder: (context) {
      final badges = _badges();
      final open = badges.where((b) => b.unlocked).length;
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Row(
            children: [
              Expanded(child: Text('Миний профайл', style: ts(26))),
              RoundBtn(
                  icon: Icons.settings_outlined,
                  onTap: () => push(context, const SettingsPage())),
            ],
          ),
          const SizedBox(height: 14),
          Surface(
            color: C.lavender,
            shadow: false,
            radius: 30,
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                children: [
                  GestureDetector(
                    onTap: () => pickAvatar(context),
                    child: Stack(
                      children: [
                        const Avatar(size: 116),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: C.primary,
                              shape: BoxShape.circle,
                              border: Border.all(color: C.lavender, width: 3),
                            ),
                            child: const Icon(Icons.camera_alt_rounded,
                                size: 19, color: C.ink),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('Зураг солих',
                      style: ts(11, w: FontWeight.w600, c: C.inkSoft)),
                  const SizedBox(height: 10),
                  Text(app.userName, style: ts(26)),
                  const SizedBox(height: 8),
                  Tag('${app.levelName} • ${app.level}-р түвшин',
                      bg: Colors.white, size: 12),
                  const SizedBox(height: 10),
                  Text('Өдөр бүр нэг шинэ ойлголцол.',
                      style: ts(13, w: FontWeight.w500, c: C.inkSoft)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _ProfStat('${app.learned.length}', 'Дохио')),
              const SizedBox(width: 10),
              Expanded(child: _ProfStat('${app.streak}', 'Өдөр')),
              const SizedBox(width: 10),
              Expanded(child: _ProfStat('${app.history.length}', 'Хичээл')),
            ],
          ),
          const SizedBox(height: 14),
          _MenuRow(Icons.star_border_rounded, 'Миний амжилтууд',
              '$open тэмдэг нээлээ',
              () => push(context, const AchievementsPage())),
          const SizedBox(height: 12),
          _MenuRow(Icons.favorite_border_rounded, 'Дуртай дохио',
              '${app.favorites.length} хадгалсан дохио',
              () => push(context, const FavoritesPage())),
          const SizedBox(height: 12),
          _MenuRow(Icons.history_rounded, 'Сургалтын түүх',
              'Сүүлд үзсэн хичээлүүд',
              () => push(context, const HistoryPage())),
          const SizedBox(height: 12),
          _MenuRow(Icons.show_chart_rounded, 'Миний ахиц',
              '${app.weekTotal} дохио энэ долоо хоногт',
              () => push(context, const ProgressPage())),
          const SizedBox(height: 18),
          if (app.loggedIn)
            BigButton(
              label: 'Гарах',
              filled: false,
              icon: Icons.logout_rounded,
              onTap: () => signOutAndGo(context),
            )
          else
            BigButton(
              label: 'Нэвтрэх',
              onTap: () => push(context, const LoginPage()),
            ),
        ],
      );
    });
  }
}

class _ProfStat extends StatelessWidget {
  const _ProfStat(this.v, this.l);
  final String v;
  final String l;
  @override
  Widget build(BuildContext context) => Surface(
        radius: 22,
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              Text(v, style: ts(26)),
              const SizedBox(height: 2),
              Text(l, style: ts(12)),
            ],
          ),
        ),
      );
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(this.icon, this.title, this.sub, this.onTap);
  final IconData icon;
  final String title;
  final String sub;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Surface(
        radius: 22,
        onTap: onTap,
        child: Row(
          children: [
            Icon(icon, size: 26, color: C.ink),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ts(16)),
                  const SizedBox(height: 2),
                  Text(sub, style: ts(12, w: FontWeight.w500, c: C.inkSoft)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: C.ink),
          ],
        ),
      );
}

class _Badge {
  _Badge(this.emoji, this.title, this.desc, this.unlocked);
  final String emoji;
  final String title;
  final String desc;
  final bool unlocked;
}

List<_Badge> _badges() => [
      _Badge('🌱', 'Анхны алхам', 'Эхний дохиогоо сур', app.learned.isNotEmpty),
      _Badge('📚', '10 дохио', '10 дохио сур', app.learned.length >= 10),
      _Badge('🏆', '50 дохио', '50 дохио сур', app.learned.length >= 50),
      _Badge('🔥', '7 өдрийн цуврал', '7 өдөр дараалан суралц', app.streak >= 7),
      _Badge('🎯', 'Мэргэн нүд', 'Зөв хариултын 90%', app.accuracy >= 90),
      _Badge('💜', 'Дуртай цуглуулагч', '3 дохиог дуртайд нэм', app.favorites.length >= 3),
      _Badge('⭐', '500 оноо', '500 оноо цуглуул', app.points >= 500),
      _Badge('🧩', 'Дасгалжигч', '30 асуултад хариул', app.answered >= 30),
    ];

class AchievementsPage extends StatelessWidget {
  const AchievementsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return AppPage(
      child: Watch(builder: (context) {
        final list = _badges();
        return Column(
          children: [
            PageHeader('Миний амжилтууд',
                onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                itemCount: list.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  mainAxisExtent: 160,
                ),
                itemBuilder: (_, i) {
                  final b = list[i];
                  return Opacity(
                    opacity: b.unlocked ? 1 : 0.45,
                    child: Surface(
                      radius: 26,
                      child: SizedBox(
                        width: double.infinity,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(b.unlocked ? b.emoji : '🔒',
                                style: const TextStyle(fontSize: 38)),
                            const SizedBox(height: 8),
                            Text(b.title,
                                textAlign: TextAlign.center, style: ts(15)),
                            const SizedBox(height: 4),
                            Text(b.desc,
                                textAlign: TextAlign.center,
                                style: ts(11, w: FontWeight.w500, c: C.inkSoft)),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      }),
    );
  }
}

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});
  @override
  Widget build(BuildContext context) {
    return AppPage(
      child: Watch(builder: (context) {
        final signs = allSigns.where((s) => app.favorites.contains(s.id)).toList();
        final lessons = categories.where((c) => app.favLessons.contains(c.id)).toList();
        return Column(
          children: [
            PageHeader('Дуртай дохио', onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  if (signs.isEmpty && lessons.isEmpty)
                    const EmptyState('Одоохондоо хоосон байна',
                        'Дохионы дэлгэрэнгүй хуудас дээрх зүрхэн тэмдгийг дарж хадгалаарай.')
                  else ...[
                    for (final s in signs) SignTile(s),
                    if (lessons.isNotEmpty) ...[
                      SectionTitle('Хадгалсан хичээлүүд'),
                      for (final c in lessons)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _MenuRow(c.icon, c.title, c.blurb,
                              () => push(context, VideoLessonPage(cat: c))),
                        ),
                    ],
                  ],
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});
  @override
  Widget build(BuildContext context) {
    return AppPage(
      child: Watch(builder: (context) {
        return Column(
          children: [
            PageHeader('Сургалтын түүх', onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  if (app.history.isEmpty)
                    const EmptyState('Түүх хоосон байна', 'Хичээл эсвэл дасгал хийвэл энд харагдана.')
                  else
                    for (final h in app.history)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Surface(
                          radius: 20,
                          child: Row(
                            children: [
                              const Icon(Icons.history_rounded, color: C.ink),
                              const SizedBox(width: 14),
                              Expanded(child: Text(h.title, style: ts(14))),
                              Text(h.label,
                                  style: ts(11, w: FontWeight.w500, c: C.inkSoft)),
                            ],
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ---------------------------------------------------------------------------
//  Тохиргоо
// ---------------------------------------------------------------------------
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _rename(BuildContext context) async {
    final c = TextEditingController(text: app.userName);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Нэр солих', style: ts(20)),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 20,
          decoration: const InputDecoration(hintText: 'Таны нэр'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Болих', style: ts(14, c: C.inkSoft))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()),
              child: Text('Хадгалах', style: ts(14))),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) app.rename(name);
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      child: Watch(builder: (context) {
        return Column(
          children: [
            PageHeader('Тохиргоо', onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  _SwitchRow('Мэдэгдэл', 'Өдөр бүрийн сануулга', app.notifications,
                      (v) => app.setSettings(n: v)),
                  const SizedBox(height: 12),
                  _SwitchRow('Дуу', 'Дасгалын дуу чимээ', app.sound,
                      (v) => app.setSettings(s: v)),
                  const SizedBox(height: 12),
                  _SwitchRow('Чичиргээ', 'Товшилтын мэдрэгдэл', app.haptics,
                      (v) => app.setSettings(h: v)),
                  const SizedBox(height: 12),
                  Surface(
                    radius: 22,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Видеоны үндсэн хурд', style: ts(16)),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final s in const [0.5, 0.75, 1.0, 1.25, 1.5])
                              GestureDetector(
                                onTap: () => app.setSettings(sp: s),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: app.speed == s ? C.primary : C.lavender,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(s == 1.0 ? '1×' : '$s×', style: ts(13)),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _MenuRow(Icons.edit_outlined, 'Нэр солих', app.userName,
                      () => _rename(context)),
                  const SizedBox(height: 12),
                  _MenuRow(Icons.language_rounded, 'Хэл', 'Монгол',
                      () => toast(context, 'Одоогоор зөвхөн Монгол хэл дэмжигдэнэ')),
                  const SizedBox(height: 12),
                  _MenuRow(Icons.refresh_rounded, 'Ахицаа шинэчлэх',
                      'Бүх сурсан дохио, оноог арилгана', () async {
                    final ok = await confirmDialog(context, 'Ахицаа шинэчлэх үү?',
                        'Сурсан дохио, оноо, түүх бүгд устна.', 'Шинэчлэх');
                    if (ok && context.mounted) {
                      app.resetProgress();
                      toast(context, 'Ахиц шинэчлэгдлээ');
                    }
                  }),
                  const SizedBox(height: 12),
                  _MenuRow(Icons.info_outline_rounded, 'OCULA-н тухай',
                      'Хувилбар 1.0.0',
                      () => toast(context, 'OCULA — Монгол дохионы хэл сурах апп')),
                  const SizedBox(height: 18),
                  if (app.loggedIn)
                    BigButton(
                      label: 'Гарах',
                      filled: false,
                      icon: Icons.logout_rounded,
                      onTap: () => signOutAndGo(context),
                    )
                  else
                    BigButton(
                      label: 'Нэвтрэх',
                      onTap: () => push(context, const LoginPage()),
                    ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow(this.title, this.sub, this.value, this.onChanged);
  final String title;
  final String sub;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => Surface(
        radius: 22,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ts(16)),
                  const SizedBox(height: 2),
                  Text(sub, style: ts(12, w: FontWeight.w500, c: C.inkSoft)),
                ],
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              thumbColor: const WidgetStatePropertyAll(Colors.white),
              trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
              trackColor: WidgetStateProperty.resolveWith((s) =>
                  s.contains(WidgetState.selected)
                      ? C.primary
                      : const Color(0xFFD9D2EA)),
            ),
          ],
        ),
      );
}


// ---------------------------------------------------------------------------
//  Профайл зураг
// ---------------------------------------------------------------------------
class Avatar extends StatelessWidget {
  const Avatar({super.key, this.size = 96});
  final double size;
  @override
  Widget build(BuildContext context) {
    return Watch(builder: (context) {
      final b = app.avatar;
      return Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: ClipOval(
          child: b != null
              ? Image.memory(b,
                  fit: BoxFit.cover,
                  width: size,
                  height: size,
                  gaplessPlayback: true)
              : Transform.scale(
                  scale: 1.55,
                  alignment: const Alignment(0, -0.5),
                  child: Image.asset('assets/cat/cat_wave.png',
                      fit: BoxFit.cover, width: size, height: size),
                ),
        ),
      );
    });
  }
}

Future<void> pickAvatar(BuildContext context) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: C.bg,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Профайл зураг', style: ts(22)),
          const SizedBox(height: 14),
          _sheetOption(ctx, Icons.photo_camera_rounded, 'Камераар авах', 'camera'),
          const SizedBox(height: 10),
          _sheetOption(
              ctx, Icons.photo_library_rounded, 'Галерейгаас сонгох', 'gallery'),
          if (app.avatar != null) ...[
            const SizedBox(height: 10),
            _sheetOption(ctx, Icons.pets_rounded, 'Муурын зураг руу буцах', 'reset'),
          ],
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  if (choice == 'reset') {
    app.setAvatar(null);
    return;
  }
  try {
    final x = await ImagePicker().pickImage(
      source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 600,
      maxHeight: 600,
      imageQuality: 80,
    );
    if (x == null) return;
    final bytes = await x.readAsBytes();
    app.setAvatar(bytes);
    if (context.mounted) toast(context, 'Профайл зураг шинэчлэгдлээ');
  } catch (_) {
    if (context.mounted) {
      toast(context, 'Зураг сонгож чадсангүй. Камер/галерейн зөвшөөрлөө шалгана уу.');
    }
  }
}

Widget _sheetOption(BuildContext ctx, IconData icon, String label, String value) =>
    Surface(
      radius: 20,
      onTap: () => Navigator.of(ctx).pop(value),
      child: Row(
        children: [
          Icon(icon, color: C.ink),
          const SizedBox(width: 14),
          Expanded(child: Text(label, style: ts(15))),
        ],
      ),
    );

Future<void> signOutAndGo(BuildContext context) async {
  final ok = await confirmDialog(
      context, 'Гарах уу?', 'Бүртгэлээсээ гарна. Ахиц чинь хадгалагдсан хэвээр байна.', 'Гарах');
  if (!ok || !context.mounted) return;
  await Auth.signOut();
  app.logout();
  currentTab.value = 0;
  if (!context.mounted) return;
  Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()), (r) => false);
}

// ---------------------------------------------------------------------------
//  iPhone хүрээ (demo-д зориулсан): статус бар, Dynamic Island, товчнууд
// ---------------------------------------------------------------------------
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    const pad = EdgeInsets.only(top: 54, bottom: 26);
    return Container(
      color: const Color(0xFFECEAF1),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(14),
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: 393,
          height: 852,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(56),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFB2B4B7),
                      Color(0xFF55585C),
                      Color(0xFFBFC1C3),
                      Color(0xFF66696C),
                    ],
                  ),
                  border: Border.all(color: const Color(0xFF25272A), width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 32,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 8,
                right: 8,
                top: 8,
                bottom: 8,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(48),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(48),
                    child: MediaQuery(
                      data: mq.copyWith(
                        size: const Size(377, 836),
                        padding: pad,
                        viewPadding: pad,
                        viewInsets: EdgeInsets.zero,
                      ),
                      child: Stack(
                        children: [
                          Positioned.fill(child: child),
                          const Positioned(
                              top: 0, left: 0, right: 0, child: _StatusBar()),
                          Positioned(
                            top: 11,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Container(
                                width: 118,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: Colors.black,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 8,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Container(
                                width: 134,
                                height: 5,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF111111),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const Positioned(left: -3, top: 112, child: _SideButton(62)),
              const Positioned(left: -3, top: 188, child: _SideButton(96)),
              const Positioned(left: -3, top: 298, child: _SideButton(96)),
              const Positioned(right: -3, top: 215, child: _SideButton(116)),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideButton extends StatelessWidget {
  const _SideButton(this.h);
  final double h;
  @override
  Widget build(BuildContext context) => Container(
        width: 4,
        height: h,
        decoration: BoxDecoration(
          color: const Color(0xFF777A7D),
          borderRadius: BorderRadius.circular(4),
        ),
      );
}

class _StatusBar extends StatefulWidget {
  const _StatusBar();
  @override
  State<_StatusBar> createState() => _StatusBarState();
}

class _StatusBarState extends State<_StatusBar> {
  Timer? _t;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final time = '${_now.hour}:${_now.minute.toString().padLeft(2, '0')}';
    const ink = Color(0xFF111111);
    return IgnorePointer(
      child: SizedBox(
        height: 54,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(34, 17, 28, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(time,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: ink,
                      letterSpacing: -0.2)),
              const Spacer(),
              CustomPaint(size: const Size(18, 12), painter: _SignalPainter()),
              const SizedBox(width: 6),
              const Icon(Icons.wifi_rounded, size: 19, color: ink),
              const SizedBox(width: 6),
              CustomPaint(size: const Size(27, 13), painter: _BatteryPainter()),
            ],
          ),
        ),
      ),
    );
  }
}

class _SignalPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0xFF111111);
    const heights = [4.0, 6.5, 9.0, 12.0];
    for (var i = 0; i < 4; i++) {
      final x = i * 5.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x, size.height - heights[i], 3, heights[i]),
            const Radius.circular(1)),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _BatteryPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const ink = Color(0xFF111111);
    final body = RRect.fromRectAndRadius(
        const Rect.fromLTWH(0.5, 0.5, 23, 12), const Radius.circular(3.6));
    canvas.drawRRect(
        body,
        Paint()
          ..color = ink.withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(2, 2, 20, 9), const Radius.circular(2.2)),
        Paint()..color = ink);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(24.5, 4.3, 2, 4.4), const Radius.circular(1.2)),
        Paint()..color = ink.withValues(alpha: 0.45));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
