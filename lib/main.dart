import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/app_data.dart';
import 'screens/app_shell.dart';
import 'services/share_import_listener.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart' show PMTheme;

void main() {
  runApp(const PackingManifestApp());
}

class PackingManifestApp extends StatefulWidget {
  const PackingManifestApp({super.key});

  @override
  State<PackingManifestApp> createState() => _PackingManifestAppState();
}

class _PackingManifestAppState extends State<PackingManifestApp> {
  late final AppState _appState;
  final _navigatorKey = GlobalKey<NavigatorState>();
  ShareImportListener? _shareListener;

  @override
  void initState() {
    super.initState();
    _appState = AppState();
    _appState.init();
    _shareListener = ShareImportListener(_navigatorKey);
    _shareListener!.start();
  }

  @override
  void dispose() {
    _shareListener?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>.value(
      value: _appState,
      child: Consumer<AppState>(
        builder: (context, state, _) {
          return MaterialApp(
            navigatorKey: _navigatorKey,
            title: 'Packing Manifest',
            debugShowCheckedModeBanner: false,
            theme: PMTheme.light(),
            darkTheme: PMTheme.dark(),
            themeMode: state.loaded && state.data.theme == AppTheme.dark
                ? ThemeMode.dark
                : ThemeMode.light,
            home: state.loaded
                ? const AppShell()
                : const Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        },
      ),
    );
  }
}
