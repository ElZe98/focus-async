import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/tag_provider.dart';
import '../data/models/tag_model.dart';

class TagManagementPage extends ConsumerWidget {
  const TagManagementPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagsAsync = ref.watch(tagListProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F5F0), // 与主页对齐的温润背景色
      appBar: AppBar(
        title: const Text('标签管理', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      body: tagsAsync.when(
        data: (tags) {
          if (tags.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.label_off_outlined, size: 60, color: Colors.grey.withValues(alpha: 0.3)),
                  const SizedBox(height: 16),
                  const Text('暂无标签', style: TextStyle(color: Colors.grey, fontSize: 13)),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => _showAddTagDialog(context, ref),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('立即创建'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE67E22),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            itemCount: tags.length,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            itemBuilder: (context, index) {
              final tag = tags[index];
              final tagColor = _parseColor(tag.color);
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                    leading: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: tagColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: tagColor.withValues(alpha: 0.3), blurRadius: 6, offset: const Offset(0, 2)),
                        ],
                      ),
                    ),
                    title: Text(tag.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => _showEditTagDialog(context, ref, tag),
                          style: IconButton.styleFrom(backgroundColor: Colors.grey.withValues(alpha: 0.05)),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                          onPressed: () => _confirmDelete(context, ref, tag),
                          style: IconButton.styleFrom(backgroundColor: Colors.redAccent.withValues(alpha: 0.05)),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('加载失败: $err')),
      ),
    );
  }

  void _showAddTagDialog(BuildContext context, WidgetRef ref) {
    _showDialog(context, ref, null);
  }

  void _showEditTagDialog(BuildContext context, WidgetRef ref, TagModel tag) {
    _showDialog(context, ref, tag);
  }

  void _showDialog(BuildContext context, WidgetRef ref, TagModel? tag) {
    final nameController = TextEditingController(text: tag?.name ?? '');
    String selectedColor = tag?.color ?? '#2196F3';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(tag == null ? '新增标签' : '编辑标签'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: '标签名称',
                  hintText: '例如: 工作, 生活, 紧急',
                ),
                autofocus: true,
              ),
              const SizedBox(height: 20),
              const Text('选择颜色', style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  '#F44336', '#E91E63', '#9C27B0', '#673AB7',
                  '#3F51B5', '#2196F3', '#00BCD4', '#009688',
                  '#4CAF50', '#8BC34A', '#CDDC39', '#FFEB3B',
                  '#FFC107', '#FF9800', '#FF5722', '#795548',
                  '#607D8B', '#9E9E9E', '#000000', '#FFFFFF',
                ].map((color) {
                  final isSelected = selectedColor.toUpperCase() == color.toUpperCase();
                  return GestureDetector(
                    onTap: () => setState(() => selectedColor = color),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: _parseColor(color),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? Colors.black : Colors.grey.withValues(alpha: 0.2),
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: isSelected ? [BoxShadow(color: _parseColor(color).withValues(alpha: 0.4), blurRadius: 4)] : null,
                      ),
                      child: isSelected ? Icon(Icons.check, size: 16, color: _parseColor(color).computeLuminance() > 0.5 ? Colors.black : Colors.white) : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('自定义 (Hex): ', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 32,
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: '#RRGGBB',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        style: const TextStyle(fontSize: 13, fontFamily: 'monospace'),
                        onChanged: (val) {
                          if (val.startsWith('#') && (val.length == 7 || val.length == 9)) {
                            setState(() => selectedColor = val);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _parseColor(selectedColor),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  if (tag == null) {
                    ref.read(tagListProvider.notifier).addTag(nameController.text, selectedColor);
                  } else {
                    ref.read(tagListProvider.notifier).updateTag(tag.copyWith(name: nameController.text, color: selectedColor));
                  }
                  Navigator.pop(context);
                }
              },
              child: const Text('确认'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref, TagModel tag) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除标签'),
        content: Text('确定要删除标签 "${tag.name}" 吗？这不会删除任务，但会移除任务上的此标签。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          TextButton(
            onPressed: () {
              ref.read(tagListProvider.notifier).deleteTag(tag.id);
              Navigator.pop(context);
            },
            child: const Text('删除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Color _parseColor(String hex) {
    try {
      String cleanHex = hex.replaceFirst('#', '');
      if (cleanHex.length == 6) {
        cleanHex = 'FF$cleanHex';
      }
      return Color(int.parse(cleanHex, radix: 16));
    } catch (_) {
      return Colors.blue;
    }
  }
}
