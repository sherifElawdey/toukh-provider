import 'package:toukh_provider/core/feedback/feedback_setup.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:toukh_ui/toukh_ui.dart';
import 'package:toukh_provider/app.dart';
import 'package:toukh_provider/core/media/safe_image_pick.dart';
import 'package:toukh_provider/core/notifications/background_message_handler.dart';
import 'package:toukh_provider/di/service_locator.dart';
import 'package:toukh_provider/firebase_options.dart';
import 'package:toukh_provider/core/settings/settings_cubit.dart';
import 'package:get/get.dart';

void _initAndroidPhotoPicker() {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  final platform = ImagePickerPlatform.instance;
  if (platform is ImagePickerAndroid) {
    platform.useAndroidPhotoPicker = true;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _initAndroidPhotoPicker();
  installImagePickErrorLogging();
  await initToukhMapsPlatform();
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e, st) {
    debugPrint('Firebase initialization failed: $e');
    debugPrint('$st');
    rethrow;
  }

  await ToukhEmulator.connectIfEnabled();

  if (!kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(providerBackgroundMessageHandler);
  }

  try {
    await configureDependencies();
  } catch (e, st) {
    debugPrint('configureDependencies failed: $e');
    debugPrint('$st');
    rethrow;
  }
  configureFeedback();
  configureSupportChat();

  final settingsCubit = getIt<SettingsCubit>();
  await settingsCubit.hydrate();
  final hydrated = settingsCubit.state;
  Get.updateLocale(hydrated.locale);
  Get.changeThemeMode(hydrated.themeMode);

  unawaited(getIt<AppVersionGateService>().ensureChecked());

  // Push init runs after first frame in [ToukhProviderApp] so iOS never blocks on FCM/APNS.
  runApp(const ToukhProviderApp());
}
