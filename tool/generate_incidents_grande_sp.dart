import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

class Cluster {
  const Cluster({
    required this.name,
    required this.lat,
    required this.lng,
    required this.weight,
    required this.stdLat,
    required this.stdLng,
  });

  final String name;
  final double lat;
  final double lng;
  final double weight;
  final double stdLat;
  final double stdLng;
}

const List<Cluster> _clusters = [
  Cluster(
    name: 'Centro SP',
    lat: -23.55052,
    lng: -46.63331,
    weight: 0.28,
    stdLat: 0.018,
    stdLng: 0.02,
  ),
  Cluster(
    name: 'Zona Leste',
    lat: -23.545,
    lng: -46.475,
    weight: 0.14,
    stdLat: 0.016,
    stdLng: 0.018,
  ),
  Cluster(name: 'Zona Sul', lat: -23.65, lng: -46.65, weight: 0.13, stdLat: 0.015, stdLng: 0.017),
  Cluster(name: 'Zona Norte', lat: -23.48, lng: -46.62, weight: 0.1, stdLat: 0.014, stdLng: 0.016),
  Cluster(name: 'Osasco', lat: -23.5329, lng: -46.7917, weight: 0.1, stdLat: 0.013, stdLng: 0.015),
  Cluster(
    name: 'Guarulhos',
    lat: -23.4543,
    lng: -46.5333,
    weight: 0.1,
    stdLat: 0.014,
    stdLng: 0.016,
  ),
  Cluster(
    name: 'Santo Andre',
    lat: -23.6639,
    lng: -46.5383,
    weight: 0.08,
    stdLat: 0.013,
    stdLng: 0.015,
  ),
  Cluster(
    name: 'Sao Bernardo',
    lat: -23.6898,
    lng: -46.5646,
    weight: 0.07,
    stdLat: 0.013,
    stdLng: 0.015,
  ),
];

const double _minLat = -24.02;
const double _maxLat = -23.27;
const double _minLng = -47.10;
const double _maxLng = -46.30;

void main(List<String> args) {
  final count = _readIntArg(args, 'count', 15000);
  final seed = _readIntArg(args, 'seed', 20260415);
  final outputPath = _readStringArg(args, 'output', 'data/incidents_grande_sp_${count}.json');

  if (count < 14001) {
    stderr.writeln('count precisa ser maior que 14000 para seu teste.');
    exitCode = 2;
    return;
  }

  final random = math.Random(seed);
  final now = DateTime.now().toUtc();
  final incidents = <Map<String, dynamic>>[];

  for (var i = 1; i <= count; i++) {
    final cluster = _pickWeightedCluster(random);
    final lat = _clamp(cluster.lat + (_gaussian(random) * cluster.stdLat), _minLat, _maxLat);
    final lng = _clamp(cluster.lng + (_gaussian(random) * cluster.stdLng), _minLng, _maxLng);

    final createdAt = now
        .subtract(Duration(days: random.nextInt(30)))
        .subtract(Duration(minutes: random.nextInt(1440)));
    final updatedAt = createdAt.add(Duration(minutes: random.nextInt(180)));

    incidents.add({
      'id': 'sp-${i.toString().padLeft(6, '0')}',
      'title': 'Ocorrencia #$i',
      'description': 'Carga de performance - cluster ${cluster.name}',
      'latitude': double.parse(lat.toStringAsFixed(6)),
      'longitude': double.parse(lng.toStringAsFixed(6)),
      'syncStatus': 'pending',
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    });
  }

  final payload = {
    'generatedAt': now.toIso8601String(),
    'region': 'Grande Sao Paulo',
    'seed': seed,
    'count': count,
    'incidents': incidents,
  };

  final file = File(outputPath);
  file.parent.createSync(recursive: true);
  final encoder = const JsonEncoder.withIndent('  ');
  file.writeAsStringSync('${encoder.convert(payload)}\n');

  stdout.writeln('Arquivo gerado: $outputPath');
  stdout.writeln('Total de ocorrencias: $count');
  stdout.writeln('Seed: $seed');
}

Cluster _pickWeightedCluster(math.Random random) {
  final roll = random.nextDouble();
  var acc = 0.0;

  for (final cluster in _clusters) {
    acc += cluster.weight;
    if (roll <= acc) {
      return cluster;
    }
  }

  return _clusters.last;
}

double _gaussian(math.Random random) {
  final u1 = math.max(random.nextDouble(), 1e-12);
  final u2 = random.nextDouble();
  return math.sqrt(-2 * math.log(u1)) * math.cos(2 * math.pi * u2);
}

double _clamp(double value, double minValue, double maxValue) {
  if (value < minValue) {
    return minValue;
  }
  if (value > maxValue) {
    return maxValue;
  }
  return value;
}

int _readIntArg(List<String> args, String key, int fallback) {
  final value = _readStringArg(args, key, '$fallback');
  return int.tryParse(value) ?? fallback;
}

String _readStringArg(List<String> args, String key, String fallback) {
  final prefix = '--$key=';
  for (final arg in args) {
    if (arg.startsWith(prefix)) {
      return arg.substring(prefix.length);
    }
  }
  return fallback;
}
