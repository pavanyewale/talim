import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/store.dart';
import 'screens/onboarding.dart';
import 'screens/today.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Archivo'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  if (!kIsWeb) await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(TalimApp(store: await AppStore.open()));
}

class TalimApp extends StatelessWidget {
  const TalimApp({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) => StoreScope(
        store: store,
        child: MaterialApp(
          title: 'Talim',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: C.white),
            child: PhoneFrame(child: child!),
          ),
          home: const _Home(),
        ),
      );
}

class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) => StoreScope.of(context).user == null ? const OnboardingScreen() : const TodayScreen();
}
