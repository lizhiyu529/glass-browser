import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../browser/tab.dart';

/// Keeps every tab's WebView mounted so switching tabs keeps page state, and
/// only the active one is visible and interactive.
class BrowserSurfaces extends StatelessWidget {
  const BrowserSurfaces({
    super.key,
    required this.tabs,
    required this.activeIndex,
  });

  final List<BrowserTab> tabs;
  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        for (var i = 0; i < tabs.length; i++)
          Offstage(
            offstage: i != activeIndex,
            child: WebViewWidget(controller: tabs[i].controller),
          ),
      ],
    );
  }
}

/// The floating glass chrome: address pill on top, action row at the bottom.
class BrowserChrome extends StatelessWidget {
  const BrowserChrome({
    super.key,
    required this.title,
    required this.secure,
    required this.onOpenAddress,
    required this.actions,
  });

  final String title;
  final bool secure;
  final VoidCallback onOpenAddress;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GlassContainer(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          shape: const LiquidRoundedSuperellipse(borderRadius: 22),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onOpenAddress,
            child: Row(
              children: [
                Icon(
                  secure
                      ? CupertinoIcons.lock_fill
                      : CupertinoIcons.exclamationmark_triangle_fill,
                  size: 13,
                  color: secure
                      ? CupertinoColors.systemGrey
                      : CupertinoColors.systemOrange,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: actions,
        ),
      ],
    );
  }
}
