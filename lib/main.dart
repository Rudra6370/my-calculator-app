import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/no_internet_screen.dart';
import 'services/ad_manager.dart';
import 'services/theme_service.dart';
import 'screens/calculator_screen.dart';
import 'screens/converters_screen.dart';
import 'screens/finance_screen.dart';
import 'screens/fuel_trip_screen.dart';
import 'screens/password_manager_screen.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Enable debugPrint in release mode for logging
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {
      // ignore: avoid_print
      print(message);
    };
  }
  
  debugPrint('=== APP STARTING ===');
  
  // Initialize services with timeouts to avoid blocking startup
  try {
    debugPrint('Initializing AdManager...');
    await AdManager().initialize().timeout(
      const Duration(seconds: 5),
      onTimeout: () {
        debugPrint('Ad Manager initialization timed out');
      },
    );
    debugPrint('AdManager initialized');
    
    debugPrint('Initializing ThemeService...');
    await ThemeService().initialize();
    debugPrint('ThemeService initialized');
  } catch (e) {
    debugPrint('Error during service initialization: $e');
  }
  
  debugPrint('=== RUNNING APP ===');
  runApp(const CyberCalcApp());
}

class CyberCalcApp extends StatelessWidget {
  const CyberCalcApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Color>(
      valueListenable: ThemeService().accentColorNotifier,
      builder: (context, accentColor, child) {
        return MaterialApp(
          title: 'Cyber Tool: AI Toons Edition',
          theme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF000000), // Pure Black
            appBarTheme: AppBarTheme(
              backgroundColor: const Color(0xFF000000), // Pure Black
              foregroundColor: accentColor,
              titleTextStyle: GoogleFonts.orbitron(
                color: accentColor,
                fontSize: 20,
                fontWeight: FontWeight.w600,
                letterSpacing: 2,
              ),
            ),
            textTheme: GoogleFonts.orbitronTextTheme(
              const TextTheme(
                bodyLarge: TextStyle(color: Colors.white),
                bodyMedium: TextStyle(color: Colors.white),
                displayLarge: TextStyle(color: Colors.white),
                displayMedium: TextStyle(color: Colors.white),
                displaySmall: TextStyle(color: Colors.white),
                headlineMedium: TextStyle(color: Colors.white),
                headlineSmall: TextStyle(color: Colors.white),
                titleLarge: TextStyle(color: Colors.white),
                titleMedium: TextStyle(color: Colors.white),
                titleSmall: TextStyle(color: Colors.white),
                bodySmall: TextStyle(color: Colors.white),
                labelLarge: TextStyle(color: Colors.white),
                labelMedium: TextStyle(color: Colors.white),
                labelSmall: TextStyle(color: Colors.white),
              ),
            ),
            colorScheme: ColorScheme.dark(
              primary: accentColor, // Dynamic accent color
              secondary: const Color(0xFFbc13fe), // Neon Purple (fixed)
              surface: const Color(0xFF000000), // Pure Black
              error: const Color(0xFFf44336),
              onPrimary: Colors.black,
              onSecondary: Colors.white,
              onSurface: Colors.white,
              onError: Colors.white,
            ),
            useMaterial3: true,
          ),
          initialRoute: '/',
          routes: {
            '/': (context) => const SplashScreen(),
            '/main': (context) => const ConnectivityWrapper(),
          },
        );
      },
    );
  }
}

class ConnectivityWrapper extends StatefulWidget {
  const ConnectivityWrapper({super.key});

  @override
  State<ConnectivityWrapper> createState() => _ConnectivityWrapperState();
}

class _ConnectivityWrapperState extends State<ConnectivityWrapper> {
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  bool _hasConnectivity = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkConnectivity();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) {
      final hasConnection = results.any(
        (result) => result != ConnectivityResult.none,
      );
      if (mounted) {
        setState(() {
          _hasConnectivity = hasConnection;
          _isLoading = false;
        });
      }

      // Show warning if connection is lost while app is running
      if (!hasConnection && mounted) {
        _showConnectionLostSnackBar();
      }
    });
  }

  Future<void> _checkConnectivity() async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      final hasConnection = connectivityResult.any(
        (result) => result != ConnectivityResult.none,
      );
      if (mounted) {
        setState(() {
          _hasConnectivity = hasConnection;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error checking connectivity: $e');
      if (mounted) {
        setState(() {
          _hasConnectivity = false;
          _isLoading = false;
        });
      }
    }
  }

  void _showConnectionLostSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Warning: Cyber Link Interrupted. Ads and Sync may fail.',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFFf44336),
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFF000000),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00f3ff)),
              ),
              SizedBox(height: 24),
              Text(
                'INITIALIZING CYBER MODULES...',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (!_hasConnectivity) {
      return NoInternetScreen(onRetry: _checkConnectivity);
    }

    return const MainScreen();
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 4, vsync: this);

    // Monitor connectivity changes
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      List<ConnectivityResult> results,
    ) {
      final hasConnection = results.any(
        (result) => result != ConnectivityResult.none,
      );
      if (mounted && !hasConnection) {
        _showConnectionLostSnackBar();
      }
    });

    // Listen for tab changes to update AppBar title
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySubscription.cancel();
    _tabController.dispose();
    super.dispose();
  }

  void _showConnectionLostSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Warning: Cyber Link Interrupted. Ads and Sync may fail.',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFFf44336),
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // Show interstitial ad when app becomes active
    if (state == AppLifecycleState.resumed) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          AdManager().showInterstitialAd(context);
        }
      });
    }
  }

  Widget _getAppBarTitle() {
    switch (_tabController.index) {
      case 0:
        return const Text(
          'Calculator',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
          ),
        );
      case 1:
        return const Text(
          'Converters',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
          ),
        );
      case 2:
        return const Text(
          'Finance',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
          ),
        );
      case 3:
        return const Text(
          'Fuel & Trip',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: 2,
          ),
        );
      default:
        return const Text('');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _getAppBarTitle(),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Calculator'),
            Tab(text: 'Converters'),
            Tab(text: 'Finance'),
            Tab(text: 'Fuel & Trip'),
          ],
          indicatorColor: const Color(0xFF00f3ff), // Neon Cyan
          labelColor: const Color(0xFF00f3ff), // Neon Cyan
          unselectedLabelColor: Colors.white54,
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.lock,
              color: Color(0xFF00ff88),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PasswordManagerScreen(),
                ),
              );
            },
            tooltip: 'Password Manager',
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          CalculatorScreen(),
          ConvertersScreen(),
          FinanceScreen(),
          FuelTripScreen(),
        ],
      ),
    );
  }
}