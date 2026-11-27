import 'dart:math';

/// What this device offers the smart tips model. Any value can be unknown
/// (null) where the platform doesn't say; unknown values never block.
class DeviceSpecs {
  const DeviceSpecs({this.ramBytes, this.freeStorageBytes, this.supports64Bit = true});

  /// Total memory (RAM) as the system reports it, a little under what the
  /// device was sold with.
  final int? ramBytes;

  /// Free storage where the model would be saved.
  final int? freeStorageBytes;

  /// False on phones whose processor runs 32-bit apps only; llama.cpp ships
  /// no 32-bit build.
  final bool supports64Bit;
}

enum DeviceFit {
  /// Runs well.
  ready,

  /// Runs, but slowly, and may push other apps out of memory.
  slow,

  /// Can't run it, or can't store it right now; downloading is disabled.
  unsupported,
}

/// Whether the smart tips model can run here, and why not.
class DeviceReadiness {
  const DeviceReadiness(this.fit, this.specs, {this.reasons = const [], this.fixable = false});

  final DeviceFit fit;
  final DeviceSpecs specs;

  /// One plain sentence per problem, with the numbers behind it.
  final List<String> reasons;

  /// True when every problem is one the person can fix (freeing storage),
  /// so checking again is worthwhile.
  final bool fixable;

  bool get canDownload => fit != DeviceFit.unsupported;
}

/// The rules for which devices get smart tips. The model file is about
/// 1.3 GB and runs in about 2 GB of memory alongside the app.
class DeviceCheck {
  static const _mib = 1024 * 1024;

  /// Devices sold with 4 GB report about 3.6-3.9 GiB; 3 GB ones about 2.8.
  static const minRamBytes = 3200 * _mib;

  /// Devices sold with 6 GB or more report at least 5.4 GiB.
  static const comfortableRamBytes = 5000 * _mib;

  /// Kept free beyond the download, for recordings and the system.
  static const spareStorageBytes = 500 * 1000 * 1000;

  /// Judges [specs] for a download that still needs [remainingBytes].
  static DeviceReadiness evaluate(DeviceSpecs specs, {required int remainingBytes}) {
    final blockers = <String>[];
    var fixable = true;

    if (!specs.supports64Bit) {
      fixable = false;
      blockers.add('This device runs 32-bit apps only, and the AI model needs a 64-bit processor.');
    }

    final ram = specs.ramBytes;
    if (ram != null && ram < minRamBytes) {
      fixable = false;
      blockers.add('This device has ${formatRam(ram)} of memory (RAM). The AI model needs at least '
          '${formatRam(minRamBytes)} to run.');
    }

    final free = specs.freeStorageBytes;
    final needed = remainingBytes + spareStorageBytes;
    if (remainingBytes > 0 && free != null && free < needed) {
      blockers.add('Only ${formatGigabytes(free)} of storage is free. The download needs '
          '${formatGigabytes(needed)} free (${formatGigabytes(remainingBytes)} for the model plus room to '
          'spare). Free up ${formatGigabytes(needed - free)}, then check again.');
    }

    if (blockers.isNotEmpty) {
      return DeviceReadiness(DeviceFit.unsupported, specs, reasons: blockers, fixable: fixable);
    }
    if (ram != null && ram < comfortableRamBytes) {
      return DeviceReadiness(DeviceFit.slow, specs, reasons: [
        'This device has ${formatRam(ram)} of memory, so personal tips may take a minute or two, and apps '
            'in the background may close while they are written.',
      ]);
    }
    return DeviceReadiness(DeviceFit.ready, specs);
  }

  /// Memory as devices are sold: the reported GiB, rounded up ("4 GB").
  static String formatRam(int bytes) => '${max(1, (bytes / (1024 * _mib)).ceil())} GB';

  /// Storage in decimal GB, as phones show it ("1.3 GB").
  static String formatGigabytes(int bytes) {
    final gb = bytes / 1e9;
    return gb >= 10 ? '${gb.round()} GB' : '${gb.toStringAsFixed(1)} GB';
  }
}
