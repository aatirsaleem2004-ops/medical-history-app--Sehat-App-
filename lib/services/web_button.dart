/// Web-only Google Identity Services sign-in button, behind a conditional
/// import so non-web platforms never pull in the web implementation.
export 'web_button_stub.dart'
    if (dart.library.js_interop) 'web_button_web.dart';
