import 'device_check.dart';
import 'device_specs_io.dart' if (dart.library.js_interop) 'device_specs_web.dart' as impl;

/// Reads this device's memory and the free storage at [storageDir] (or its
/// nearest existing parent). Values the platform won't give are null.
Future<DeviceSpecs> readDeviceSpecs(String storageDir) => impl.readDeviceSpecs(storageDir);
