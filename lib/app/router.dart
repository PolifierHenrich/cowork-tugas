import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/data/auth_repository.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/profile_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/verify_phone_screen.dart';
import '../features/home/presentation/home_screen.dart';

const _guestRoutes = {'/login', '/register'};

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authRepositoryProvider);
  final refresh = _StreamListenable(auth.authStateChanges);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    // Dijalankan setiap pindah halaman dan setiap status login berubah.
    redirect: (context, state) {
      final user = auth.currentUser;
      final location = state.matchedLocation;

      if (user == null) {
        return _guestRoutes.contains(location) ? null : '/login';
      }

      final phoneVerified = (user.phone ?? '').isNotEmpty;
      if (!phoneVerified) {
        return location == '/verify-phone' ? null : '/verify-phone';
      }

      if (_guestRoutes.contains(location) || location == '/verify-phone') {
        return '/';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
      GoRoute(path: '/verify-phone', builder: (context, state) => const VerifyPhoneScreen()),
      GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen()),
    ],
  );
});

/// Memberi tahu router setiap kali stream (status login) mengeluarkan nilai baru.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<dynamic> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
