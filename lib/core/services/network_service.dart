import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../constants/api_config.dart';

/// A network interface is not evidence of reachability. A credential-free
/// HTTP HEAD probe checks the same host as the API, including captive portals.
class NetworkService extends GetxService with WidgetsBindingObserver {
  NetworkService({Connectivity? connectivity, Dio? probe, this.monitor = true})
    : _connectivity = connectivity ?? Connectivity(),
      _probe =
          probe ??
          Dio(
            BaseOptions(
              baseUrl: ApiConfig.baseUrl,
              connectTimeout: const Duration(seconds: 5),
              receiveTimeout: const Duration(seconds: 5),
              sendTimeout: const Duration(seconds: 5),
              followRedirects: false,
              validateStatus: (_) => true,
            ),
          );

  final Connectivity _connectivity;
  final Dio _probe;
  final bool monitor;
  final isOnline = false.obs;
  final isChecking = true.obs;
  final hasNetwork = false.obs;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _timer;
  Future<bool>? _inFlight;
  bool _closed = false;
  bool _active = true;
  bool _repeat = false;
  int _generation = 0;

  @override
  void onInit() {
    super.onInit();
    if (!monitor) {
      isChecking.value = false;
      return;
    }
    WidgetsBinding.instance.addObserver(this);
    _subscription = _connectivity.onConnectivityChanged.listen(
      (results) {
        _generation++;
        final connected = results.any((r) => r != ConnectivityResult.none);
        hasNetwork.value = connected;
        if (!connected) {
          isOnline.value = false;
          isChecking.value = false;
        }
        _repeat = true;
        if (_active) unawaited(check());
      },
      onError: (Object _) {
        if (_active) unawaited(check());
      },
    );
    _timer = Timer.periodic(const Duration(seconds: 25), (_) {
      if (_active) unawaited(check());
    });
    unawaited(check());
  }

  Future<bool> check() {
    if (!monitor || _closed) return Future.value(isOnline.value);
    final active = _inFlight;
    if (active != null) return active;
    final future = Future<bool>.microtask(_checkLoop);
    _inFlight = future;
    return future;
  }

  Future<bool> _checkLoop() async {
    try {
      do {
        _repeat = false;
        final generation = _generation;
        var connected = false;
        var reachable = false;
        if (!isOnline.value) isChecking.value = true;
        try {
          final results = await _connectivity.checkConnectivity().timeout(
            const Duration(seconds: 5),
          );
          connected = results.any((r) => r != ConnectivityResult.none);
          if (connected && !_closed && generation == _generation) {
            final result = await _probe
                .head<dynamic>(
                  ApiConfig.healthPath,
                  queryParameters: {
                    '_probe': DateTime.now().millisecondsSinceEpoch,
                  },
                )
                .timeout(const Duration(seconds: 8));
            final code = result.statusCode ?? 0;
            // Auth/route rejection still proves the configured host answered.
            // Redirects (including captive portals) and 5xx are not success.
            reachable =
                (code >= 200 && code < 300) ||
                {400, 401, 403, 404, 405, 429}.contains(code);
          }
        } catch (_) {
          reachable = false;
        }
        if (!_closed && generation == _generation) {
          hasNetwork.value = connected;
          isOnline.value = reachable;
          isChecking.value = false;
        }
      } while (_repeat && !_closed && _active);
      return isOnline.value;
    } finally {
      _inFlight = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (_active) unawaited(check());
  }

  @override
  void onClose() {
    _closed = true;
    _generation++;
    _timer?.cancel();
    unawaited(_subscription?.cancel());
    if (monitor) WidgetsBinding.instance.removeObserver(this);
    _probe.close(force: true);
    super.onClose();
  }
}
