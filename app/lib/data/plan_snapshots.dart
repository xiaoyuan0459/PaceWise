import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pacebridge/data/plan.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PlanSnapshot {
  const PlanSnapshot({
    required this.id,
    required this.name,
    required this.savedAt,
    required this.document,
  });

  final String id;
  final String name;
  final DateTime savedAt;
  final PlanDraftDocument document;

  factory PlanSnapshot.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final savedAt = DateTime.tryParse('${json['savedAt']}');
    final document = json['document'];
    if (id is! String ||
        id.isEmpty ||
        name is! String ||
        name.isEmpty ||
        savedAt == null ||
        document is! Map<String, dynamic>) {
      throw const FormatException('Invalid saved plan');
    }
    return PlanSnapshot(
      id: id,
      name: name,
      savedAt: savedAt,
      document: PlanDraftDocument.fromJson(document),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'savedAt': savedAt.toIso8601String(),
    'document': document.toJson(),
  };
}

class PlanSnapshotStore {
  static const _key = 'plan_snapshots_v1';
  static const _limit = 20;

  static Future<List<PlanSnapshot>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? const [];
    final result = <PlanSnapshot>[];
    for (final item in raw) {
      try {
        result.add(
          PlanSnapshot.fromJson(jsonDecode(item) as Map<String, dynamic>),
        );
      } catch (_) {
        // 忽略旧版本或损坏的本地快照，不影响其他课表。
      }
    }
    result.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return result;
  }

  static Future<PlanSnapshot> save({
    required String name,
    required PlanDraftDocument document,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final snapshot = PlanSnapshot(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim(),
      savedAt: DateTime.now(),
      document: document,
    );
    final current = await load();
    final next = [snapshot, ...current].take(_limit).toList();
    await prefs.setStringList(_key, [
      for (final item in next) jsonEncode(item.toJson()),
    ]);
    return snapshot;
  }

  static Future<void> delete(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await load();
    final next = current.where((item) => item.id != id).toList();
    await prefs.setStringList(_key, [
      for (final item in next) jsonEncode(item.toJson()),
    ]);
  }
}

final planSnapshotsProvider = FutureProvider<List<PlanSnapshot>>((ref) {
  return PlanSnapshotStore.load();
});
