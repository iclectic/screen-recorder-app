import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/intelligence/device_sync.dart';

class DeviceSyncController extends StateNotifier<DeviceSync> {
  DeviceSyncController() : super(const DeviceSync());

  void setEnabled(bool enabled) {
    state = DeviceSync(enabled: enabled);
  }
}

final deviceSyncProvider =
    StateNotifierProvider<DeviceSyncController, DeviceSync>((ref) {
      return DeviceSyncController();
    });
