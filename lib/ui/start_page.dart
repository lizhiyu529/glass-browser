import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../browser/url_input.dart';
import 'theme.dart';

/// Shown when no page is loaded yet: backdrop, wordmark and quick entries.
/// Everything here paints over a plain gradient, so the glass can use its
/// full shader without a platform view underneath.
class StartPage extends StatelessWidget {
  const StartPage({super.key, required this.onOpen});

  final ValueChanged<String> onOpen;

  static const _shortcuts = <({String label, String url, IconData icon})>[
    (label: 'GitHub', url: 'https://github.com', icon: CupertinoIcons.gift),
    (label: 'Bing', url: 'https://www.bing.com', icon: CupertinoIcons.search),
    (
      label: 'DuckDuckGo',
      url: 'https://duckduckgo.com',
      icon: CupertinoIcons.eye,
    ),
    (
      label: 'MDN',
      url: 'https://developer.mozilla.org',
      icon: CupertinoIcons.doc_text,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: kBackdrop,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 84, 20, 150),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Wordmark(),
              const SizedBox(height: 30),
              _SearchPill(onSubmit: onOpen),
              const SizedBox(height: 26),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  for (final shortcut in _shortcuts)
                    GlassButton(
                      icon: Icon(shortcut.icon, size: 16),
                      label: shortcut.label,
                      onTap: () => onOpen(shortcut.url),
                      size: GlassButtonSize.small,
                    ),
                ],
              ),
              const SizedBox(height: 30),
              GlassContainer.card(
                surfaceStyle: GlassSurfaceStyle.solid,
                child: Column(
                  children: [
                    GlassListTile(
                      leading: const Icon(CupertinoIcons.lock_shield, size: 20),
                      title: const Text('On-device only'),
                      subtitle: const Text('No accounts, no sync, no telemetry'),
                    ),
                    GlassDivider(),
                    GlassListTile(
                      leading: const Icon(CupertinoIcons.compass, size: 20),
                      title: const Text('Liquid glass chrome'),
                      subtitle: const Text('Live blur over every page'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF6EC3FF), Color(0xFF3A7BFF), Color(0xFF7B5CFF)],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x553A7BFF),
                blurRadius: 28,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(
            CupertinoIcons.compass_fill,
            size: 36,
            color: CupertinoColors.white,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Glass',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w700,
            letterSpacing: -1.0,
            color: CupertinoColors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'a liquid glass browser',
          style: TextStyle(
            fontSize: 13,
            letterSpacing: 0.4,
            color: CupertinoColors.white.withValues(alpha: 0.55),
          ),
        ),
      ],
    );
  }
}

class _SearchPill extends StatefulWidget {
  const _SearchPill({required this.onSubmit});

  final ValueChanged<String> onSubmit;

  @override
  State<_SearchPill> createState() => _SearchPillState();
}

class _SearchPillState extends State<_SearchPill> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassSearchBar(
      controller: _controller,
      placeholder: 'Search or enter address',
      onSubmitted: (value) {
        if (value.trim().isEmpty) {
          return;
        }
        widget.onSubmit(UrlInput.normalize(value));
        _controller.clear();
      },
    );
  }
}
