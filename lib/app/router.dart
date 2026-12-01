import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/data/auth_repository.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/profile_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/verify_phone_screen.dart';
import '../features/chat/presentation/chat_list_screen.dart';
import '../features/chat/presentation/contact_info_screen.dart';
import '../features/chat/presentation/private_chat_screen.dart';
import '../features/groups/presentation/create_group_screen.dart';
import '../features/groups/presentation/group_room_screen.dart';
import '../features/groups/presentation/group_screen.dart';
import '../features/groups/presentation/invite_screen.dart';
import '../features/groups/presentation/join_group_screen.dart';
import '../features/groups/presentation/scan_qr_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/tasks/presentation/create_task_screen.dart';
import '../features/tasks/presentation/my_tasks_screen.dart';
import '../features/tasks/presentation/task_detail_screen.dart';
import 'app_shell.dart';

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
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
      GoRoute(path: '/verify-phone', builder: (context, state) => const VerifyPhoneScreen()),
      // Grup (layar penuh, di luar navigasi bawah). "new/join/scan" harus di atas ":id".
      GoRoute(path: '/groups/new', builder: (context, state) => const CreateGroupScreen()),
      GoRoute(
        path: '/groups/join',
        builder: (context, state) => JoinGroupScreen(initialCode: state.uri.queryParameters['code']),
      ),
      GoRoute(path: '/groups/scan', builder: (context, state) => const ScanQrScreen()),
      GoRoute(
        path: '/groups/:id',
        builder: (context, state) => GroupRoomScreen(
          groupId: state.pathParameters['id']!,
          initialTab: switch (state.uri.queryParameters['tab']) { 'chat' => 0, 'file' => 2, _ => 1 },
        ),
        routes: [
          GoRoute(path: 'info', builder: (context, state) => GroupInfoScreen(groupId: state.pathParameters['id']!)),
          GoRoute(path: 'invite', builder: (context, state) => InviteScreen(groupId: state.pathParameters['id']!)),
          GoRoute(path: 'tasks/new', builder: (context, state) => CreateTaskScreen(groupId: state.pathParameters['id']!)),
        ],
      ),
      GoRoute(path: '/task/:id', builder: (context, state) => TaskDetailScreen(taskId: state.pathParameters['id']!)),
      GoRoute(path: '/chats', builder: (context, state) => const ChatListScreen()),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) => PrivateChatScreen(conversationId: state.pathParameters['id']!),
        routes: [
          GoRoute(path: 'info', builder: (context, state) => ContactInfoScreen(conversationId: state.pathParameters['id']!)),
        ],
      ),
      // Deep link undangan: coworktugas://app/join/KODE
      GoRoute(path: '/join/:code', redirect: (context, state) => '/groups/join?code=${state.pathParameters['code']}'),
      // Empat tab utama dengan navigasi bawah.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/', builder: (context, state) => const HomeScreen())]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/tasks', builder: (context, state) => const MyTasksScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/calls',
              builder: (context, state) => const ComingSoonScreen(
                title: 'Panggilan',
                icon: Icons.call_outlined,
                message: 'Riwayat voice & video call bersama kelompokmu. Hadir di Fase 6.',
              ),
            ),
          ]),
          StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen())]),
        ],
      ),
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
