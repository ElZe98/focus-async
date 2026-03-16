import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/tag_model.dart';
import '../data/repositories/tag_repository.dart';
import '../../../../core/sync/sync_manager.dart';

final tagRepositoryProvider = Provider((ref) => TagRepository());

final tagListProvider = NotifierProvider<TagListNotifier, AsyncValue<List<TagModel>>>(() {
  return TagListNotifier();
});

class TagListNotifier extends Notifier<AsyncValue<List<TagModel>>> {
  late final TagRepository _repository;

  @override
  AsyncValue<List<TagModel>> build() {
    _repository = ref.watch(tagRepositoryProvider);
    _loadTags();
    return const AsyncValue.loading();
  }

  Future<void> _loadTags() async {
    try {
      final tags = await _repository.getAllTags();
      state = AsyncValue.data(tags);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addTag(String name, String color) async {
    try {
      await _repository.createTag(name, color: color);
      await _loadTags();
      ref.read(syncProvider).sync(force: true);
    } catch (e) {
      // 错误处理
    }
  }

  Future<void> updateTag(TagModel tag) async {
    try {
      await _repository.updateTag(tag);
      await _loadTags();
      ref.read(syncProvider).sync(force: true);
    } catch (e) {
      // 错误处理
    }
  }

  Future<void> deleteTag(String id) async {
    try {
      await _repository.softDeleteTag(id);
      await _loadTags();
      ref.read(syncProvider).sync(force: true);
    } catch (e) {
      // 错误处理
    }
  }
}

// 选中标签过滤器状态 (使用更现代的 Notifier)
final selectedTagsProvider = NotifierProvider<SelectedTagsNotifier, Set<String>>(() {
  return SelectedTagsNotifier();
});

class SelectedTagsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};

  void toggle(String id) {
    final current = Set<String>.from(state);
    if (current.contains(id)) {
      current.remove(id);
    } else {
      current.add(id);
    }
    state = current;
  }
}

// 任务关联标签 Provider
final taskTagsProvider = FutureProvider.family<List<TagModel>, String>((ref, taskId) async {
  return ref.watch(tagRepositoryProvider).getTagsByTaskId(taskId);
});
