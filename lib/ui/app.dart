import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'home.dart';
import 'theme.dart';

class GlassBrowserApp extends StatelessWidget {
  const GlassBrowserApp({super.key});

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      title: 'Glass Browser',
      debugShowCheckedModeBanner: false,
      theme: const CupertinoThemeData(
        brightness: Brightness.dark,
        primaryColor: kAccent,
        scaffoldBackgroundColor: Color(0xFF10131A),
        barBackgroundColor: Color(0x1AFFFFFF),
        textTheme: CupertinoTextThemeData(
          navTitleTextStyle: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.4,
            color: CupertinoColors.white,
          ),
        ),
      ),
      home: const BrowserHome(),
    );
  }
}
