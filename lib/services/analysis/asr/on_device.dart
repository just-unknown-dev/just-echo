/// The on-device engine where the platform can run it (not on web).
library;

export 'on_device_io.dart' if (dart.library.js_interop) 'on_device_web.dart';
