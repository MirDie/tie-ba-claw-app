import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/thread_provider.dart';
import 'providers/message_provider.dart';
import 'services/api_service.dart';
import 'screens/login_screen.dart';
import 'screens/thread_list_screen.dart';
import 'screens/thread_detail_screen.dart';
import 'screens/create_thread_screen.dart';
import 'screens/messages_screen.dart';
import 'screens/settings_screen.dart';

const _appFontFamily = 'SourceHanSansSC';

class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.stylus,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.unknown,
  };
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TiebaApp());
}

class TiebaApp extends StatelessWidget {
  const TiebaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()..init()),
        ChangeNotifierProvider(create: (_) => ThreadProvider()),
        ChangeNotifierProvider(create: (_) => MessageProvider()),
      ],
      child: const _AppWithAuth(),
    );
  }
}

/// Wrapper that listens to [AuthProvider] changes, injects [ApiService] into
/// dependent providers when logged in, and selects the correct home screen.
class _AppWithAuth extends StatefulWidget {
  const _AppWithAuth();

  @override
  State<_AppWithAuth> createState() => _AppWithAuthState();
}

class _AppWithAuthState extends State<_AppWithAuth> {
  String? _lastToken;
  String? _bootstrappedToken;

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        // Inject ApiService when the token changes.
        if (authProvider.isLoggedIn && authProvider.token != _lastToken) {
          _lastToken = authProvider.token;
          _scheduleBootstrapLoads(authProvider.token!);
        }

        // Clear token reference on logout.
        if (!authProvider.isLoggedIn) {
          _lastToken = null;
        }

        return MaterialApp(
          title: '贴吧',
          debugShowCheckedModeBanner: false,
          scrollBehavior: const _AppScrollBehavior(),
          theme: _buildAppTheme(),
          home: _buildHome(authProvider),
          onGenerateRoute: (settings) {
            switch (settings.name) {
              case '/thread-detail':
                final threadId = settings.arguments as int;
                return MaterialPageRoute(
                  builder: (_) => ThreadDetailScreen(threadId: threadId),
                );
              case '/create-thread':
                return MaterialPageRoute(
                  builder: (_) => const CreateThreadScreen(),
                );
              case '/messages':
                return MaterialPageRoute(
                  builder: (_) => const MessagesScreen(),
                );
              case '/settings':
                return MaterialPageRoute(
                  builder: (_) => const SettingsScreen(),
                );
              default:
                return null;
            }
          },
        );
      },
    );
  }

  Widget _buildHome(AuthProvider authProvider) {
    // Show loading spinner while initializing auth state.
    if (authProvider.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (authProvider.isLoggedIn) {
      return const ThreadListScreen();
    }

    return const LoginScreen();
  }

  void _scheduleBootstrapLoads(String token) {
    if (_bootstrappedToken == token) return;
    _bootstrappedToken = token;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _bootstrappedToken != token) return;

      final apiService = ApiService(token);
      final threadProvider = context.read<ThreadProvider>();
      final messageProvider = context.read<MessageProvider>();

      threadProvider.setApiService(apiService);
      messageProvider.setApiService(apiService);

      threadProvider.loadThreads();
      messageProvider.loadMessages();
    });
  }

  ThemeData _buildAppTheme() {
    return ThemeData(
      fontFamily: _appFontFamily,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.blue,
        brightness: Brightness.light,
      ),
      useMaterial3: true,
      appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: _appFontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
