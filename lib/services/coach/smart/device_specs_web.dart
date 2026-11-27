import 'device_check.dart';

/// The web build doesn't run smart tips.
Future<DeviceSpecs> readDeviceSpecs(String storageDir) async => const DeviceSpecs();
