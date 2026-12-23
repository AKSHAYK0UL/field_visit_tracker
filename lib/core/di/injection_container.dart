import 'package:get_it/get_it.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/database_helper.dart';
import '../network/dio_client.dart';
import '../theme/theme_cubit.dart';
import '../../features/visits/data/datasources/visit_local_data_source.dart';
import '../../features/visits/data/datasources/visit_remote_data_source.dart';
import '../../features/visits/data/repositories/visit_repository_impl.dart';
import '../../features/visits/data/services/pdf_report_generator.dart';
import '../../features/visits/domain/repositories/visit_repository.dart';
import '../../features/visits/domain/usecases/create_visit.dart';
import '../../features/visits/domain/usecases/delete_visit.dart';
import '../../features/visits/domain/usecases/export_visits_by_date.dart';
import '../../features/visits/domain/usecases/get_today_visits.dart';
import '../../features/visits/domain/usecases/get_visit_by_id.dart';
import '../../features/visits/domain/usecases/retry_failed_visits.dart';
import '../../features/visits/domain/usecases/set_sync_failure_mode.dart';
import '../../features/visits/domain/usecases/sync_pending_visits.dart';
import '../../features/visits/domain/usecases/update_visit.dart';
import '../../features/visits/presentation/bloc/visit_bloc.dart';

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  final prefs = await SharedPreferences.getInstance();

  getIt
    ..registerLazySingleton<SharedPreferences>(() => prefs)
    ..registerLazySingleton<ThemeCubit>(() => ThemeCubit(getIt<SharedPreferences>()))
    ..registerLazySingleton<Logger>(Logger.new)
    ..registerLazySingleton<DatabaseHelper>(DatabaseHelper.new)
    ..registerLazySingleton<DioClient>(DioClient.new)
    ..registerLazySingleton<VisitApi>(() => VisitApi(getIt<DioClient>().dio))
    ..registerLazySingleton<RetrofitVisitRemoteDataSource>(
      () => RetrofitVisitRemoteDataSource(getIt<VisitApi>()),
    )
    ..registerLazySingleton<VisitLocalDataSource>(
      () => SqliteVisitLocalDataSource(getIt<DatabaseHelper>()),
    )
    ..registerLazySingleton<FakeVisitRemoteDataSource>(
      FakeVisitRemoteDataSource.new,
    )
    ..registerLazySingleton<VisitRemoteDataSource>(
      () => getIt<FakeVisitRemoteDataSource>(),
    )
    ..registerLazySingleton<PdfReportGenerator>(PdfReportGenerator.new)
    ..registerLazySingleton<VisitRepository>(
      () => VisitRepositoryImpl(
        localDataSource: getIt<VisitLocalDataSource>(),
        remoteDataSource: getIt<VisitRemoteDataSource>(),
        pdfReportGenerator: getIt<PdfReportGenerator>(),
        logger: getIt<Logger>(),
      ),
    )
    ..registerLazySingleton(() => GetTodayVisits(getIt<VisitRepository>()))
    ..registerLazySingleton(() => CreateVisit(getIt<VisitRepository>()))
    ..registerLazySingleton(() => UpdateVisit(getIt<VisitRepository>()))
    ..registerLazySingleton(() => DeleteVisit(getIt<VisitRepository>()))
    ..registerLazySingleton(() => GetVisitById(getIt<VisitRepository>()))
    ..registerLazySingleton(() => SyncPendingVisits(getIt<VisitRepository>()))
    ..registerLazySingleton(() => RetryFailedVisits(getIt<VisitRepository>()))
    ..registerLazySingleton(() => SetSyncFailureMode(getIt<VisitRepository>()))
    ..registerLazySingleton(() => ExportVisitsByDate(getIt<VisitRepository>()))
    ..registerFactory<VisitBloc>(
      () => VisitBloc(
        getTodayVisits: getIt<GetTodayVisits>(),
        createVisit: getIt<CreateVisit>(),
        updateVisit: getIt<UpdateVisit>(),
        deleteVisit: getIt<DeleteVisit>(),
        syncPendingVisits: getIt<SyncPendingVisits>(),
        retryFailedVisits: getIt<RetryFailedVisits>(),
        setSyncFailureMode: getIt<SetSyncFailureMode>(),
        exportVisitsByDate: getIt<ExportVisitsByDate>(),
        logger: getIt<Logger>(),
      ),
    );
}
