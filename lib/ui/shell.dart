// The five-tab shell: one Navigator per tab inside an IndexedStack, so a tab
// keeps its stack and scroll when you leave it. The tab bar is the Midad bar:
// 23 dp glyph, 11 sp label, and the accent indicator hanging from the top
// hairline rather than colliding with the label.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iqra_theme/iqra_theme.dart';

import 'daily_hifz_sheet.dart';
import 'entries.dart';
import '../core/settings.dart';
import '../data/prayer.dart';
import '../core/strings.dart';
import 'adhkar_page.dart';
import 'home_page.dart';
import 'more_page.dart';
import 'prayer_block.dart';
import 'prayer_page.dart';
import 'quran_page.dart';
import 'widgets.dart';

/// The home header's first line, the date: the key a frame test uses to find
/// the page it is looking at, since the header is what every home frame shares.
const Key titleKey = ValueKey<String>('homeTitle');

class RootShell extends StatefulWidget {
  const RootShell({super.key});
  static final List<GlobalKey<NavigatorState>> navKeys =
      List<GlobalKey<NavigatorState>>.generate(5, (_) => GlobalKey<NavigatorState>());
  static final ValueNotifier<int> tab = ValueNotifier<int>(0);

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> {
  static const _items = <List<Object>>[
    <Object>['الرئيسية', Icons.home_outlined, Icons.home],
    <Object>['الصلاة', Icons.mosque_outlined, Icons.mosque],
    <Object>['القرآن', Icons.menu_book_outlined, Icons.menu_book],
    // Neither a flame nor a seated figure: the first said nothing about dhikr,
    // the second read as a yoga posture. Quotation marks are the one glyph that
    // says "words said" without borrowing the book two tabs away.
    // The shipped app's own glyph: two quotation marks. A dotted disc was put
            // here on 28 December and he rejected it on 29 December - «ليست هذه شكل
            // لوجو الأذكار، استرجع القديم الذي أرسلت لك صورة له» - and the old
            // frames show exactly these marks on the tab.
            <Object>['الأذكار', Icons.format_quote, Icons.format_quote],
    <Object>['المزيد', Icons.more_horiz, Icons.more_horiz],
  ];

  /// One rule for every tab, held by the thing that owns tab navigation: a tab
  /// is always entered at its own root.
  ///
  /// The rule hangs off the tab value itself rather than off the tap, so it
  /// holds however the tab changes - a tap, the back button, a deep link.
  /// Leaving a tab closes its sub-screens; what the man chose or counted
  /// inside is not held by those screens, it is in settings, so the state
  /// survives and only the position is dropped.
  @override
  void initState() {
    super.initState();
    // The day's question, after the first frame so it never stands between a
    // person and the app. The day is written down before it is shown, so it
    // cannot appear twice in one day, and dismissing it is final until
    // tomorrow.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // Web harness only: `?page=N` opens the mushaf at that page, so a review
      // can look at any page without a gesture the browser cannot make. The
      // shipped app never carries this parameter; on a phone Uri.base has no
      // query string and the branch never runs.
      if (kIsWeb) {
        // Web harness only: after `?now=HH:MM` pinned the clock in main, the
        // day's computed times are printed so a review can aim at the real
        // ones instead of guessing them.
        if (Uri.base.queryParameters['now'] != null) {
          final PrayerService ps = PrayerService.instance;
          String two(int v) => v.toString().padLeft(2, '0');
          final String dump = ps.today.entries
              .map((MapEntry<PrayerSlot, DateTime> e) =>
                  '${e.key.name}=${two(e.value.hour)}:${two(e.value.minute)}')
              .join(' ');
          // ignore: avoid_print
          print('iqra_TIMES ${Uri.base.queryParameters['now']} $dump');
        }
        final String? design = Uri.base.queryParameters['design'];
        final int? variant = design == null ? null : int.tryParse(design);
        if (variant != null && variant >= 4 && variant <= 6) {
          if (Uri.base.queryParameters['dark'] == '1') {
            Settings.instance.themeMode = ThemeMode.dark;
          }
          await Future<void>.delayed(const Duration(milliseconds: 500));
          if (!mounted) return;
          await Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute<void>(
              builder: (_) => DesignPreviewPage(variant: variant),
            ),
          );
          return;
        }
        final String? raw = Uri.base.queryParameters['page'];
        final int? page = raw == null ? null : int.tryParse(raw);
        if (page != null && page > 0) {
          await Future<void>.delayed(const Duration(milliseconds: 400));
          if (!mounted) return;
          await openReader(context, page: page);
          return;
        }
      }
      await maybeShowDailyHifz(context);
    });
    _lastTab = RootShell.tab.value;
    RootShell.tab.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    RootShell.tab.removeListener(_onTabChanged);
    super.dispose();
  }

  int _lastTab = 0;

  void _onTabChanged() {
    final int now = RootShell.tab.value;
    if (now == _lastTab) return;
    final int left = _lastTab;
    _lastTab = now;
    // Written down for a launch that follows a backgrounded app: that launch
    // comes back to this tab instead of the main one.
    unawaited(Settings.instance.setLastTab(now));
    RootShell.navKeys[left]
        .currentState
        ?.popUntil((Route<dynamic> r) => r.isFirst);
  }

  /// A tap on the tab you are already in closes that tab's sub-screens; a tap
  /// on another tab switches, and [_onTabChanged] closes the one being left.
  void _select(int i) {
    // A tap on the tab you are already in takes you back to that tab's first
    // screen, and on its first screen it does nothing at all.
    //
    // This is the owner's word on 30 December, and it reverses his word of 29
    // December, which is what the code used to follow («الضغط على أيقونة التاب
    // النشط بترجعني لآخر حاجة وقفت عليها — ده مش صح»). The newer instruction
    // wins: «لو دخلت جوّه تاب كذا خطوة، ودوست على نفس التاب تاني، لازم يرجعك
    // لأول شاشة في التاب».
    if (RootShell.tab.value == i) {
      final NavigatorState? nav = RootShell.navKeys[i].currentState;
      if (nav != null && nav.canPop()) {
        nav.popUntil((Route<dynamic> r) => r.isFirst);
        return;
      }
      // The mushaf reader is pushed on the root navigator, above the shell, so
      // it is not in this tab's stack: closing the tab alone would leave the
      // reader on screen over the tab it was opened from.
      final NavigatorState root = Navigator.of(context, rootNavigator: true);
      if (root.canPop()) root.popUntil((Route<dynamic> r) => r.isFirst);
      return;
    }
    RootShell.tab.value = i;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.midad;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) return;
        final nav = RootShell.navKeys[RootShell.tab.value].currentState!;
        if (nav.canPop()) {
          nav.pop();
        } else if (RootShell.tab.value != 0) {
          RootShell.tab.value = 0;
        } else {
          SystemNavigator.pop();
        }
      },
      // The shell listens to the settings itself: the tab labels and the whole
      // chrome's language come from them, and a const `home:` in the app means
      // the shell is not rebuilt when the language changes unless it asks.
      child: AnimatedBuilder(
        animation: Settings.instance,
        builder: (BuildContext context, _) => ValueListenableBuilder<int>(
        valueListenable: RootShell.tab,
        builder: (context, index, _) => Scaffold(
          body: IndexedStack(
            index: index,
            children: <Widget>[
              _tab(0, const HomePage()),
              _tab(1, const PrayerPage()),
              _tab(2, const QuranPage()),
              _tab(3, const AdhkarPage()),
              _tab(4, const MorePage()),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: p.surface,
              border: Border(top: BorderSide(color: p.hairline)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                // The frame's bar is 83dp; at 68 the tabs sat lower and the
                // bar read as a strip rather than a bar.
                height: 82,
                child: Row(
                  children: List<Widget>.generate(_items.length, (i) {
                    final on = i == index;
                    final item = _items[i];
                    return Expanded(
                      child: InkWell(
                        splashColor: Colors.transparent,
                        highlightColor: p.surfaceSunken.withAlpha(90),
                        onTap: () => _select(i),
                        child: Stack(
                          alignment: Alignment.topCenter,
                          children: <Widget>[
                            if (on)
                              Container(
                                width: 26,
                                height: 3,
                                decoration: BoxDecoration(
                                  color: p.accent,
                                  borderRadius: const BorderRadius.vertical(
                                      bottom: Radius.circular(3)),
                                ),
                              ),
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                item[0] == 'الأذكار'
                                    ? MisbahaIcon(
                                        size: 23,
                                        color: on ? p.prayerNext : p.inkTertiary,
                                      )
                                    : item[0] == 'الصلاة'
                                        ? MihrabIcon(
                                            size: 23,
                                            color:
                                                on ? p.prayerNext : p.inkTertiary,
                                          )
                                        : Icon(
                                        on
                                            ? item[2] as IconData
                                            : item[1] as IconData,
                                        size: 23,
                                        color: on ? p.prayerNext : p.inkTertiary,
                                      ),
                                const SizedBox(height: 4),
                                Text(
                                  // The tab's own words, in the chosen language:
                                  // the list holds the Arabic keys.
                                  Tr.t(item[0] as String),
                                  style: TextStyle(
                                    fontSize: IqraType.micro.size,
                                    height: 1.35,
                                    fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                                    color: on ? p.prayerNext : p.inkTertiary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _tab(int i, Widget root) {
    // A tab that is not on screen does not animate. IndexedStack keeps every
    // tab alive and laid out, and without this every looping light on the four
    // hidden tabs went on ticking - the card's drift and the ring's sheen ran
    // all day behind whatever the person was actually looking at. TickerMode
    // mutes them and they pick up where they were when the tab comes back, so
    // nothing restarts (owner, 30 December: the card's light must never stop
    // and start again, and it must not cost battery while unseen).
    return TickerMode(
      enabled: RootShell.tab.value == i,
      child: _tabBody(i, root),
    );
  }

  Widget _tabBody(int i, Widget root) {
    return Navigator(
      key: RootShell.navKeys[i],
      observers: <NavigatorObserver>[PlaceRoutes.tabs[i]],
      onGenerateRoute: (settings) => MaterialPageRoute<dynamic>(
        settings: settings,
        builder: (_) => root,
      ),
    );
  }
}
