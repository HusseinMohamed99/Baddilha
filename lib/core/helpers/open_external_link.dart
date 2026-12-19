import 'package:url_launcher/url_launcher.dart';

/// The live Baddilha privacy policy page (owner-approved URL).
const privacyPolicyUrl = 'https://husseinmohamed99.github.io/Baddilha/privacy/';

/// Opens [url] in the device browser.
///
/// Returns true when the browser accepted the link. Returns false —
/// never throws — when no app can handle it or the platform reports
/// an error, so callers can fall back (for example to copying the
/// link). [launcher] is injectable for tests.
Future<bool> openExternalLink(
  String url, {
  Future<bool> Function(Uri uri)? launcher,
}) async {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasScheme) return false;
  try {
    final open = launcher ??
        (Uri u) => launchUrl(u, mode: LaunchMode.externalApplication);
    return await open(uri);
  } catch (_) {
    return false;
  }
}
