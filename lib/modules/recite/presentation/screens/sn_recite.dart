import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:quran/core/services/config/app_config.dart';
import 'package:quran/core/theme/brand_colors.dart';
import 'package:quran/core/utils/helper/link_helper.dart';
import 'package:quran/core/widgets/w_app_button.dart';
import 'package:quran/core/widgets/w_empty_state.dart';
import 'package:quran/core/widgets/w_gradient_app_bar.dart';
import 'package:quran/core/widgets/w_loading_overlay.dart';
import 'package:quran/core/widgets/w_shared_scaffold.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

/// Home › Recite: the recitation checker at [AppConfig.reciteUrl] in a web view.
///
/// Home routes here only once the microphone is granted (see `SNHome`), so the
/// page's own microphone requests are granted without asking again. Navigation
/// stays on the recite site — anything off it opens outside the app — so that
/// grant never reaches another origin.
///
/// The page listens through the Web Speech API, not raw capture, so the mic
/// grant alone isn't enough: Android also needs the `RecognitionService`
/// `<queries>` entry in the manifest, and iOS `NSSpeechRecognitionUsageDescription`.
/// Without them the page reports the mic as not allowed.
class SNRecite extends StatefulWidget {
  const SNRecite({super.key});

  @override
  State<SNRecite> createState() => _SNReciteState();
}

class _SNReciteState extends State<SNRecite> {
  static final Uri _home = Uri.parse(AppConfig.reciteUrl);

  late final WebViewController _controller = _buildController();
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _controller.loadRequest(_home);
  }

  WebViewController _buildController() {
    // WKWebView: play the page's audio inline instead of in the native player.
    final PlatformWebViewControllerCreationParams params =
        WebViewPlatform.instance is WebKitWebViewPlatform
        ? WebKitWebViewControllerCreationParams(allowsInlineMediaPlayback: true)
        : const PlatformWebViewControllerCreationParams();

    return WebViewController.fromPlatformCreationParams(
        params,
        onPermissionRequest: _onPermissionRequest,
      )
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigationRequest,
          onPageStarted: (_) => _setStatus(loading: true, error: false),
          onPageFinished: (_) => _setStatus(loading: false),
          onWebResourceError: (error) {
            // A failed image or script shouldn't blank the page — only the
            // page itself failing does.
            if (error.isForMainFrame ?? true) {
              _setStatus(loading: false, error: true);
            }
          },
        ),
      );
  }

  /// Grants the microphone — the one resource Home asked the user for — and
  /// refuses everything else (the camera, protected media).
  void _onPermissionRequest(WebViewPermissionRequest request) {
    final micOnly = request.types.every(
      (type) => type == WebViewPermissionResourceType.microphone,
    );
    if (micOnly) {
      request.grant();
    } else {
      request.deny();
    }
  }

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (!request.isMainFrame || uri == null || _staysInApp(uri)) {
      return NavigationDecision.navigate;
    }
    // Another site, or mailto:/tel: — hand it to the app that owns it.
    LinkHelper.open(uri);
    return NavigationDecision.prevent;
  }

  /// The recite site itself (any subdomain), plus the in-page schemes a web
  /// app navigates to without leaving it.
  static bool _staysInApp(Uri uri) {
    if (const {'about', 'data', 'blob'}.contains(uri.scheme)) return true;
    final host = uri.host.toLowerCase();
    return uri.scheme == 'https' &&
        (host == _home.host || host.endsWith('.${_home.host}'));
  }

  void _setStatus({required bool loading, bool? error}) {
    if (!mounted) return;
    setState(() {
      _loading = loading;
      _error = error ?? _error;
    });
  }

  void _retry() {
    _setStatus(loading: true, error: false);
    _controller.loadRequest(_home);
  }

  @override
  Widget build(BuildContext context) {
    return WSharedScaffold(
      backgroundColor: context.brand.background,
      withSafeArea: false,
      padding: EdgeInsets.zero,
      body: Column(
        children: [
          WGradientAppBar(title: 'recite_title'.tr()),
          Expanded(
            child: SafeArea(
              top: false,
              // The web view stays mounted through an error so a retry reuses
              // it; the error view simply covers it.
              child: Stack(
                fit: StackFit.expand,
                children: [
                  WebViewWidget(controller: _controller),
                  WLoadingOverlay(show: _loading && !_error, transparent: true),
                  if (_error) _ErrorView(onRetry: _retry),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Opaque "couldn't load" panel over the web view, with a retry.
class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.brand.background,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            WEmptyState(
              icon: Icons.wifi_off_rounded,
              title: 'recite_error'.tr(),
              isDark: Theme.of(context).brightness == Brightness.dark,
            ),
            SizedBox(height: 20.h),
            WAppButton(
              title: 'common_retry'.tr(),
              onTap: onRetry,
              isExpanded: false,
              width: 160.w,
            ),
          ],
        ),
      ),
    );
  }
}
