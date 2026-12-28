// Minimal example: how IQRA boots the theme and how a custom component reads
// the tokens. This is a usage reference for the build, not a screen spec -
// screens live in docs/04-screens.md.
import 'package:flutter/material.dart';
import 'package:iqra_theme/iqra_theme.dart';

void main() {
  runApp(const IqraApp());
}

class IqraApp extends StatelessWidget {
  const IqraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IQRA',
      debugShowCheckedModeBanner: false,
      theme: IqraTheme.light(tone: IqraPageTone.paper),
      darkTheme: IqraTheme.dark(tone: IqraPageTone.night),
      themeMode: ThemeMode.system,
      builder: (BuildContext context, Widget? child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const _ExampleScreen(),
    );
  }
}

/// A card built from tokens rather than from Material's Card, because the
/// design language uses one hairline instead of a shadow in light mode.
class IqraCard extends StatelessWidget {
  const IqraCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final IqraPalette p = context.midad;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(IqraRadius.rLg),
        border: Border.all(color: p.hairline),
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(IqraSpace.s5),
        child: child,
      ),
    );
  }
}

class _ExampleScreen extends StatelessWidget {
  const _ExampleScreen();

  @override
  Widget build(BuildContext context) {
    final IqraPalette p = context.midad;
    final TextTheme t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: IqraSpace.s6),
          children: <Widget>[
            const SizedBox(height: IqraSpace.s3),
            Text('مساء الخير، محمد', style: t.headlineLarge),
            const SizedBox(height: IqraSpace.s2),
            Text('الخميس ١٥ رجب ١٤٤٨ هـ', style: t.bodySmall),
            const SizedBox(height: IqraSpace.s5),
            IqraCard(
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('الصلاة القادمة', style: t.bodySmall),
                        const SizedBox(height: IqraSpace.s2),
                        Text('المغرب', style: t.displayMedium?.copyWith(color: p.heroInk)),
                        const SizedBox(height: IqraSpace.s1),
                        Text('٥:٠١ م', style: t.headlineMedium?.copyWith(color: p.heroInk)),
                      ],
                    ),
                  ),
                  const Icon(Icons.nightlight_round, color: Color(0xFFF0A184)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
