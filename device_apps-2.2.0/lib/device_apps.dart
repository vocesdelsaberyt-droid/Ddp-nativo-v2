import 'dart:typed_data';
import 'package:flutter/services.dart';

class DeviceApps {
  static const MethodChannel _channel =
      MethodChannel('g123k.dev/device_apps');

  static Future<List<Application>> getInstalledApplications({
    bool includeSystemApps = false,
    bool includeAppIcons = false,
    bool onlyAppsWithLaunchIntent = false,
  }) async {
    final apps = await _channel.invokeMethod('getInstalledApps', {
      'system_apps': includeSystemApps,
      'include_icons': includeAppIcons,
      'only_launch_intent': onlyAppsWithLaunchIntent,
    });
    return (apps as List)
        .map((app) => Application.fromMap(app as Map))
        .toList();
  }

  static Future<Application?> getApp(
    String packageName, {
    bool includeAppIcon = false,
  }) async {
    final app = await _channel.invokeMethod('getApp', {
      'package_name': packageName,
      'include_icon': includeAppIcon,
    });
    if (app == null) return null;
    return Application.fromMap(app as Map);
  }

  static Future<bool> isAppInstalled(String packageName) async {
    return await _channel.invokeMethod('isAppInstalled', {
          'package_name': packageName,
        }) ??
        false;
  }

  static Future<bool> openApp(String packageName) async {
    return await _channel.invokeMethod('openApp', {
          'package_name': packageName,
        }) ??
        false;
  }
}

class Application {
  final String packageName;
  final String appName;
  final Uint8List? icon;
  final int versionCode;
  final String versionName;
  final int targetSdkVersion;
  final int minSdkVersion;
  final DateTime installedTimestamp;
  final DateTime updatedTimestamp;
  final String? apkSource;
  final bool systemApp;
  final bool hasLaunchIntent;

  Application({
    required this.packageName,
    required this.appName,
    this.icon,
    required this.versionCode,
    required this.versionName,
    required this.targetSdkVersion,
    required this.minSdkVersion,
    required this.installedTimestamp,
    required this.updatedTimestamp,
    this.apkSource,
    required this.systemApp,
    required this.hasLaunchIntent,
  });

  factory Application.fromMap(Map<dynamic, dynamic> map) {
    return Application(
      packageName: map['package_name'] as String,
      appName: map['app_name'] as String,
      icon: map['app_icon'] != null
          ? Uint8List.fromList((map['app_icon'] as List).cast<int>())
          : null,
      versionCode: map['version_code'] as int,
      versionName: map['version_name'] as String,
      targetSdkVersion: map['target_sdk_version'] as int,
      minSdkVersion: map['min_sdk_version'] as int,
      installedTimestamp:
          DateTime.fromMillisecondsSinceEpoch(map['installed_timestamp'] as int),
      updatedTimestamp:
          DateTime.fromMillisecondsSinceEpoch(map['updated_timestamp'] as int),
      apkSource: map['apk_source'] as String?,
      systemApp: map['system_app'] as bool,
      hasLaunchIntent: map['has_launch_intent'] as bool,
    );
  }

  @override
  String toString() => 'Application($packageName, $appName)';
}
