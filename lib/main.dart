import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:native_workmanager/native_workmanager.dart';
import 'package:path_provider/path_provider.dart';

// ── Background-isolate entry points ──────────────────────────────────────────
// The real app registers BOTH of these in main() before runApp. They are
// @pragma('vm:entry-point') top-level functions that set up background isolates.
// Hypothesis (liam's open question to dcharkes): a vm:entry-point background
// isolate makes the VM resolve @Native symbols EAGERLY, so the resolver's
// ArgumentError is thrown outside _getClassOrProto's try/catch and escapes.
// The repro previously registered neither — the last unmatched difference from
// the real app after binary, manifest, deps, Podfile, and call-context matched.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

@pragma('vm:entry-point')
Future<bool> backgroundTaskCallback(Map<String, dynamic>? inputData) async {
  return true;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: 'AIzaSyDUMMYdummyDUMMYdummyDUMMYdummy123',
        appId: '1:123456789012:ios:abcdef1234567890abcdef',
        messagingSenderId: '123456789012',
        projectId: 'objc-ffi-repro',
        iosBundleId: 'com.attainate.objcFfiRepro',
      ),
    );
  } catch (_) {}

  // Register the FCM background handler (real app main() line 69).
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  try {
    await GoogleSignIn.instance.initialize();
  } catch (_) {}

  // Register the native_workmanager Dart worker entry point.
  try {
    await NativeWorkManager.initialize(
      dartWorkers: {'backgroundSync': backgroundTaskCallback},
      registerPlugins: true,
    );
  } catch (_) {}

  runApp(
    ProviderScope(
      retry: (retryCount, error) {
        if (retryCount >= 10) return null;
        return Duration(milliseconds: 200 * (1 << retryCount));
      },
      child: const ReproApp(),
    ),
  );
}

/// Async provider whose build() performs the first objective_c FFI call, exactly
/// like the real app's StorageInitialization.build → StorageSchemaVersion
/// .needsStorageClear → _getVersionFile → getApplicationDocumentsDirectory.
final storageInitializationProvider = FutureProvider<String>((ref) async {
  final docs = await getApplicationDocumentsDirectory();
  final support = await getApplicationSupportDirectory();
  return 'OK docs: ${docs.path}\nOK support: ${support.path}';
});

class ReproApp extends ConsumerWidget {
  const ReproApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(storageInitializationProvider);

    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('objc_ffi_repro (bg-isolates)')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: state.when(
              loading: () => const Text('Probing…'),
              error: (e, st) => Text('CRASH: $e\n\n$st'),
              data: Text.new,
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => ref.invalidate(storageInitializationProvider),
          child: const Icon(Icons.refresh),
        ),
      ),
    );
  }
}
