import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'screens/home_screen.dart';
import 'theme.dart';
import 'widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final app = AppState();
  runApp(RemoveTheBGApp(app: app));
  app.start();
}

class RemoveTheBGApp extends StatelessWidget {
  const RemoveTheBGApp({super.key, required this.app, this.home});
  final AppState app;
  final Widget? home;
  @override
  Widget build(BuildContext context) => Scope(
        app: app,
        child: MaterialApp(title: 'RemoveTheBG', debugShowCheckedModeBanner: false, theme: appTheme(), home: home ?? const HomeScreen()),
      );
}
