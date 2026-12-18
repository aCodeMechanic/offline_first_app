import 'package:flutter/material.dart';

import 'screens.dart';
import 'sync_api.dart';
import 'sync_service.dart';
import 'visit_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = await SqliteVisitRepository.open();
  // The stub starts offline so the pending/failed path is visible on launch.
  final api = FakeSyncApi();
  final sync = SyncService(repo, api);
  runApp(FieldVisitApp(repo: repo, api: api, sync: sync));
}

class FieldVisitApp extends StatefulWidget {
  const FieldVisitApp({
    super.key,
    required this.repo,
    required this.api,
    required this.sync,
  });

  final VisitRepository repo;
  final FakeSyncApi api;
  final SyncService sync;

  @override
  State<FieldVisitApp> createState() => _FieldVisitAppState();
}

class _FieldVisitAppState extends State<FieldVisitApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Recover pending work on startup and whenever the app resumes.
    widget.sync.sync();
    _lifecycle = AppLifecycleListener(onResume: widget.sync.sync);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    widget.sync.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Field Visits',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: TodayScreen(repo: widget.repo, api: widget.api, sync: widget.sync),
    );
  }
}
