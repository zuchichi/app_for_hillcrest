import 'package:flutter/material.dart';

import 'pages/intro_page.dart';
import 'pages/dashboard_shell.dart';
import 'theme/app_theme.dart';

class HillcrestRidesApp extends StatefulWidget {
  const HillcrestRidesApp({super.key});

  @override
  State<HillcrestRidesApp> createState() => _HillcrestRidesAppState();
}

class _HillcrestRidesAppState extends State<HillcrestRidesApp> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hillcrest Rides',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const DashboardShell(), // Bypassing login for presentation
    );
  }
}
