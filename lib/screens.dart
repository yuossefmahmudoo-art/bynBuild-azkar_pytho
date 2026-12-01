import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data.dart';
import 'services.dart';

// ---------- أدوات مشتركة ----------
Route<T> fadeSlide<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 450),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, a, __, child) {
        final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: c,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
                .animate(c),
            child: child,
          ),
        );
      },
    );

class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const Pressable({super.key, required this.child, required this.onTap});
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => down = true),
        onTapUp: (_) {
          setState(() => down = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => down = false),
        child: AnimatedScale(
          scale: down ? 0.94 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}

class FadeIn extends StatelessWidget {
  final Widget child;
  final int i;
  const FadeIn({super.key, required this.child, this.i = 0});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: Duration(milliseconds: 400 + i * 80),
        curve: Curves.easeOutCubic,
        builder: (_, v, c) => Opacity(
          opacity: v,
          child: Transform.translate(offset: Offset(0, 24 * (1 - v)), child: c),
        ),
        child: child,
      );
}

Widget numSwitcher(String text, TextStyle style) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
      child: Text(text, key: ValueKey(text), style: style),
    );

// ---------- الإطار الرئيسي ----------
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _firstRun());
  }

  Future<void> _firstRun() async {
    if (prefs.getBool('asked') == true) {
      if (await Notif.hasPermission()) Notif.reschedule();
      return;
    }
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.notifications_active_rounded, size: 40),
        title: const Text('تفعيل التنبيهات'),
        content: const Text(
            'محتاجين إذن الإشعارات علشان نفكّرك بأذكار الصباح والمساء والصلاة على النبي ﷺ.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('لاحقًا')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('السماح')),
        ],
      ),
    );
    await prefs.setBool('asked', true);
    if (ok == true) {
      final granted = await Notif.request();
      if (granted) await Notif.reschedule();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeTab(onGo: (i) => setState(() => tab = i)),
      const TasbeehTab(),
      const DuasTab(),
      const SettingsTab(),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: KeyedSubtree(key: ValueKey(tab), child: pages[tab]),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'الرئيسية'),
          NavigationDestination(
              icon: Icon(Icons.touch_app_outlined),
              selectedIcon: Icon(Icons.touch_app_rounded),
              label: 'التسبيح'),
          NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: 'الأدعية'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings_rounded),
              label: 'الإعدادات'),
        ],
      ),
    );
  }
}

// ---------- الرئيسية ----------
class HomeTab extends StatefulWidget {
  final void Function(int) onGo;
  const HomeTab({super.key, required this.onGo});
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  int get sal => prefs.getInt('sal_${today()}') ?? 0;

  Future<void> _open(bool morning) async {
    await Navigator.push(context, fadeSlide(AzkarScreen(morning: morning)));
    if (mounted) setState(() {});
  }

  void _salawat() {
    HapticFeedback.mediumImpact();
    prefs.setInt('sal_${today()}', sal + 1);
    setState(() {});
  }

