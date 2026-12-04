import 'package:flutter/foundation.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/http_client/dio_http_client.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';



/// HWID provider for managing the unique Hardware ID.
final hwidProvider = StateProvider<String>((ref) => '');

part 'http_client_provider.g.dart';

@Riverpod(keepAlive: true)
DioHttpClient httpClient(Ref ref) {
  final hwidEnabled = ref.watch(ConfigOptions.hwidEnabled);
  final hwid = ref.watch(hwidProvider);
  final client = DioHttpClient(
    timeout: const Duration(seconds: 15),
    userAgent: ref.watch(appInfoProvider).requireValue.userAgent,
    hwid: hwid,
    hwidEnabled: hwidEnabled,
    debug: kDebugMode,
  );

  ref.listen(ConfigOptions.mixedPort, (_, next) => client.setProxyPort(next), fireImmediately: true);
  // the local port asks for the secret only while the user has it ask (local-proxy-auth)
  void setSecret() =>
      client.secret = ref.read(ConfigOptions.localProxyAuth) ? ref.read(ConfigOptions.lanSharingPassword) : "";
  ref.listen(ConfigOptions.localProxyAuth, (_, _) => setSecret());
  ref.listen(ConfigOptions.lanSharingPassword, (_, _) => setSecret());
  setSecret();
  return client;
}
