import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'visit_photos.dart';
import 'today_visits_screen.dart';
import 'sync_api.dart';
import 'sync_service.dart';
import 'visit_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(Startup(open: SqliteVisitRepository.open, recover: recoverPhoto));
}

class Startup extends StatefulWidget {
  const Startup({super.key, required this.open, this.recover});
  final Future<String?> Function()? recover;
  final Future<VisitRepository> Function() open;
  @override
  State<Startup> createState() => _StartupState();
}

class _StartupState extends State<Startup> {
  FieldVisitApp? _app;
  bool _failed = false;
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    if (_failed) setState(() => _failed = false);
    try {
      final repo = await widget.open();
      final photo = await widget.recover?.call();
      final api = FakeSyncApi();
      if (!mounted) return;
      setState(
        () => _app = FieldVisitApp(
          recoveredPhoto: photo,
          repo: repo,
          api: api,
          sync: SyncService(repo, api),
        ),
      );
    } catch (error) {
      debugPrint('Opening local storage failed: ${error.runtimeType}');
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) =>
      _app ??
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: fieldTheme(Brightness.light),
        darkTheme: fieldTheme(Brightness.dark),
        home: Scaffold(
          body: Center(
            child: _failed
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Could not open local visits. Check device storage.',
                        textAlign: TextAlign.center,
                      ),
                      FilledButton(
                        onPressed: _start,
                        child: const Text('Try again'),
                      ),
                    ],
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
}

class FieldVisitApp extends StatefulWidget {
  const FieldVisitApp({
    super.key,
    this.recoveredPhoto,
    required this.repo,
    required this.api,
    required this.sync,
  });

  final String? recoveredPhoto;
  final VisitRepository repo;
  final FakeSyncApi api;
  final SyncService sync;

  @override
  State<FieldVisitApp> createState() => _FieldVisitAppState();
}

class _FieldVisitAppState extends State<FieldVisitApp> {
  @override
  void dispose() {
    widget.sync.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Field Visits',
      debugShowCheckedModeBanner: false,
      theme: fieldTheme(Brightness.light),
      darkTheme: fieldTheme(Brightness.dark),
      home: TodayScreen(
        recoveredPhoto: widget.recoveredPhoto,
        repo: widget.repo,
        api: widget.api,
        sync: widget.sync,
      ),
    );
  }
}
