import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:webview_flutter/webview_flutter.dart';

import '../url_input.dart';

/// One browser tab. Owns exactly one [WebViewController] for its whole life so
/// switching tabs never reloads the page.
class BrowserTab {
  BrowserTab({required this.id, required String initialUrl})
      : _url = ValueNotifier<String>(initialUrl) {
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFFFFFFF))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            _url.value = url;
            loading.value = true;
            progress.value = 0.0;
            error.value = null;
          },
          onProgress: (value) {
            progress.value = (value / 100).clamp(0.0, 1.0);
          },
          onPageFinished: (url) {
            _url.value = url;
            loading.value = false;
            progress.value = 1.0;
            _syncTitle();
          },
          onUrlChange: (change) {
            final changed = change.url;
            if (changed != null) {
              _url.value = changed;
            }
          },
          onWebResourceError: (failure) {
            if (failure.isForMainFrame == false) {
              return;
            }
            loading.value = false;
            error.value = failure.description;
          },
        ),
      )
      ..loadRequest(Uri.parse(initialUrl));
  }

  final int id;
  final ValueNotifier<String> _url;
  final ValueNotifier<String> title = ValueNotifier<String>('New Tab');
  final ValueNotifier<bool> loading = ValueNotifier<bool>(true);
  final ValueNotifier<double> progress = ValueNotifier<double>(0.0);
  final ValueNotifier<String?> error = ValueNotifier<String?>(null);
  late final WebViewController controller;

  String get url => _url.value;

  String get host => UrlInput.displayHost(_url.value);

  /// Loads a user-typed string, normalising bare hosts and search terms.
  Future<void> load(String raw) async {
    final target = UrlInput.normalize(raw);
    error.value = null;
    loading.value = true;
    await controller.loadRequest(Uri.parse(target));
  }

  Future<void> reload() async {
    error.value = null;
    loading.value = true;
    await controller.reload();
  }

  Future<void> stop() async {
    loading.value = false;
    await controller.currentUrl();
  }

  Future<bool> goBack() async {
    if (!await controller.canGoBack()) {
      return false;
    }
    await controller.goBack();
    return true;
  }

  Future<bool> goForward() async {
    if (!await controller.canGoForward()) {
      return false;
    }
    await controller.goForward();
    return true;
  }

  Future<void> _syncTitle() async {
    try {
      final pageTitle = await controller.getTitle();
      if (pageTitle != null && pageTitle.trim().isNotEmpty) {
        title.value = pageTitle.trim();
        return;
      }
    } catch (_) {
      // Title reads can fail while the platform view is detaching.
    }
    title.value = host;
  }

  void dispose() {
    _url.dispose();
    title.dispose();
    loading.dispose();
    progress.dispose();
    error.dispose();
  }
}
