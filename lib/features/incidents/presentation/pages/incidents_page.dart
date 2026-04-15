import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/database/app_database.dart';
import '../bloc/incidents_cubit.dart';
import '../bloc/incidents_state.dart';

class IncidentsPage extends StatelessWidget {
  const IncidentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ocorrencias'),
        actions: [
          BlocBuilder<IncidentsCubit, IncidentsState>(
            builder: (context, state) {
              return Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(child: Text('${state.pendingSyncCount} pendentes')),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<IncidentsCubit, IncidentsState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.incidents.isEmpty) {
            return const Center(child: Text('Nenhuma ocorrencia cadastrada ainda.'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: state.incidents.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final incident = state.incidents[index];
              return Card(
                child: ListTile(
                  title: Text(incident.title),
                  subtitle: Text(
                    '${incident.description ?? 'Sem descricao'}\n${incident.latitude.toStringAsFixed(5)}, ${incident.longitude.toStringAsFixed(5)}',
                  ),
                  isThreeLine: true,
                  trailing: _StatusChip(status: incident.syncStatus),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.read<IncidentsCubit>().createIncident(
            title: 'Nova ocorrencia offline',
            description: 'Criada localmente para a fila de sincronizacao',
            latitude: -23.55052,
            longitude: -46.63331,
          );
        },
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Nova ocorrencia'),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final IncidentSyncStatus status;

  @override
  Widget build(BuildContext context) {
    final (text, color) = switch (status) {
      IncidentSyncStatus.pending => ('Pendente', Colors.orange),
      IncidentSyncStatus.syncing => ('Sincronizando', Colors.blue),
      IncidentSyncStatus.synced => ('Sincronizada', Colors.green),
      IncidentSyncStatus.failed => ('Falhou', Colors.red),
    };

    return Chip(
      label: Text(text),
      side: BorderSide.none,
      backgroundColor: color.withValues(alpha: 0.14),
      labelStyle: TextStyle(color: color, fontWeight: FontWeight.w600),
    );
  }
}