  Widget _tile(IconData icon, String title, String sub, List<Color> colors,
      VoidCallback onTap,
      {double? p}) {
    return Expanded(
      child: Pressable(
        onTap: onTap,
        child: Container(
          height: 160,
          margin: const EdgeInsets.all(6),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: colors,
                begin: Alignment.topRight,
                end: Alignment.bottomLeft),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: Colors.white, size: 34),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(sub,
                      style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  if (p != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                          value: p,
                          minHeight: 6,
                          backgroundColor: Colors.white24,
                          color: Colors.white),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final h = DateTime.now().hour;
    final greet =
        h < 12 ? 'صباح الخير ☀️' : (h < 18 ? 'نهارك سعيد 🌤️' : 'مساء الخير 🌙');
    final morningNow = h < 14;
    final mp = azProgress(true), ep = azProgress(false);
    final td = prefs.getInt('td_${today()}') ?? 0;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        FadeIn(
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 30),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                  colors: [Color(0xFF0F766E), Color(0xFF115E59)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(greet,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                const Text('﴿ فَاذْكُرُونِي أَذْكُرْكُمْ ﴾',
                    style: TextStyle(color: Colors.white70, fontSize: 20)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        FadeIn(
          i: 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(children: [
              _tile(
                  morningNow ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded,
                  morningNow ? 'أذكار الصباح' : 'أذكار المساء',
                  'الأنسب لوقتك الآن',
                  morningNow
                      ? const [Color(0xFFF59E0B), Color(0xFFD97706)]
                      : const [Color(0xFF4338CA), Color(0xFF312E81)],
                  () => _open(morningNow),
                  p: morningNow ? mp : ep),
              _tile(
                  morningNow ? Icons.nights_stay_rounded : Icons.wb_sunny_rounded,
                  morningNow ? 'أذكار المساء' : 'أذكار الصباح',
                  'اضغط للفتح',
                  morningNow
                      ? const [Color(0xFF4338CA), Color(0xFF312E81)]
                      : const [Color(0xFFF59E0B), Color(0xFFD97706)],
                  () => _open(!morningNow),
                  p: morningNow ? ep : mp),
            ]),
          ),
        ),
        FadeIn(
          i: 2,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(children: [
              _tile(Icons.touch_app_rounded, 'التسبيح', 'اليوم: $td',
                  const [Color(0xFF0D9488), Color(0xFF0F766E)],
                  () => widget.onGo(1)),
              _tile(Icons.menu_book_rounded, 'الأدعية', '${duas.length} دعاء',
                  const [Color(0xFFBE185D), Color(0xFF9D174D)],
                  () => widget.onGo(2)),
            ]),
          ),
        ),
        FadeIn(
          i: 3,
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFFCA8A04), Color(0xFFA16207)]),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(children: [
              const Text('اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      height: 1.8,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              numSwitcher(
                  '$sal',
                  const TextStyle(
                      color: Colors.white,
                      fontSize: 46,
                      fontWeight: FontWeight.bold)),
              const Text('صلاة على النبي ﷺ اليوم',
                  style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 14),
              Pressable(
                onTap: _salawat,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 36, vertical: 14),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.favorite_rounded, color: Color(0xFFA16207)),
                    SizedBox(width: 8),
                    Text('صلِّ على النبي ﷺ',
                        style: TextStyle(
                            color: Color(0xFFA16207),
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                  ]),
                ),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

// ---------- شاشة الأذكار ----------
class AzkarScreen extends StatefulWidget {
  final bool morning;
  const AzkarScreen({super.key, required this.morning});
  @override
  State<AzkarScreen> createState() => _AzkarScreenState();
}

class _AzkarScreenState extends State<AzkarScreen> {
  late List<int> left;

  @override
  void initState() {
    super.initState();
    final s = prefs.getStringList(azKey(widget.morning));
    left = (s != null && s.length == azkar.length)
        ? s.map(int.parse).toList()
        : azkar.map((z) => z.n).toList();
  }

  void _save() =>
      prefs.setStringList(azKey(widget.morning), left.map((e) => '$e').toList());

  void _tap(int i) {
    if (left[i] == 0) return;
    setState(() => left[i]--);
    left[i] == 0 ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
    _save();
  }

  void _reset() {
    setState(() => left = azkar.map((z) => z.n).toList());
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final total = azkar.length;
    final done = left.where((x) => x == 0).length;
    final all = done == total;
    final colors = widget.morning
        ? const [Color(0xFFF59E0B), Color(0xFFD97706)]
        : const [Color(0xFF4338CA), Color(0xFF312E81)];
    return Scaffold(
      body: Column(children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
                colors: colors,
                begin: Alignment.topRight,
                end: Alignment.bottomLeft),
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 18),
              child: Column(children: [
                Row(children: [
                  IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_rounded,
                          color: Colors.white)),
                  Expanded(
                    child: Text(widget.morning ? 'أذكار الصباح' : 'أذكار المساء',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold)),
                  ),
                  IconButton(
                      tooltip: 'إعادة',
                      onPressed: _reset,
                      icon: const Icon(Icons.refresh_rounded, color: Colors.white)),
                ]),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: done / total),
                    duration: const Duration(milliseconds: 400),
                    builder: (_, v, __) => ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                          value: v,
                          minHeight: 10,
                          backgroundColor: Colors.white24,
                          color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    all ? 'تقبّل الله منك 🤍' : 'أتممت $done من $total • اضغط على الذكر للعدّ',
                    key: ValueKey(all),
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ]),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(top: 8, bottom: 24),
            itemCount: total,
            itemBuilder: (_, i) {
              final z = azkar[i];
              final l = left[i];
              final fin = l == 0;
              return FadeIn(
                i: i < 5 ? i : 0,
                child: Pressable(
                  onTap: () => _tap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: fin
                          ? cs.primaryContainer.withOpacity(0.55)
                          : cs.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                          color: fin ? cs.primary : Colors.transparent, width: 1.5),
                    ),
                    child: Column(children: [
                      Text(widget.morning ? z.m : z.e,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 21, height: 1.9, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: Text(z.src,
                              style: TextStyle(
                                  fontSize: 12.5, color: cs.onSurfaceVariant)),
                        ),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          transitionBuilder: (c, a) =>
                              ScaleTransition(scale: a, child: c),
                          child: fin
                              ? Icon(Icons.check_circle_rounded,
                                  key: const ValueKey('ok'),
                                  color: cs.primary,
                                  size: 36)
                              : CircleAvatar(
                                  key: ValueKey(l),
                                  radius: 22,
                                  backgroundColor: cs.primary,
                                  child: Text('$l',
                                      style: TextStyle(
                                          color: cs.onPrimary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16)),
                                ),
                        ),
                      ]),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

// ---------- التسبيح ----------
class TasbeehTab extends StatefulWidget {
  const TasbeehTab({super.key});
  @override
  State<TasbeehTab> createState() => _TasbeehTabState();
}

class _TasbeehTabState extends State<TasbeehTab> {
  late int sel = prefs.getInt('t_sel') ?? 0;
  late int target = prefs.getInt('t_target') ?? 33;
  int get c => prefs.getInt('t_c_$sel') ?? 0;

