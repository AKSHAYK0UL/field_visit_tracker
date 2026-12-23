import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../../../core/widgets/adaptive_loading_indicator.dart';
import '../bloc/visit_bloc.dart';
import '../bloc/visit_event.dart';
import '../bloc/visit_state.dart';
import '../../domain/entities/visit.dart';
import '../widgets/empty_visits_view.dart';
import '../widgets/visit_card.dart';

class TodayVisitsScreen extends StatefulWidget {
  const TodayVisitsScreen({super.key});

  @override
  State<TodayVisitsScreen> createState() => _TodayVisitsScreenState();
}

class _TodayVisitsScreenState extends State<TodayVisitsScreen> {
  bool _searchActive = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openSearch() {
    setState(() {
      _searchActive = true;
      _searchQuery = '';
    });
  }

  void _closeSearch() {
    setState(() {
      _searchActive = false;
      _searchQuery = '';
      _searchController.clear();
    });
  }

  List<Visit> _applyFilter(List<Visit> visits) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return visits;
    return visits
        .where((v) => v.shopName.toLowerCase().contains(q))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_searchActive,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _searchActive) _closeSearch();
      },
      child: BlocListener<VisitBloc, VisitState>(
      listenWhen: (previous, current) =>
          previous.exportedFilePath != current.exportedFilePath ||
          previous.errorMessage != current.errorMessage ||
          previous.noticeMessage != current.noticeMessage,
      listener: (context, state) {
        final filePath = state.exportedFilePath;
        if (filePath != null) {
          unawaited(_saveCsv(context, filePath));
          return;
        }
        final message = state.errorMessage ?? state.noticeMessage;
        if (message != null && message.isNotEmpty) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
        }
      },
      child: Scaffold(
        appBar: AppBar(
          scrolledUnderElevation: 0,
          // Title / search field 
          title: _searchActive
              ? TextField(
                  controller: _searchController,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  textAlignVertical: TextAlignVertical.center,
                  decoration: InputDecoration(
                    hintText: 'Search by shop name…',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            tooltip: 'Clear',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                  ),
                  style: AppTextStyles.body.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  onChanged: (value) => setState(() => _searchQuery = value),
                )
              : const Text('Field Visit Tracker'),
          // Leading back arrow when search is open 
          leading: _searchActive
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Close search',
                  onPressed: _closeSearch,
                )
              : null,
          // App bar actions 
          actions: [
            if (!_searchActive) ...[
              // Search icon
              IconButton(
                icon: const Icon(Icons.search_rounded),
                tooltip: 'Search visits',
                onPressed: _openSearch,
              ),
              // Export icon
              BlocBuilder<VisitBloc, VisitState>(
                buildWhen: (previous, current) =>
                    previous.isExporting != current.isExporting,
                builder: (context, state) => IconButton(
                  tooltip: 'Export visits as PDF',
                  onPressed: state.isExporting ? null : _selectExportDate,
                  icon: state.isExporting
                      ? const AdaptiveLoadingIndicator(size: 19)
                      : const Icon(Icons.file_download_outlined),
                ),
              ),
              // Overflow menu
              BlocBuilder<VisitBloc, VisitState>(
                buildWhen: (previous, current) =>
                    previous.syncFailureMode != current.syncFailureMode,
                builder: (context, state) => PopupMenuButton<String>(
                  tooltip: 'More options',
                  onSelected: (value) {
                    if (value == 'toggle-failure') {
                      context.read<VisitBloc>().add(
                            SyncFailureModeChanged(!state.syncFailureMode),
                          );
                    } else if (value == 'theme-light') {
                      context.read<ThemeCubit>().setMode(ThemeMode.light);
                    } else if (value == 'theme-dark') {
                      context.read<ThemeCubit>().setMode(ThemeMode.dark);
                    } else if (value == 'theme-system') {
                      context.read<ThemeCubit>().setMode(ThemeMode.system);
                    }
                  },
                  itemBuilder: (context) {
                    final currentMode = context.read<ThemeCubit>().state;
                    return [
                      PopupMenuItem(
                        value: 'toggle-failure',
                        child: Row(children: [
                          Icon(
                            state.syncFailureMode
                                ? Icons.wifi_off_rounded
                                : Icons.wifi_rounded,
                            size: 19,
                          ),
                          const SizedBox(width: 10),
                          Text(state.syncFailureMode
                              ? 'Disable simulated failures'
                              : 'Simulate sync failures'),
                        ]),
                      ),
                      const PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'theme-light',
                        child: Row(children: [
                          Icon(Icons.light_mode_outlined,
                              size: 19,
                              color: currentMode == ThemeMode.light
                                  ? Theme.of(context).colorScheme.primary
                                  : null),
                          const SizedBox(width: 10),
                          Text('Light',
                              style: currentMode == ThemeMode.light
                                  ? TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.w600)
                                  : null),
                        ]),
                      ),
                      PopupMenuItem(
                        value: 'theme-dark',
                        child: Row(children: [
                          Icon(Icons.dark_mode_outlined,
                              size: 19,
                              color: currentMode == ThemeMode.dark
                                  ? Theme.of(context).colorScheme.primary
                                  : null),
                          const SizedBox(width: 10),
                          Text('Dark',
                              style: currentMode == ThemeMode.dark
                                  ? TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.w600)
                                  : null),
                        ]),
                      ),
                      PopupMenuItem(
                        value: 'theme-system',
                        child: Row(children: [
                          Icon(Icons.brightness_auto_outlined,
                              size: 19,
                              color: currentMode == ThemeMode.system
                                  ? Theme.of(context).colorScheme.primary
                                  : null),
                          const SizedBox(width: 10),
                          Text('System default',
                              style: currentMode == ThemeMode.system
                                  ? TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.w600)
                                  : null),
                        ]),
                      ),
                    ];
                  },
                ),
              ),
            ],
          ],
        ),
        body: SafeArea(
          child: BlocBuilder<VisitBloc, VisitState>(
            builder: (context, state) {
              final today = DateTime.now();
              final isToday = state.selectedDate.year == today.year &&
                  state.selectedDate.month == today.month &&
                  state.selectedDate.day == today.day;

              final filteredVisits = _applyFilter(state.visits);
              final pendingCount = state.visits
                  .where((v) => v.syncStatus != SyncStatus.synced)
                  .length;

              return Column(
                children: [
                  // Header (hidden while search is active) 
                  if (!_searchActive)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppDimensions.paddingMedium,
                        8,
                        AppDimensions.paddingMedium,
                        AppDimensions.paddingMedium,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Date navigation row
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.chevron_left_rounded),
                                tooltip: 'Previous day',
                                visualDensity: VisualDensity.compact,
                                onPressed: () =>
                                    context.read<VisitBloc>().add(
                                          SelectedDateChanged(
                                              state.selectedDate.subtract(
                                                  const Duration(days: 1))),
                                        ),
                              ),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () =>
                                      _pickDate(context, state.selectedDate),
                                  child: Column(
                                    children: [
                                      Text(
                                        isToday
                                            ? 'Today'
                                            : DateFormat('EEEE')
                                                .format(state.selectedDate),
                                        style:
                                            AppTextStyles.bodyEmphasis.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                      Text(
                                        DateFormat('d MMMM yyyy')
                                            .format(state.selectedDate),
                                        style: AppTextStyles.body.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.chevron_right_rounded),
                                tooltip: 'Next day',
                                visualDensity: VisualDensity.compact,
                                onPressed: isToday
                                    ? null
                                    : () => context.read<VisitBloc>().add(
                                          SelectedDateChanged(
                                              state.selectedDate.add(
                                                  const Duration(days: 1))),
                                        ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          // Visit count row
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Text(
                                  isToday ? "Today's visits" : 'Visits',
                                  style: AppTextStyles.heading,
                                ),
                              ),
                              Text(
                                '${state.visits.length} ${state.visits.length == 1 ? 'visit' : 'visits'}',
                                style: AppTextStyles.bodyEmphasis.copyWith(
                                  color:
                                      Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: state.isSyncing
                                      ? null
                                      : () => context
                                          .read<VisitBloc>()
                                          .add(const RetryFailedRequested()),
                                  icon: state.isSyncing
                                      ? const AdaptiveLoadingIndicator(size: 18)
                                      : const Icon(Icons.sync_rounded, size: 18),
                                  label: Text(state.isSyncing
                                      ? 'Syncing…'
                                      : 'Retry sync'),
                                ),
                              ),
                              if (pendingCount > 0) ...[
                                const SizedBox(width: 10),
                                Text(
                                  '$pendingCount need sync',
                                  style: AppTextStyles.caption.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (state.syncFailureMode) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .errorContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.science_outlined,
                                      size: 17,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onErrorContainer),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Sync failure simulation is ON',
                                      style: AppTextStyles.caption.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onErrorContainer,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                  // Search result count (shown only while searching) 
                  if (_searchActive && _searchQuery.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                          AppDimensions.paddingMedium, 10, AppDimensions.paddingMedium, 4),
                      child: Row(
                        children: [
                          Text(
                            '${filteredVisits.length} result${filteredVisits.length == 1 ? '' : 's'} for "$_searchQuery"',
                            style: AppTextStyles.caption.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Visit list 
                  Expanded(
                    child: state.isLoading && state.visits.isEmpty
                        ? const Center(child: AdaptiveLoadingIndicator(size: 28))
                        : filteredVisits.isEmpty
                            ? _EmptySearchView(
                                isSearching: _searchActive &&
                                    _searchQuery.trim().isNotEmpty,
                              )
                            : RefreshIndicator.adaptive(
                                onRefresh: () async => context
                                    .read<VisitBloc>()
                                    .add(const VisitStarted()),
                                child: ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(
                                    AppDimensions.paddingMedium,
                                    2,
                                    AppDimensions.paddingMedium,
                                    100,
                                  ),
                                  itemCount: filteredVisits.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, index) =>
                                      VisitCard(visit: filteredVisits[index]),
                                ),
                              ),
                  ),
                ],
              );
            },
          ),
        ),
        floatingActionButton: BlocBuilder<VisitBloc, VisitState>(
          buildWhen: (previous, current) =>
              previous.selectedDate != current.selectedDate,
          builder: (context, state) {
            if (_searchActive) return const SizedBox.shrink();
            final today = DateTime.now();
            final isToday = state.selectedDate.year == today.year &&
                state.selectedDate.month == today.month &&
                state.selectedDate.day == today.day;
            if (!isToday) return const SizedBox.shrink();
            return FloatingActionButton.extended(
              onPressed: () => context.push('/add-visit'),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add visit'),
            );
          },
        ),
      ),
    ),
    );
  }

  Future<void> _pickDate(BuildContext context, DateTime current) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: now,
      helpText: 'Go to date',
    );
    if (picked != null && mounted) {
      context.read<VisitBloc>().add(SelectedDateChanged(picked));
    }
  }

  Future<void> _selectExportDate() async {
    final now = DateTime.now();
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
      helpText: 'Select visit date to export',
    );
    if (selectedDate != null && mounted) {
      context.read<VisitBloc>().add(ExportVisitsRequested(selectedDate));
    }
  }

  Future<void> _saveCsv(BuildContext context, String filePath) async {
    try {
      final savedPath = await FlutterFileDialog.saveFile(
        params: SaveFileDialogParams(
          sourceFilePath: filePath,
          fileName: filePath.split('/').last,
        ),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(savedPath != null
                ? 'PDF saved: ${savedPath.split('/').last}'
                : 'Export cancelled.'),
          ),
        );
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(
              content: Text('Could not save the CSV. Please try again.')));
      }
    } finally {
      if (context.mounted) {
        context.read<VisitBloc>().add(const VisitMessagesCleared());
      }
    }
  }
}

// Empty state shown when search returns no results 

class _EmptySearchView extends StatelessWidget {
  const _EmptySearchView({required this.isSearching});
  final bool isSearching;

  @override
  Widget build(BuildContext context) {
    if (isSearching) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded,
                size: 52,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: 14),
            Text(
              'No visits match your search.',
              style: AppTextStyles.body.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }
    return const EmptyVisitsView();
  }
}
