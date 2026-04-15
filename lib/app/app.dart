import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/di/injection.dart';
import '../core/theme/app_theme.dart';
import '../features/map/presentation/bloc/map_cubit.dart';
import '../features/incidents/presentation/bloc/incidents_cubit.dart';
import '../features/incidents/presentation/pages/incidents_page.dart';
import '../features/map/presentation/pages/map_page.dart';

class OccurrencesApp extends StatelessWidget {
  const OccurrencesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<MapCubit>(create: (_) => getIt<MapCubit>()),
        BlocProvider<IncidentsCubit>(create: (_) => getIt<IncidentsCubit>()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Ocorrencias Mapa',
        theme: AppTheme.lightTheme,
        home: const HomeShell(),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [const MapPage(), const IncidentsPage()];

    return Scaffold(
      body: AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: pages[_index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Mapa',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined),
            selectedIcon: Icon(Icons.list_alt),
            label: 'Ocorrencias',
          ),
        ],
      ),
    );
  }
}
