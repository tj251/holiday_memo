import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'memo_service.dart';

class MemoSection extends StatefulWidget {
  final DateTime selectedDate;

  const MemoSection({
    super.key,
    required this.selectedDate,
  });

  @override
  State<MemoSection> createState() => _MemoSectionState();
}

class _MemoSectionState extends State<MemoSection> {
  final titleController = TextEditingController();
  final memoController = TextEditingController();

  bool saving = false;
  bool favoriteOnly = false;

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // 일정 등록
  Future<void> saveMemo() async {
    final title = titleController.text.trim();
    final memo = memoController.text.trim();

    if (title.isEmpty) {
      showMessage('일정 제목을 입력하세요.');
      return;
    }

    setState(() => saving = true);

    try {
      await MemoService.addMemo(
        widget.selectedDate,
        title,
        memo,
      );

      if (!mounted) return;

      titleController.clear();
      memoController.clear();

      showMessage('일정이 저장되었습니다.');
    } catch (e) {
      showMessage('저장 실패: $e');
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  // 일정 수정
  Future<void> editMemo(
    String id,
    String title,
    String memo,
  ) async {
    String newTitle = title;
    String newMemo = memo;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('일정 수정'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: title,
                onChanged: (value) => newTitle = value,
                decoration: const InputDecoration(
                  labelText: '일정 제목',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: memo,
                onChanged: (value) => newMemo = value,
                decoration: const InputDecoration(
                  labelText: '한 줄 메모',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('저장'),
            ),
          ],
        );
      },
    );

    if (result == true && mounted) {
      if (newTitle.trim().isEmpty) {
        showMessage('일정 제목을 입력하세요.');
        return;
      }

      try {
        await MemoService.updateMemo(
          id,
          newTitle.trim(),
          newMemo.trim(),
        );

        showMessage('일정이 수정되었습니다.');
      } catch (e) {
        showMessage('수정 실패: $e');
      }
    }
  }

  // 일정 삭제
  Future<void> removeMemo(String id) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('일정 삭제'),
          content: const Text('이 일정을 삭제하시겠습니까?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('삭제'),
            ),
          ],
        );
      },
    );

    if (result == true && mounted) {
      try {
        await MemoService.deleteMemo(id);
        showMessage('일정이 삭제되었습니다.');
      } catch (e) {
        showMessage('삭제 실패: $e');
      }
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    memoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '일정 및 메모 등록',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 16),

        TextField(
          controller: titleController,
          enabled: !saving,
          decoration: const InputDecoration(
            labelText: '일정 제목',
            border: OutlineInputBorder(),
          ),
        ),

        const SizedBox(height: 12),

        TextField(
          controller: memoController,
          enabled: !saving,
          decoration: const InputDecoration(
            labelText: '한 줄 메모',
            border: OutlineInputBorder(),
          ),
        ),

        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          height: 45,
          child: FilledButton.icon(
            onPressed: saving ? null : saveMemo,
            icon: const Icon(Icons.add),
            label: Text(
              saving ? '저장 중...' : '일정 저장',
            ),
          ),
        ),

        const SizedBox(height: 24),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              favoriteOnly ? '즐겨찾기 목록' : '저장된 일정',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

            FilterChip(
              label: const Text('즐겨찾기'),
              selected: favoriteOnly,
              onSelected: (value) {
                setState(() => favoriteOnly = value);
              },
            ),
          ],
        ),

        const SizedBox(height: 12),

        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: favoriteOnly
              ? MemoService.getFavorites()
              : MemoService.getMemos(widget.selectedDate),

          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(
                '데이터 조회 오류: ${snapshot.error}',
              );
            }

            if (snapshot.connectionState ==
                ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final docs = snapshot.data?.docs ?? [];

            if (docs.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: Text('저장된 일정이 없습니다.'),
                ),
              );
            }

            return Column(
              children: docs.map((doc) {
                final data = doc.data();

                final title =
                    (data['title'] ?? '').toString();

                final memo =
                    (data['memo'] ?? '').toString();

                final date =
                    (data['date'] ?? '').toString();

                final favorite =
                    data['favorite'] == true;

                return Card(
                  child: ListTile(
                    title: Text(title),

                    subtitle: Text(
                      favoriteOnly ? '$date\n$memo' : memo,
                    ),

                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: '즐겨찾기',
                          icon: Icon(
                            favorite
                                ? Icons.star
                                : Icons.star_border,
                            color: favorite
                                ? Colors.amber
                                : Colors.grey,
                          ),
                          onPressed: () async {
                            try {
                              await MemoService.toggleFavorite(
                                doc.id,
                                favorite,
                              );
                            } catch (e) {
                              showMessage('변경 실패: $e');
                            }
                          },
                        ),

                        IconButton(
                          tooltip: '수정',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () {
                            editMemo(doc.id, title, memo);
                          },
                        ),

                        IconButton(
                          tooltip: '삭제',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () {
                            removeMemo(doc.id);
                          },
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),

        const SizedBox(height: 30),
      ],
    );
  }
}