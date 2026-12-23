import 'package:go_router/go_router.dart';

import '../../features/visits/domain/entities/visit.dart';
import '../../features/visits/presentation/screens/add_visit_screen.dart';
import '../../features/visits/presentation/screens/edit_visit_screen.dart';
import '../../features/visits/presentation/screens/today_visits_screen.dart';

class AppRouter {
  static final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: 'today-visits',
        builder: (context, state) => const TodayVisitsScreen(),
      ),
      GoRoute(
        path: '/add-visit',
        name: 'add-visit',
        builder: (context, state) => const AddVisitScreen(),
      ),
      GoRoute(
        path: '/edit-visit',
        name: 'edit-visit',
        builder: (context, state) {
          final visit = state.extra! as Visit;
          return EditVisitScreen(visit: visit);
        },
      ),
    ],
  );
}
