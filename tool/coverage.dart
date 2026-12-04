// Неделя 13: подсчёт покрытия по coverage/lcov.info и проверка порога.
//
//   flutter test --coverage
//   dart run tool/coverage.dart coverage/lcov.info 40
//
// Сгенерированный код (*.g.dart, firebase_options.dart) не учитывается.
// Код возврата 1, если покрытие ниже порога — так CI «краснеет».
import 'dart:io';

const _excluded = ['.g.dart', 'firebase_options.dart'];

void main(List<String> args) {
  final path = args.isNotEmpty ? args[0] : 'coverage/lcov.info';
  final threshold = args.length > 1 ? double.parse(args[1]) : 40.0;

  final file = File(path);
  if (!file.existsSync()) {
    stderr.writeln('Нет файла $path — сначала запустите flutter test --coverage');
    exit(2);
  }

  final perFile = <String, (int hit, int total)>{};
  String? current;
  var hit = 0;
  var total = 0;
  for (final line in file.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      current = line.substring(3).replaceAll(r'\', '/');
      hit = 0;
      total = 0;
    } else if (line.startsWith('DA:') && current != null) {
      total++;
      final count = int.tryParse(line.substring(3).split(',')[1]) ?? 0;
      if (count > 0) hit++;
    } else if (line == 'end_of_record' && current != null) {
      if (!_excluded.any(current.endsWith)) perFile[current] = (hit, total);
      current = null;
    }
  }

  var allHit = 0;
  var allTotal = 0;
  for (final (h, t) in perFile.values) {
    allHit += h;
    allTotal += t;
  }
  final percent = allTotal == 0 ? 0.0 : allHit * 100 / allTotal;

  stdout
    ..writeln('## Покрытие кода тестами')
    ..writeln()
    ..writeln('**${percent.toStringAsFixed(1)} %** ($allHit из $allTotal строк, '
        'файлов: ${perFile.length}), порог — ${threshold.toStringAsFixed(0)} %')
    ..writeln()
    ..writeln('| Файл | Покрытие |')
    ..writeln('|---|---|');
  final sorted = perFile.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
  for (final e in sorted) {
    final (h, t) = e.value;
    final p = t == 0 ? 100.0 : h * 100 / t;
    final name = e.key.contains('lib/') ? e.key.substring(e.key.indexOf('lib/')) : e.key;
    stdout.writeln('| `$name` | ${p.toStringAsFixed(0)} % ($h/$t) |');
  }

  if (percent < threshold) {
    stderr.writeln('Покрытие ${percent.toStringAsFixed(1)} % ниже порога $threshold %');
    exit(1);
  }
}