  void _tap() {
    final n = c + 1;
    prefs.setInt('t_c_$sel', n);
    prefs.setInt('td_${today()}', (prefs.getInt('td_${today()}') ?? 0) + 1);
    n % target == 0 ? HapticFeedback.heavyImpact() : HapticFeedback.selectionClick();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final count = c;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        const SizedBox(height: 8),
        const Text('التسبيح',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < phrases.length; i++)
              ChoiceChip(
                label: Text(phrases[i].length > 22
                    ? '${phrases[i].substring(0, 20)}…'
                    : phrases[i]),
                selected: sel == i,
                onSelected: (_) {
                  prefs.setInt('t_sel', i);
                  setState(() => sel = i);
                },
              ),
          ],
        ),
        const SizedBox(height: 22),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(phrases[sel],
              key: ValueKey(sel),
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 24,
                  height: 1.8,
                  fontWeight: FontWeight.bold,
                  color: cs.primary)),
        ),
        const SizedBox(height: 16),
        Stack(alignment: Alignment.center, children: [
          SizedBox(
            width: 270,
            height: 270,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: (count % target) / target),
              duration: const Duration(milliseconds: 250),
              builder: (_, v, __) => CircularProgressIndicator(
                value: v,
                strokeWidth: 12,
                strokeCap: StrokeCap.round,
                backgroundColor: cs.surfaceContainerHighest,
              ),
            ),
          ),
          Pressable(
            onTap: _tap,
            child: Container(
              width: 220,
              height: 220,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                    colors: [Color(0xFF14B8A6), Color(0xFF0F766E)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft),
              ),
              child: Center(
                child: numSwitcher(
                    '$count',
                    const TextStyle(
                        color: Colors.white,
                        fontSize: 64,
                        fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        Text('الدورات المكتملة: ${count ~/ target}   •   اليوم: ${prefs.getInt('td_${today()}') ?? 0}',
            style: TextStyle(color: cs.onSurfaceVariant)),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final t in const [33, 100, 1000])
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text('$t'),
                selected: target == t,
                onSelected: (_) {
                  prefs.setInt('t_target', t);
                  setState(() => target = t);
                },
              ),
            ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            tooltip: 'تصفير',
            onPressed: () {
              prefs.setInt('t_c_$sel', 0);
              setState(() {});
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ]),
        const SizedBox(height: 24),
      ]),
    );
  }
}

// ---------- الأدعية ----------
class DuasTab extends StatefulWidget {
  const DuasTab({super.key});
  @override
  State<DuasTab> createState() => _DuasTabState();
}

class _DuasTabState extends State<DuasTab> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final list = duas.where((d) => d.title.contains(q) || d.text.contains(q)).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: TextField(
          onChanged: (v) => setState(() => q = v.trim()),
          decoration: InputDecoration(
            hintText: 'ابحث في الأدعية',
            prefixIcon: const Icon(Icons.search_rounded),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
          ),
        ),
      ),
      Expanded(
        child: list.isEmpty
            ? const Center(child: Text('لا توجد نتائج'))
            : ListView.builder(
                padding: const EdgeInsets.only(bottom: 20),
                itemCount: list.length,
                itemBuilder: (_, i) => FadeIn(
                    i: i < 6 ? i : 0, child: _DuaCard(dua: list[i])),
              ),
      ),
    ]);
  }
}

class _DuaCard extends StatefulWidget {
  final Dua dua;
  const _DuaCard({required this.dua});
  @override
  State<_DuaCard> createState() => _DuaCardState();
}

