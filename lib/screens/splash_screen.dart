import 'dart:async';
import 'package:flutter/material.dart';
import '../helpers/database_helper.dart';
import 'dashboard_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  String _statusText = 'Memulai aplikasi...';
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _initializeApp();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    ));

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.2, 0.8, curve: Curves.elasticOut),
    ));

    _animationController.forward();
  }

  bool _isResetting = false;

  Future<void> _initializeApp() async {
    try {
      // Update status
      setState(() {
        _statusText = 'Menginisialisasi database...';
      });

      // Initialize database with timeout
      await DatabaseHelper.instance.database.timeout(
        const Duration(seconds: 20), // Increased timeout to 20 seconds
        onTimeout: () {
          throw TimeoutException(
            'Database initialization timeout',
            const Duration(seconds: 20),
          );
        },
      );
      
      // Pastikan semua kolom yang diperlukan ada
      setState(() {
        _statusText = 'Memastikan struktur database...';
      });
      await DatabaseHelper.instance.ensureAllRequiredColumns();

      setState(() {
        _statusText = 'Memuat data...';
      });

      // Wait a bit for smooth transition
      await Future.delayed(const Duration(milliseconds: 500));

      setState(() {
        _statusText = 'Siap!';
      });

      // Wait for animation to complete
      await Future.delayed(const Duration(milliseconds: 500));

      // Navigate to dashboard
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const DashboardScreen(),
          ),
        );
      }
    } catch (e) {
      print('Initialization error: $e');
      setState(() {
        _hasError = true;
        _statusText = 'Terjadi masalah. Ketuk untuk coba lagi atau reset database';
      });
      // Tidak langsung pindah ke dashboard, tunggu user memilih opsi
    }
  }
  
  // Method untuk reset database
  Future<void> _resetDatabase() async {
    setState(() {
      _statusText = 'Mereset database...';
      _isResetting = true;
    });
    
    try {
      await DatabaseHelper.instance.resetDatabase();
      setState(() {
        _hasError = false;
        _isResetting = false;
        _statusText = 'Database berhasil direset!';
      });
      await Future.delayed(const Duration(seconds: 1));
      // Coba inisialisasi ulang
      await _initializeApp();
    } catch (e) {
      print('Error resetting database: $e');
      setState(() {
        _hasError = true;
        _isResetting = false;
        _statusText = 'Gagal mereset database. Ketuk untuk coba lagi.';
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // App Icon
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Theme.of(context).primaryColor,
                            Theme.of(context).primaryColor.withOpacity(0.8),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(context).primaryColor.withOpacity(0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.school_rounded,
                        size: 60,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 40),
                    
                    // App Title
                    const Text(
                      'Halo',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    
                    Text(
                      'Kelola Aktivitas Akademik Anda',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 60),
                    
                    // Loading Indicator
                    if (_isResetting)
                      CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(context).primaryColor,
                        ),
                      )
                    else if (!_hasError)
                      CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Theme.of(context).primaryColor,
                        ),
                      )
                    else
                      Icon(
                        Icons.warning_rounded,
                        size: 30,
                        color: Colors.orange[400],
                      ),
                    const SizedBox(height: 20),
                    
                    // Status Text
                    Text(
                      _statusText,
                      style: TextStyle(
                        fontSize: 14,
                        color: _hasError ? Colors.orange[600] : Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    
                    // Tombol aksi ketika terjadi error
                    if (_hasError && !_isResetting) ...[  
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Tombol Retry
                          ElevatedButton(
                            onPressed: _initializeApp,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(context).primaryColor,
                            ),
                            child: const Text('Coba Lagi', style: TextStyle(color: Colors.white)),
                          ),
                          const SizedBox(width: 16),
                          // Tombol Reset Database
                          ElevatedButton(
                            onPressed: _resetDatabase,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                            ),
                            child: const Text('Reset Database', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Tombol Lanjutkan Tanpa Perbaikan
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(builder: (context) => const DashboardScreen()),
                          );
                        },
                        child: const Text('Lanjutkan Tanpa Perbaikan'),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}