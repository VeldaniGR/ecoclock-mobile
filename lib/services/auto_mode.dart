// Modo automático de la APK: calcula y envía tareas una tras otra.
//
// Versión 1: solo funciona con la app abierta en primer plano. Mientras trabaja
// mantiene la pantalla encendida y, si la app pasa a segundo plano, se pausa.
// Por defecto solo trabaja cargando y con Wi-Fi (el usuario puede cambiarlo).

import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../models/api_models.dart';
import 'api_service.dart';
import 'worker.dart';
import 'chip_ndvi.dart';

enum AutoModeStatus { off, running, waiting, stopped }

class AutoModeController extends ChangeNotifier {
  AutoModeController({required this.api, this.onTaskDone});

  final EcoClockApi api;

  /// Se llama tras cada tarea enviada (para refrescar créditos, etc.)
  final VoidCallback? onTaskDone;

  static const String _prefCharging = 'auto_only_charging';
  static const String _prefWifi = 'auto_only_wifi';

  /// Pausa entre tareas: no saturar el servidor ni la batería.
  static const Duration _pauseBetweenTasks = Duration(seconds: 3);

  /// Cada cuánto se vuelven a comprobar las condiciones cuando no se cumplen.
  static const Duration _recheck = Duration(seconds: 10);

  /// Tras estos errores seguidos, el modo automático se detiene solo.
  static const int _maxConsecutiveErrors = 5;

  final Battery _battery = Battery();
  final Connectivity _connectivity = Connectivity();

  bool _onlyCharging = true;
  bool _onlyWifi = true;
  bool _enabled = false;
  bool _foreground = true;
  bool _awake = false;
  bool _disposed = false;
  AutoModeStatus _status = AutoModeStatus.off;
  int _tasksDone = 0;
  String? _lastError;
  TaskNextResponse? _first;
  TaskNextResponse? _currentTask;
  Future<void>? _loop;

  bool get onlyCharging => _onlyCharging;
  bool get onlyWifi => _onlyWifi;
  bool get isActive => _enabled;
  AutoModeStatus get status => _status;
  TaskNextResponse? get currentTask => _currentTask;
  int get tasksDone => _tasksDone;
  String? get lastError => _lastError;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _onlyCharging = prefs.getBool(_prefCharging) ?? true;
    _onlyWifi = prefs.getBool(_prefWifi) ?? true;
    _notify();
  }

  Future<void> setOnlyCharging(bool value) async {
    _onlyCharging = value;
    _notify();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefCharging, value);
  }

  Future<void> setOnlyWifi(bool value) async {
    _onlyWifi = value;
    _notify();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefWifi, value);
  }

  /// La app pasa a primer plano (true) o a segundo plano (false).
  void setForeground(bool value) {
    _foreground = value;
  }

  /// Arranca el modo automático. Si ya hay una tarea asignada al usuario (la que
  /// muestra la pantalla), se pasa en [firstTask] para no dejarla sin enviar.
  void start({TaskNextResponse? firstTask}) {
    if (_enabled) return;
    _enabled = true;
    _tasksDone = 0;
    _lastError = null;
    _first = firstTask;
    _setStatus(AutoModeStatus.waiting);
    _loop = _run();
  }

  /// Detiene el modo automático y espera a que termine la tarea en curso.
  Future<void> stop() async {
    _enabled = false;
    await _loop;
    _loop = null;
    if (_status != AutoModeStatus.stopped) {
      _setStatus(AutoModeStatus.off);
    }
  }

  /// Si se detuvo antes de usar la tarea inicial, la devuelve (una sola vez).
  TaskNextResponse? takeUnusedFirstTask() {
    final task = _first;
    _first = null;
    return task;
  }

  Future<void> _run() async {
    var errors = 0;
    try {
      while (_enabled && !_disposed) {
        if (!_foreground) {
          await _keepAwake(false);
          await _sleep(const Duration(seconds: 1));
          continue;
        }
        if (!await _conditionsOk()) {
          await _keepAwake(false);
          _setStatus(AutoModeStatus.waiting);
          await _sleep(_recheck);
          continue;
        }

        _setStatus(AutoModeStatus.running);
        await _keepAwake(true);
        try {
          final task = _first ?? await api.getNextTask();
          _first = null;
          _currentTask = task;
          _notify();

          final stopwatch = Stopwatch()..start();
          final output = await computeTaskOutput(task.payload);
          stopwatch.stop();

          await api.submitTask(
            taskId: task.taskId,
            output: output,
            computeTimeSec: stopwatch.elapsedMicroseconds / 1e6,
            clientMode: 'auto',
          );

          _tasksDone++;
          errors = 0;
          _lastError = null;
          _notify();
          onTaskDone?.call();
          await _sleep(_pauseBetweenTasks);
        } catch (e) {
          errors++;
          _lastError = e is ApiException ? e.message : (e is ChipTaskException ? e.message : e.toString());
          _notify();
          if (errors >= _maxConsecutiveErrors) {
            _enabled = false;
            _setStatus(AutoModeStatus.stopped);
            break;
          }
          // Espera creciente entre reintentos: 4, 8, 16, 32 s (máximo 60)
          final wait = 2 << errors;
          await _sleep(Duration(seconds: wait > 60 ? 60 : wait));
        }
      }
    } finally {
      _currentTask = null;
      await _keepAwake(false);
    }
  }

  Future<bool> _conditionsOk() async {
    try {
      if (_onlyCharging) {
        final state = await _battery.batteryState;
        if (state != BatteryState.charging && state != BatteryState.full) {
          return false;
        }
      }
      if (_onlyWifi) {
        final results = await _connectivity.checkConnectivity();
        if (!results.contains(ConnectivityResult.wifi) &&
            !results.contains(ConnectivityResult.ethernet)) {
          return false;
        }
      }
    } catch (_) {
      // Si no se puede comprobar, no se bloquea el trabajo
    }
    return true;
  }

  Future<void> _keepAwake(bool on) async {
    if (_awake == on) return;
    _awake = on;
    try {
      if (on) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {
      // Sin esto el modo sigue funcionando; la pantalla se apagará sola
    }
  }

  /// Espera interrumpible: si se apaga el modo, no hace falta esperar al final.
  Future<void> _sleep(Duration duration) async {
    var left = duration.inMilliseconds;
    while (left > 0 && _enabled && !_disposed) {
      final step = left > 500 ? 500 : left;
      await Future<void>.delayed(Duration(milliseconds: step));
      left -= step;
    }
  }

  void _setStatus(AutoModeStatus value) {
    if (_status == value) return;
    _status = value;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _enabled = false;
    _keepAwake(false);
    super.dispose();
  }
}
