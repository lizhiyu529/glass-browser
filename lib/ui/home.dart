import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../browser/tab.dart';
import '../browser/url_input.dart';
import 'address_sheet.dart';
import 'chrome.dart';
import 'start_page.dart';
import 'theme.dart';

class BrowserHome extends StatefulWidget {
  const BrowserHome({super.key});

  @override
  State<BrowserHome> createState() => _BrowserHomeState();
}

class _BrowserHomeState extends State<BrowserHome> {
  static const _homeUrl = 'https://www.bing.com';

  final List<BrowserTab> _tabs = <BrowserTab>[];
  int _activeIndex = 0;
  int _nextId = 0;
  bool _startPageVisible = true;

  BrowserTab get _active => _tabs[_activeIndex];

  @override
  void initState() {
    super.initState();
    _installTab(_createTab());
  }

  @override
  void dispose() {
    for (final tab in _tabs) {
      tab.dispose();
    }
    super.dispose();
  }

  BrowserTab _createTab() {
    final tab = BrowserTab(id: _nextId++, initialUrl: _homeUrl);
    tab.title.addListener(_refreshOnTitle);
    return tab;
  }

  /// Adds the tab without touching [setState]; callers decide how to rebuild.
  void _installTab(BrowserTab tab) {
    _tabs.add(tab);
    _activeIndex = _tabs.length - 1;
    _startPageVisible = true;
  }

  void _newTab() {
    final tab = _createTab();
    setState(() => _installTab(tab));
  }

  void _refreshOnTitle() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _open(String raw) async {
    final tab = _active;
    setState(() => _startPageVisible = false);
    await tab.load(raw);
  }

  Future<void> _showAddressSheet() async {
    await GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      platformViewBackdrop: true,
      builder: (sheetContext) => InheritedGlassSurfaceStyle(
        surfaceStyle: GlassSurfaceStyle.solid,
        child: AddressSheet(
          initialText: _active.url == 'about:blank' ? '' : _active.url,
          onSubmit: _open,
        ),
      ),
    );
  }

  Future<void> _showTabs() async {
    await GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.medium, GlassSheetDetent.large},
      surfaceStyle: GlassSurfaceStyle.solid,
      platformViewBackdrop: true,
      builder: (sheetContext) => InheritedGlassSurfaceStyle(
        surfaceStyle: GlassSurfaceStyle.solid,
        child: _TabList(
          tabs: List<BrowserTab>.unmodifiable(_tabs),
          activeIndex: _activeIndex,
          onSelect: (index) {
            Navigator.of(sheetContext).pop();
            setState(() {
              _activeIndex = index;
              _startPageVisible = false;
            });
          },
          onClose: (index) {
            Navigator.of(sheetContext).pop();
            _closeTab(index);
          },
          onNewTab: () {
            Navigator.of(sheetContext).pop();
            _newTab();
          },
        ),
      ),
    );
  }

  void _closeTab(int index) {
    if (_tabs.length == 1) {
      return;
    }
    final removed = _tabs.removeAt(index);
    removed.title.removeListener(_refreshOnTitle);
    removed.dispose();
    setState(() {
      if (_activeIndex >= _tabs.length) {
        _activeIndex = _tabs.length - 1;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tab = _active;
    return GlassPage(
      edgeToEdge: true,
      statusBarStyle: GlassStatusBarStyle.light,
      child: CupertinoPageScaffold(
        backgroundColor: const Color(0xFF0E1116),
        child: Stack(
          children: [
            Positioned.fill(
              child: _SurfaceHost(
                tabs: _tabs,
                activeIndex: _activeIndex,
                showStart: _startPageVisible,
                onOpen: _open,
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: BrowserChrome(
                    title: tab.title.value,
                    secure: UrlInput.isSecure(tab.url),
                    onOpenAddress: _showAddressSheet,
                    actions: [
                      _GlassAction(
                        icon: CupertinoIcons.chevron_back,
                        onTap: () => tab.goBack(),
                        label: 'Back',
                      ),
                      _GlassAction(
                        icon: CupertinoIcons.chevron_forward,
                        onTap: () => tab.goForward(),
                        label: 'Forward',
                      ),
                      _GlassAction(
                        icon: CupertinoIcons.square_on_square,
                        onTap: _showTabs,
                        label: 'Tabs',
                        badge: _tabs.length,
                      ),
                      _GlassAction(
                        icon: CupertinoIcons.add,
                        onTap: _newTab,
                        label: 'New tab',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SurfaceHost extends StatelessWidget {
  const _SurfaceHost({
    required this.tabs,
    required this.activeIndex,
    required this.showStart,
    required this.onOpen,
  });

  final List<BrowserTab> tabs;
  final int activeIndex;
  final bool showStart;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Stack(
            children: [
              for (var i = 0; i < tabs.length; i++)
                Offstage(
                  offstage: i != activeIndex,
                  child: WebViewWidget(controller: tabs[i].controller),
                ),
            ],
          ),
        ),
        if (showStart)
          Positioned.fill(child: StartPage(onOpen: onOpen)),
      ],
    );
  }
}

class _GlassAction extends StatelessWidget {
  const _GlassAction({
    required this.icon,
    required this.onTap,
    required this.label,
    this.badge,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String label;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final button = GlassIconButton(
      icon: Icon(icon, size: 20),
      onPressed: onTap,
      buttonSize: GlassButtonSize.medium,
      platformViewBackdrop: true,
      semanticLabel: label,
    );
    if (badge == null) {
      return button;
    }
    return GlassBadge(count: badge!, child: button);
  }
}

class _TabList extends StatelessWidget {
  const _TabList({
    required this.tabs,
    required this.activeIndex,
    required this.onSelect,
    required this.onClose,
    required this.onNewTab,
  });

  final List<BrowserTab> tabs;
  final int activeIndex;
  final ValueChanged<int> onSelect;
  final ValueChanged<int> onClose;
  final VoidCallback onNewTab;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Tabs',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
            ),
            GlassButton(
              icon: const Icon(CupertinoIcons.add, size: 16),
              label: 'New',
              onTap: onNewTab,
              size: GlassButtonSize.small,
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < tabs.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GlassListTile(
              leading: Icon(
                i == activeIndex
                    ? CupertinoIcons.circle_fill
                    : CupertinoIcons.circle,
                size: 12,
                color: i == activeIndex ? kAccent : CupertinoColors.systemGrey,
              ),
              title: Text(
                tabs[i].title.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                tabs[i].host,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: GlassIconButton(
                icon: const Icon(CupertinoIcons.xmark, size: 15),
                onPressed: () => onClose(i),
                size: 32,
                style: GlassButtonStyle.transparent,
                semanticLabel: 'Close tab',
              ),
              onTap: () => onSelect(i),
            ),
          ),
      ],
    );
  }
}
