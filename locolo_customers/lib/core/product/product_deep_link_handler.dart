import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';

import 'product_link.dart';
import 'product_open_service.dart';

/// Listens for `lanecart://product/{id}` links and opens product details.
class ProductDeepLinkHandler {
  ProductDeepLinkHandler._();

  static final ProductDeepLinkHandler instance = ProductDeepLinkHandler._();

  final AppLinks _appLinks = AppLinks();
  final ProductOpenService _openService = ProductOpenService();

  GlobalKey<NavigatorState>? _navigatorKey;
  StreamSubscription<Uri>? _subscription;
  String? _pendingProductId;
  bool _initialized = false;

  void attachNavigator(GlobalKey<NavigatorState> key) {
    _navigatorKey = key;
    tryOpenPending();
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final initial = await _appLinks.getInitialLink();
      if (initial != null) {
        _queueFromUri(initial);
      }
    } catch (_) {}

    _subscription = _appLinks.uriLinkStream.listen(
      _queueFromUri,
      onError: (_) {},
    );
  }

  void dispose() {
    _subscription?.cancel();
    _subscription = null;
  }

  void _queueFromUri(Uri? uri) {
    if (uri == null) return;
    final id = ProductLink.parseProductId(uri);
    if (id == null) return;
    _pendingProductId = id;
    tryOpenPending();
  }

  void tryOpenPending() {
    final id = _pendingProductId;
    final context = _navigatorKey?.currentContext;
    if (id == null || context == null || !context.mounted) return;
    _pendingProductId = null;
    unawaited(_openService.openById(context, id));
  }
}
