import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/logging/log.dart';
import '../../../core/services/biometric_service.dart';
import '../../../data/models/feedback_models.dart';
import '../../../data/repositories/feedback_repository.dart';

enum EntriesStatus { locked, unlocking, loading, ready, failure }

sealed class EntriesEvent extends Equatable {
  const EntriesEvent();

  @override
  List<Object?> get props => [];
}

/// Ask for fingerprint / PIN, then load the first page.
final class EntriesUnlockRequested extends EntriesEvent {
  const EntriesUnlockRequested();
}

final class EntriesQueryChanged extends EntriesEvent {
  const EntriesQueryChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

/// Null shows every category.
final class EntriesCategoryChanged extends EntriesEvent {
  const EntriesCategoryChanged(this.category);

  final String? category;

  @override
  List<Object?> get props => [category];
}

final class EntriesNextPageRequested extends EntriesEvent {
  const EntriesNextPageRequested();
}

final class EntriesRefreshed extends EntriesEvent {
  const EntriesRefreshed();
}

class EntriesState extends Equatable {
  const EntriesState({
    this.status = EntriesStatus.locked,
    this.entries = const [],
    this.total = 0,
    this.query = '',
    this.category,
    this.loadingMore = false,
    this.message,
  });

  final EntriesStatus status;
  final List<FeedbackEntry> entries;

  /// Matches across all pages for the current query and category.
  final int total;
  final String query;
  final String? category;
  final bool loadingMore;
  final String? message;

  bool get unlocked =>
      status == EntriesStatus.loading ||
      status == EntriesStatus.ready ||
      (status == EntriesStatus.failure && entries.isNotEmpty);
  bool get hasMore => entries.length < total;
  bool get filtering => query.trim().isNotEmpty || category != null;

  EntriesState copyWith({
    EntriesStatus? status,
    List<FeedbackEntry>? entries,
    int? total,
    String? query,
    String? Function()? category,
    bool? loadingMore,
    String? message,
  }) => EntriesState(
    status: status ?? this.status,
    entries: entries ?? this.entries,
    total: total ?? this.total,
    query: query ?? this.query,
    category: category == null ? this.category : category(),
    loadingMore: loadingMore ?? this.loadingMore,
    message: message,
  );

  @override
  List<Object?> get props => [
    status,
    entries,
    total,
    query,
    category,
    loadingMore,
    message,
  ];
}

/// The owner's private list of feedback. Locked until the owner confirms
/// with fingerprint, face or PIN, so people filling in feedback can't browse
/// other users' details.
class EntriesBloc extends Bloc<EntriesEvent, EntriesState> {
  EntriesBloc(this._repository, this._biometric) : super(const EntriesState()) {
    on<EntriesUnlockRequested>(_onUnlock, transformer: droppable());
    on<EntriesQueryChanged>(_onQuery, transformer: restartable());
    on<EntriesCategoryChanged>(_onCategory, transformer: restartable());
    on<EntriesRefreshed>(_onRefresh, transformer: restartable());
    on<EntriesNextPageRequested>(_onNextPage, transformer: droppable());
  }

  static const pageSize = 20;

  final FeedbackRepository _repository;
  final BiometricService _biometric;

  Future<void> _onUnlock(
    EntriesUnlockRequested e,
    Emitter<EntriesState> emit,
  ) async {
    if (state.unlocked) return;
    emit(state.copyWith(status: EntriesStatus.unlocking));
    try {
      await _biometric.confirmOwner('Confirm it’s you to view feedback');
    } on Failure catch (f) {
      emit(state.copyWith(status: EntriesStatus.locked, message: f.message));
      return;
    }
    emit(state.copyWith(status: EntriesStatus.loading));
    await _reload(emit);
  }

  Future<void> _onQuery(
    EntriesQueryChanged e,
    Emitter<EntriesState> emit,
  ) async {
    if (!state.unlocked || e.query == state.query) return;
    // Wait for the user to pause typing; restartable() drops this run if
    // another key arrives first.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    emit(state.copyWith(query: e.query, status: EntriesStatus.loading));
    await _reload(emit);
  }

  Future<void> _onCategory(
    EntriesCategoryChanged e,
    Emitter<EntriesState> emit,
  ) async {
    if (!state.unlocked || e.category == state.category) return;
    emit(
      state.copyWith(category: () => e.category, status: EntriesStatus.loading),
    );
    await _reload(emit);
  }

  Future<void> _onRefresh(
    EntriesRefreshed e,
    Emitter<EntriesState> emit,
  ) async {
    if (state.unlocked) await _reload(emit);
  }

  Future<void> _onNextPage(
    EntriesNextPageRequested e,
    Emitter<EntriesState> emit,
  ) async {
    if (state.status != EntriesStatus.ready || !state.hasMore) return;
    emit(state.copyWith(loadingMore: true));
    try {
      final page = await _repository.search(
        query: state.query,
        category: state.category,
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
        state.copyWith(
          loadingMore: false,
          message: 'Could not load more entries.',
        ),
      );
    }
  }

  Future<void> _reload(Emitter<EntriesState> emit) async {
    try {
      final page = await _repository.search(
        query: state.query,
        category: state.category,
        limit: pageSize,
      );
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
        state.copyWith(
          status: EntriesStatus.failure,
          message: 'Could not load entries.',
        ),
      );
    }
  }
}
