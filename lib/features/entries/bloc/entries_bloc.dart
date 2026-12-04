import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/logging/log.dart';
import '../../../data/models/entry_filter.dart';
import '../../../data/models/feedback_models.dart';
import '../../../data/repositories/feedback_repository.dart';

enum EntriesStatus { loading, ready, failure }

sealed class EntriesEvent extends Equatable {
  const EntriesEvent();

  @override
  List<Object?> get props => [];
}

/// Load the first page. The tab is only built once the owner unlocked it.
final class EntriesStarted extends EntriesEvent {
  const EntriesStarted();
}

/// Search text; debounced.
final class EntriesQueryChanged extends EntriesEvent {
  const EntriesQueryChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

/// Date range, tags, attachments or sort changed. The search text in
/// [filter] is ignored; it comes from [EntriesQueryChanged].
final class EntriesFilterChanged extends EntriesEvent {
  const EntriesFilterChanged(this.filter);

  final EntryFilter filter;

  @override
  List<Object?> get props => [filter];
}

final class EntriesNextPageRequested extends EntriesEvent {
  const EntriesNextPageRequested();
}

final class EntriesRefreshed extends EntriesEvent {
  const EntriesRefreshed();
}

class EntriesState extends Equatable {
  const EntriesState({
    this.status = EntriesStatus.loading,
    this.entries = const [],
    this.total = 0,
    this.filter = const EntryFilter(),
    this.loadingMore = false,
    this.message,
    this.messageId = 0,
  });

  final EntriesStatus status;
  final List<FeedbackEntry> entries;

  /// Matches across all pages for [filter].
  final int total;
  final EntryFilter filter;
  final bool loadingMore;
  final String? message;
  final int messageId;

  bool get hasMore => entries.length < total;
  bool get filtering => filter.narrowing;

  EntriesState copyWith({
    EntriesStatus? status,
    List<FeedbackEntry>? entries,
    int? total,
    EntryFilter? filter,
    bool? loadingMore,
  }) => EntriesState(
    status: status ?? this.status,
    entries: entries ?? this.entries,
    total: total ?? this.total,
    filter: filter ?? this.filter,
    loadingMore: loadingMore ?? this.loadingMore,
    messageId: messageId,
  );

  EntriesState withMessage(String text) => EntriesState(
    status: status,
    entries: entries,
    total: total,
    filter: filter,
    loadingMore: loadingMore,
    message: text,
    messageId: messageId + 1,
  );

  @override
  List<Object?> get props => [
    status,
    entries,
    total,
    filter,
    loadingMore,
    message,
    messageId,
  ];
}

/// The owner's list of feedback with search, filters and sorting.
class EntriesBloc extends Bloc<EntriesEvent, EntriesState> {
  EntriesBloc(this._repository) : super(const EntriesState()) {
    on<EntriesStarted>(_onReload, transformer: restartable());
    on<EntriesQueryChanged>(_onQuery, transformer: restartable());
    on<EntriesFilterChanged>(_onFilter, transformer: restartable());
    on<EntriesRefreshed>(_onReload, transformer: restartable());
    on<EntriesNextPageRequested>(_onNextPage, transformer: droppable());
    _changes = _repository.changes.listen((_) => add(const EntriesRefreshed()));
  }

  late final StreamSubscription<void> _changes;

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }

  static const pageSize = 20;
  static const debounce = Duration(milliseconds: 250);

  final FeedbackRepository _repository;

  Future<void> _onQuery(
    EntriesQueryChanged e,
    Emitter<EntriesState> emit,
  ) async {
    if (e.query == state.filter.query) return;
    // Wait for the user to pause typing; restartable() drops this run if
    // another key arrives first.
    await Future<void>.delayed(debounce);
    var filter = state.filter.copyWith(query: e.query);
    // "Best match" only makes sense with search text.
    if (!filter.hasQuery && filter.sort == EntrySort.relevance) {
      filter = filter.copyWith(sort: EntrySort.newest);
    }
    emit(state.copyWith(filter: filter, status: EntriesStatus.loading));
    await _reload(emit);
  }

  Future<void> _onFilter(
    EntriesFilterChanged e,
    Emitter<EntriesState> emit,
  ) async {
    final filter = EntryFilter(
      query: state.filter.query,
      from: e.filter.from,
      to: e.filter.to,
      tags: e.filter.tags,
      attachments: e.filter.attachments,
      sort: e.filter.sort,
    );
    if (filter == state.filter) return;
    emit(state.copyWith(filter: filter, status: EntriesStatus.loading));
    await _reload(emit);
  }

  Future<void> _onReload(EntriesEvent e, Emitter<EntriesState> emit) =>
      _reload(emit);

  Future<void> _onNextPage(
    EntriesNextPageRequested e,
    Emitter<EntriesState> emit,
  ) async {
    if (state.status != EntriesStatus.ready || !state.hasMore) return;
    emit(state.copyWith(loadingMore: true));
    try {
      final page = await _repository.search(
        state.filter,
        offset: state.entries.length,
        limit: pageSize,
      );
      emit(
        state.copyWith(
          entries: [...state.entries, ...page.items],
          total: page.total,
          loadingMore: false,
        ),
      );
    } catch (err, st) {
      log.e('Loading more entries failed', error: err, stackTrace: st);
      emit(
        state
            .copyWith(loadingMore: false)
            .withMessage('Could not load more entries.'),
      );
    }
  }

  Future<void> _reload(Emitter<EntriesState> emit) async {
    try {
      final page = await _repository.search(state.filter, limit: pageSize);
      emit(
        state.copyWith(
          status: EntriesStatus.ready,
          entries: page.items,
          total: page.total,
        ),
      );
    } catch (err, st) {
      log.e('Loading entries failed', error: err, stackTrace: st);
      emit(
        state
            .copyWith(status: EntriesStatus.failure)
            .withMessage('Could not load entries.'),
      );
    }
  }
}
