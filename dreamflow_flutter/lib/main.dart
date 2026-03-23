import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'screens/landing_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/create_profile_screen.dart';
import 'screens/main_app.dart';
import 'controllers/app_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Dream Flow',
      theme: AppTheme.lightTheme(),
      home: const RootScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});

  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  late final AppController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(AppController());
    controller.startSplashFlow();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      switch (controller.currentScreen.value) {
        case 'splash':
          return const SplashScreen();
        case 'landing':
          return LandingScreen(
            onCreateProfile: () => controller.openAuth(loginMode: false),
            onLogin: () => controller.openAuth(loginMode: true),
          );
        case 'auth':
          return AuthScreen(
            key: ValueKey(
              controller.startAuthInLoginMode.value
                  ? 'auth-login'
                  : 'auth-signup',
            ),
            startInLoginMode: controller.startAuthInLoginMode.value,
            onAuthComplete: () => controller.completeAuth(),
          );
        case 'createProfile':
          return CreateProfileScreen(
            onProfileCreated: (user) => controller.createProfile(user),
          );
        case 'main':
          // Check if user still exists, if not show create profile
          final user = controller.user.value;
          if (user == null) {
            return CreateProfileScreen(
              onProfileCreated: (newUser) => controller.createProfile(newUser),
            );
          }
          return const MainApp();
        default:
          return const SplashScreen();
      }
    });
  }
}
