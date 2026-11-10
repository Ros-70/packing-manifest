import 'dart:io';

import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

/// Redirects path_provider's `getApplicationDocumentsDirectory()` to a fresh
/// temp directory for tests, so AppStore/PhotoStore can run without a real
/// device/plugin.
class FakePathProviderPlatform extends PathProviderPlatform {
  final String path;
  FakePathProviderPlatform(this.path);

  @override
  Future<String?> getApplicationDocumentsPath() async => path;

  @override
  Future<String?> getTemporaryPath() async => path;
}

/// Sets up a fake path_provider backed by a fresh temp directory and
/// returns it. Caller is responsible for deleting it in tearDown.
Directory installFakePathProvider() {
  final dir = Directory.systemTemp.createTempSync('packing_manifest_test_');
  PathProviderPlatform.instance = FakePathProviderPlatform(dir.path);
  return dir;
}
