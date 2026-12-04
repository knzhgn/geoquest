import 'dart:async';
import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/error/failures.dart';
import '../../domain/entities/country.dart';
import '../../domain/repositories/country_repository.dart';
import '../../domain/repositories/device_repository.dart';
import '../../domain/services/shake_detector.dart';

class ShakeState extends Equatable {
  const ShakeState({this.picked, this.shakeCount = 0});

  /// Случайная страна после последнего встряхивания.
  final Country? picked;

  /// Номер встряхивания: даже если выпала та же страна, состояние новое
  /// и экран снова откроет карточку.
  final int shakeCount;

  @override
  List<Object?> get props => [picked, shakeCount];
}

/// «Встряхни телефон — откроется случайная страна» (неделя 11).
///
/// Акселерометр (sensors_plus) → ShakeDetector → вибрация через
/// собственный MethodChannel → случайная страна из репозитория.
class ShakeCubit extends Cubit<ShakeState> {
  ShakeCubit({
    required DeviceRepository device,
    required CountryRepository countries,
    ShakeDetector? detector,
    Random? random,
  })  : _device = device,
        _countries = countries,
        _detector = detector ?? ShakeDetector(),
        _random = random ?? Random(),
        super(const ShakeState());

  final DeviceRepository _device;
  final CountryRepository _countries;
  final ShakeDetector _detector;
  final Random _random;
  StreamSubscription<void>? _subscription;

  bool get isListening => _subscription != null;

  /// Начать слушать датчик (экран главной виден).
  void start() {
    if (_subscription != null) return;
    _detector.reset();
    _subscription = _detector.detect(_device.accelerometer()).listen((_) => onShake());
  }

  /// Перестать слушать (экран скрыт) — датчик не тратит батарею.
  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  /// Встряхнули: вибрация и случайная страна.
  Future<void> onShake() async {
    unawaited(_device.vibrate(const Duration(milliseconds: 80)));
    try {
      final result = await _countries.getAllCountries();
      final candidates = result.countries.where((c) => c.population > 0).toList();
      if (candidates.isEmpty || isClosed) return;
      emit(ShakeState(
        picked: candidates[_random.nextInt(candidates.length)],
        shakeCount: state.shakeCount + 1,
      ));
    } on Failure {
      // Нет данных — встряхивание просто игнорируется.
    }
  }

  @override
  Future<void> close() async {
    await stop();
    return super.close();
  }
}
