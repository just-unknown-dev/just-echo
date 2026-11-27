import 'dart:ffi';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';

import 'device_check.dart';

const _mib = 1024 * 1024;

Future<DeviceSpecs> readDeviceSpecs(String storageDir) async {
  final info = DeviceInfoPlugin();
  // Phones report memory and storage together; desktops give memory only,
  // and storage is read directly. Each part fails on its own.
  try {
    if (Platform.isAndroid) {
      final a = await info.androidInfo;
      return DeviceSpecs(
        ramBytes: a.physicalRamSize > 0 ? a.physicalRamSize * _mib : null,
        freeStorageBytes: a.freeDiskSize > 0 ? a.freeDiskSize : null,
        supports64Bit: a.supported64BitAbis.isNotEmpty,
      );
    }
    if (Platform.isIOS) {
      final i = await info.iosInfo;
      return DeviceSpecs(
        ramBytes: i.physicalRamSize > 0 ? i.physicalRamSize * _mib : null,
        freeStorageBytes: i.freeDiskSize > 0 ? i.freeDiskSize : null,
      );
    }
  } catch (e) {
    debugPrint('Device check could not read specs: $e');
    return const DeviceSpecs();
  }
  return DeviceSpecs(ramBytes: await _desktopRamBytes(info), freeStorageBytes: _freeBytes(storageDir));
}

Future<int?> _desktopRamBytes(DeviceInfoPlugin info) async {
  try {
    if (Platform.isMacOS) {
      final bytes = (await info.macOsInfo).memorySize;
      return bytes > 0 ? bytes : null;
    }
    if (Platform.isWindows) {
      final mb = (await info.windowsInfo).systemMemoryInMegabytes;
      return mb > 0 ? mb * _mib : null;
    }
    if (Platform.isLinux) return _linuxRamBytes();
  } catch (e) {
    debugPrint('Device check could not read memory: $e');
  }
  return null;
}

/// MemTotal from /proc/meminfo.
int? _linuxRamBytes() {
  try {
    final line = File('/proc/meminfo').readAsLinesSync().firstWhere((l) => l.startsWith('MemTotal:'));
    final kb = int.parse(RegExp(r'(\d+)').firstMatch(line)!.group(1)!);
    return kb * 1024;
  } catch (_) {
    return null;
  }
}

/// Free bytes on the volume holding [dir], or null if it can't be read.
int? _freeBytes(String dir) {
  try {
    var d = Directory(dir);
    while (!d.existsSync() && d.parent.path != d.path) {
      d = d.parent;
    }
    if (Platform.isWindows) return _windowsFree(d.path);
    if (Platform.isMacOS || Platform.isLinux) return _statvfsFree(d.path);
  } catch (e) {
    debugPrint('Device check could not read free storage: $e');
  }
  return null;
}

typedef _GetDiskFreeSpaceExNative = Int32 Function(Pointer<Utf16>, Pointer<Uint64>, Pointer<Uint64>, Pointer<Uint64>);
typedef _GetDiskFreeSpaceEx = int Function(Pointer<Utf16>, Pointer<Uint64>, Pointer<Uint64>, Pointer<Uint64>);

int? _windowsFree(String path) {
  final fn = DynamicLibrary.open('kernel32.dll')
      .lookupFunction<_GetDiskFreeSpaceExNative, _GetDiskFreeSpaceEx>('GetDiskFreeSpaceExW');
  return using((arena) {
    final available = arena<Uint64>();
    final ok = fn(path.toNativeUtf16(allocator: arena), available, nullptr, nullptr);
    return ok == 0 ? null : available.value;
  });
}

typedef _StatvfsNative = Int32 Function(Pointer<Utf8>, Pointer<Uint8>);
typedef _Statvfs = int Function(Pointer<Utf8>, Pointer<Uint8>);

/// Bytes available to the app from statvfs(3): f_frsize * f_bavail.
///
/// 64-bit layouts: on Linux both fields are 8 bytes (f_frsize at 8, f_bavail
/// at 32); on macOS the block counts are 4 bytes (f_bavail at 24).
int? _statvfsFree(String path) {
  if (sizeOf<IntPtr>() != 8) return null;
  final fn = DynamicLibrary.process().lookupFunction<_StatvfsNative, _Statvfs>('statvfs');
  return using((arena) {
    const size = 256; // larger than either struct
    final buf = arena<Uint8>(size);
    if (fn(path.toNativeUtf8(allocator: arena), buf) != 0) return null;
    final data = ByteData.sublistView(buf.asTypedList(size));
    final frsize = data.getUint64(8, Endian.host);
    final avail = Platform.isMacOS ? data.getUint32(24, Endian.host) : data.getUint64(32, Endian.host);
    return frsize * avail;
  });
}
