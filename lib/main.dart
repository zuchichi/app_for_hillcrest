import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'services/notification_service.dart';

import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://mxjkkufqypzobcarknyy.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im14amtrdWZxeXB6b2JjYXJrbnl5Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODc3MDk4MjMsImV4cCI6MjEwMzI4NTgyM30.C1IW47t3Or_DVwRvRt50W44xwZntPdG7eEAGvkpYZNg',
  );

  // Initialize notifications
  await NotificationService.initialize();

  runApp(const HillcrestRidesApp());
}
