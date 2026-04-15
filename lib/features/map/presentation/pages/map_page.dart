import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/di/injection.dart';
import '../../data/services/cached_osm_tile_provider.dart';
import '../../data/services/map_tile_cache_policy.dart';
import '../bloc/map_cubit.dart';
import '../bloc/map_state.dart';
import '../../../incidents/domain/entities/incident.dart';
import '../../../incidents/presentation/bloc/incidents_cubit.dart';
import '../../../incidents/presentation/bloc/incidents_state.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  static const LatLng _initialCenter = LatLng(-23.55052, -46.63331);
  static const int _initialZoom = 12;

  LatLngBounds? _currentViewportBounds;
  double _currentZoom = _initialZoom.toDouble();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<IncidentsCubit>().seedLocalIfEmpty();
    });
  }

  @override
  Widget build(BuildContext context) {
    final tileProvider = getIt<CachedOsmTileProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa de ocorrencias'),
        actions: [
          IconButton(
            onPressed: () => context.read<IncidentsCubit>().syncPendingIncidents(),
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      body: BlocBuilder<MapCubit, MapState>(
        builder: (context, mapState) {
          return BlocBuilder<IncidentsCubit, IncidentsState>(
            builder: (context, incidentsState) {
              final markers = incidentsState.incidents
                  .map(
                    (incident) => Marker(
                      point: LatLng(incident.latitude, incident.longitude),
                      width: 52,
                      height: 52,
                      child: _IncidentMarker(incident: incident),
                    ),
                  )
                  .toList(growable: false);

              return Stack(
                children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCenter: _initialCenter,
                      initialZoom: _initialZoom.toDouble(),
                      onPositionChanged: (camera, _) {
                        _currentViewportBounds = camera.visibleBounds;
                        _currentZoom = camera.zoom;
                        context.read<MapCubit>().scheduleViewportWarmup(
                          bounds: camera.visibleBounds,
                          zoom: camera.zoom,
                        );
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: MapTileCachePolicy.tileUrlTemplate,
                        tileProvider: tileProvider,
                        userAgentPackageName: 'com.example.ocorrencias_mapa',
                      ),
                      MarkerClusterLayerWidget(
                        options: MarkerClusterLayerOptions(
                          markers: markers,
                          maxClusterRadius: 120,
                          maxZoom: 17.0,
                          size: const Size(44, 44),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(50),
                          builder: (context, clusteredMarkers) {
                            return DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.blue.shade700,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 8,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  '${clusteredMarkers.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    top: 16,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Mapa offline-first com ocorrencias salvas localmente.'),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (mapState.isInitializing)
                                  const Chip(label: Text('Inicializando cache do mapa')),
                                if (mapState.isWarmingUp)
                                  const Chip(label: Text('Aquecendo tiles')),
                                if (mapState.isOffline)
                                  const Chip(
                                    avatar: Icon(Icons.wifi_off, size: 18),
                                    label: Text('Offline: usando cache local'),
                                  ),
                                if (mapState.lastError != null)
                                  Chip(
                                    label: Text('Cache do mapa com falha: ${mapState.lastError}'),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton.icon(
                                onPressed: () {
                                  final incidentPosition = _randomIncidentPosition();
                                  context.read<IncidentsCubit>().createIncident(
                                    title: 'Ocorrencia do mapa',
                                    description:
                                        'Adicionada pelo mapa para testar a camada offline',
                                    latitude: incidentPosition.latitude,
                                    longitude: incidentPosition.longitude,
                                  );
                                },
                                icon: const Icon(Icons.add),
                                label: const Text('Adicionar'),
                              ),
                            ),
                            if (kDebugMode)
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton.icon(
                                  onPressed: () async {
                                    try {
                                      await Workmanager().registerOneOffTask(
                                        'debug_incident_sync',
                                        'incident_sync_background_task',
                                        constraints: Constraints(
                                          networkType: NetworkType.connected,
                                        ),
                                      );
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('WorkManager one-off task scheduled'),
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Failed to schedule WorkManager task: $e',
                                            ),
                                          ),
                                        );
                                      }
                                    }
                                  },
                                  icon: const Icon(Icons.play_arrow),
                                  label: const Text('Test Background Sync'),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (incidentsState.isSyncing)
                    const Positioned(
                      left: 0,
                      right: 0,
                      bottom: 24,
                      child: Center(child: Chip(label: Text('Sincronizando ocorrencias...'))),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  LatLng _randomIncidentPosition() {
    final bounds = _currentViewportBounds;
    if (bounds == null) {
      return _initialCenter;
    }

    final zoomFactor = (_currentZoom - _initialZoom).clamp(-2.0, 4.0);
    final latitudeSpan = (bounds.north - bounds.south).abs();
    final longitudeSpan = (bounds.east - bounds.west).abs();
    final latitudePadding = _viewportPadding(latitudeSpan, zoomFactor);
    final longitudePadding = _viewportPadding(longitudeSpan, zoomFactor);

    final south = bounds.south + latitudePadding;
    final north = bounds.north - latitudePadding;
    final west = bounds.west + longitudePadding;
    final east = bounds.east - longitudePadding;

    final latitude = _randomBetween(south, north);
    final longitude = _randomBetween(west, east);

    return LatLng(latitude, longitude);
  }

  double _viewportPadding(double span, double zoomFactor) {
    final basePadding = span * 0.18;
    final zoomAdjustedPadding = span * (0.12 - (zoomFactor * 0.01));
    return math.max(0.001, math.min(span / 3, math.max(basePadding, zoomAdjustedPadding)));
  }

  double _randomBetween(double a, double b) {
    final minValue = math.min(a, b);
    final maxValue = math.max(a, b);
    if ((maxValue - minValue).abs() < 0.000001) {
      return minValue;
    }

    return minValue + math.Random().nextDouble() * (maxValue - minValue);
  }
}

class _IncidentMarker extends StatelessWidget {
  const _IncidentMarker({required this.incident});

  final Incident incident;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: incident.syncStatus == IncidentSyncStatus.synced ? Colors.green : Colors.redAccent,
        shape: BoxShape.circle,
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: const Icon(Icons.location_on, color: Colors.white, size: 28),
    );
  }
}
