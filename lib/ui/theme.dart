import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// Shared optics so every glass surface in the app refracts the same way.
///
/// `platformViewMode: passthrough` is what keeps the glass readable over the
/// WebView: it lets the page show through where the backdrop texture sampled
/// nothing instead of painting an opaque fallback colour.
const kGlassSettings = LiquidGlassSettings(
  thickness: 22,
  blur: 4,
  refractiveIndex: 1.5,
  lightIntensity: 0.5,
  chromaticAberration: 0.01,
  saturation: 1.4,
  platformViewMode: PlatformViewGlassMode.passthrough,
);

const kAccent = CupertinoColors.activeBlue;

/// The app's backdrop: a deep indigo wash that glass reads well against.
const kBackdrop = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF10131A), Color(0xFF182238), Color(0xFF2A2342)],
  ),
);

/// Edge-to-edge chrome so the page runs under the status and navigation bars
/// instead of leaving opaque strips around the glass.
Future<void> applySystemChrome() async {
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(0x00000000),
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0x00000000),
      systemNavigationBarDividerColor: Color(0x00000000),
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
    ),
  );
}
