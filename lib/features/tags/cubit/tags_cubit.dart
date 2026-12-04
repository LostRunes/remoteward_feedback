import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/logging/log.dart';
import '../../../data/models/tag.dart';
import '../../../data/repositories/tag_repository.dart';

class TagsState extends Equatable {
  const TagsState({
    this.tags = const [],
    this.loaded = false,
    this.message,
    this.messageId = 0,
  });

  final List<Tag> tags;
  final bool loaded;
  final String? message;
  final int messageId;

  /// The tag with [name] (any case), or null if it was deleted.
  Tag? byName(String name) {
    final key = name.toLowerCase();
    for (final t in tags) {
      if (t.name.toLowerCase() == key) return t;
    }
    return null;
  }

  TagsState copyWith({List<Tag>? tags, bool? loaded}) => TagsState(
    tags: tags ?? this.tags,
    loaded: loaded ?? this.loaded,
    messageId: messageId,
  );

  TagsState withMessage(String text) => TagsState(
    tags: tags,
    loaded: loaded,
    message: text,
    messageId: messageId + 1,
  );

  @override
  List<Object?> get props => [tags, loaded, message, messageId];
}

/// The tag list, shared by the feedback form, the entries filters and
/// Settings.
class TagsCubit extends Cubit<TagsState> {
  TagsCubit(this._repository) : super(const TagsState());

  final TagRepository _repository;

  Future<void> load() async {
    try {
      emit(state.copyWith(tags: await _repository.tags(), loaded: true));
    } catch (e, st) {
      log.e('Loading tags failed', error: e, stackTrace: st);
      emit(state.copyWith(loaded: true).withMessage('Could not load tags.'));
    }
  }

  /// Returns the saved name, or null (with a message) when it failed.
  Future<String?> add(String name) async {
    try {
      final saved = await _repository.add(name, existing: state.tags);
      await load();
      return saved;
    } on Failure catch (f) {
      emit(state.withMessage(f.message));
      return null;
    }
  }

  Future<bool> rename(Tag tag, String name) =>
      _run(() => _repository.rename(tag, name));

  Future<bool> recolor(Tag tag, int colorIndex) =>
      _run(() => _repository.recolor(tag, colorIndex));

  Future<bool> delete(Tag tag) => _run(() => _repository.delete(tag));

  Future<void> reorder(int oldIndex, int newIndex) async {
    final list = [...state.tags];
    final moved = list.removeAt(oldIndex);
    list.insert(newIndex > oldIndex ? newIndex - 1 : newIndex, moved);
    emit(state.copyWith(tags: list)); // show the new order straight away
    await _run(() => _repository.reorder(list));
  }

  Future<bool> _run(Future<void> Function() action) async {
    try {
      await action();
      await load();
      return true;
    } on Failure catch (f) {
      emit(state.withMessage(f.message));
      return false;
    } catch (e, st) {
      log.e('Tag change failed', error: e, stackTrace: st);
      emit(state.withMessage('Could not save the change.'));
      await load();
      return false;
    }
  }
}