class _DuaCardState extends State<_DuaCard> {
  bool open = false;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 0,
      color: cs.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => setState(() => open = !open),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(widget.dua.title,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                ),
                AnimatedRotation(
                  turns: open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 300),
                  child: const Icon(Icons.keyboard_arrow_down_rounded),
                ),
              ]),
              if (open) ...[
                const SizedBox(height: 12),
                Text(widget.dua.text,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 21, height: 1.9)),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: widget.dua.text));
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم النسخ')));
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('نسخ'),
                  ),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

// ---------- الإعدادات ----------
class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});
  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  bool perm = false;
  static const every = {
    0: 'إيقاف',
    1: 'كل ساعة',
    2: 'كل ساعتين',
    3: 'كل 3 ساعات',
    4: 'كل 4 ساعات',
    6: 'كل 6 ساعات',
  };

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final p = await Notif.hasPermission();
    if (mounted) setState(() => perm = p);
  }

  Future<void> _changed() async {
    if (!perm) perm = await Notif.request();
    await Notif.reschedule();
    if (mounted) setState(() {});
  }

  Future<void> _pick(String k) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
          hour: prefs.getInt('${k}_h') ?? (k == 'm' ? 6 : 17),
          minute: prefs.getInt('${k}_m') ?? 0),
    );
    if (t == null) return;
    await prefs.setInt('${k}_h', t.hour);
    await prefs.setInt('${k}_m', t.minute);
    await _changed();
  }

  Widget _timeTile(String k, String title, IconData icon, int defH) {
    final on = prefs.getBool('${k}_on') ?? true;
    final t = TimeOfDay(
        hour: prefs.getInt('${k}_h') ?? defH, minute: prefs.getInt('${k}_m') ?? 0);
    return Card(
      elevation: 0,
      child: SwitchListTile(
        secondary: Icon(icon),
        title: Text(title),
        subtitle: Text('الساعة ${t.format(context)}'),
        value: on,
        onChanged: (v) async {
          await prefs.setBool('${k}_on', v);
          await _changed();
        },
        // الضغط المطوّل لتغيير الوقت
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sEvery = prefs.getInt('s_every') ?? 2;
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('الإعدادات',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
      const SizedBox(height: 14),
      Card(
        elevation: 0,
        color: perm ? cs.primaryContainer : cs.errorContainer,
        child: ListTile(
          leading: Icon(perm
              ? Icons.notifications_active_rounded
              : Icons.notifications_off_rounded),
          title: Text(perm ? 'التنبيهات مفعّلة' : 'التنبيهات غير مفعّلة'),
          subtitle: perm ? null : const Text('اضغط للسماح بإرسال الإشعارات'),
          trailing: perm
              ? null
              : FilledButton(
                  onPressed: () async {
                    perm = await Notif.request();
                    await Notif.reschedule();
                    if (mounted) setState(() {});
                  },
                  child: const Text('سماح')),
        ),
      ),
      const SizedBox(height: 10),
      _timeTile('m', 'تذكير أذكار الصباح', Icons.wb_sunny_rounded, 6),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: TextButton.icon(
            onPressed: () => _pick('m'),
            icon: const Icon(Icons.schedule_rounded),
            label: const Text('تغيير الوقت')),
      ),
      _timeTile('e', 'تذكير أذكار المساء', Icons.nights_stay_rounded, 17),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: TextButton.icon(
            onPressed: () => _pick('e'),
            icon: const Icon(Icons.schedule_rounded),
            label: const Text('تغيير الوقت')),
      ),
      const SizedBox(height: 6),
      const Text('تذكير الصلاة على النبي ﷺ',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final e in every.entries)
          ChoiceChip(
            label: Text(e.value),
            selected: sEvery == e.key,
            onSelected: (_) async {
              await prefs.setInt('s_every', e.key);
              await _changed();
            },
          ),
      ]),
      const SizedBox(height: 4),
      Text('التذكير يعمل يوميًا من الساعة 9 صباحًا حتى 10 مساءً.',
          style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5)),
      const SizedBox(height: 16),
      FilledButton.tonalIcon(
        onPressed: () async {
          if (!perm) perm = await Notif.request();
          if (perm) await Notif.test();
          if (mounted) setState(() {});
        },
        icon: const Icon(Icons.send_rounded),
        label: const Text('جرّب إشعار الآن'),
      ),
      const SizedBox(height: 16),
      Text(
          'ملاحظة: في بعض الهواتف (شاومي، هواوي، أوبو...) لازم تسمح للتطبيق بالعمل في الخلفية وتستثنيه من توفير البطارية علشان التنبيهات توصل في وقتها.',
          style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5, height: 1.6)),
      const SizedBox(height: 20),
    ]);
  }
}
