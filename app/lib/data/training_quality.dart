import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pacebridge/src/rust/api/app.dart' as rust;

class QualityComponentDraft {
  const QualityComponentDraft({
    required this.key,
    required this.score,
    required this.weight,
  });

  final String key;
  final int score;
  final int weight;

  factory QualityComponentDraft.fromJson(Map<String, dynamic> json) {
    return QualityComponentDraft(
      key: json['key'] as String? ?? '',
      score: (json['score'] as num?)?.toInt() ?? 0,
      weight: (json['weight'] as num?)?.toInt() ?? 0,
    );
  }
}

class SplitSegmentDraft {
  const SplitSegmentDraft({required this.index, required this.segment});

  final int index;
  final String segment;

  factory SplitSegmentDraft.fromJson(Map<String, dynamic> json) {
    return SplitSegmentDraft(
      index: (json['index'] as num?)?.toInt() ?? 0,
      segment: json['segment'] as String? ?? 'unlabeled',
    );
  }
}

class WorkoutQualityDraft {
  const WorkoutQualityDraft({
    required this.workoutId,
    required this.date,
    required this.plannedName,
    required this.completion,
    required this.completionBasis,
    required this.paceCv,
    required this.loadRatio,
    required this.recoveryScore,
    required this.feedbackRating,
    required this.paceCvBasis,
    required this.mainSetSplits,
    required this.splitSegments,
    required this.score,
    required this.grade,
    required this.confidence,
    required this.components,
    required this.suggestions,
  });

  final String workoutId;
  final String date;
  final String? plannedName;
  final double? completion;
  final String? completionBasis;
  final double? paceCv;
  final double? loadRatio;
  final int? recoveryScore;
  final int? feedbackRating;
  final String paceCvBasis;
  final int mainSetSplits;
  final List<SplitSegmentDraft> splitSegments;
  final int? score;
  final String grade;
  final String confidence;
  final List<QualityComponentDraft> components;
  final List<String> suggestions;

  factory WorkoutQualityDraft.fromJson(Map<String, dynamic> json) {
    final quality = json['quality'] as Map<String, dynamic>? ?? const {};
    return WorkoutQualityDraft(
      workoutId: json['workoutId'] as String? ?? '',
      date: json['date'] as String? ?? '',
      plannedName: json['plannedName'] as String?,
      completion: (json['completion'] as num?)?.toDouble(),
      completionBasis: json['completionBasis'] as String?,
      paceCv: (json['paceCv'] as num?)?.toDouble(),
      loadRatio: (json['loadRatio'] as num?)?.toDouble(),
      recoveryScore: (json['recoveryScore'] as num?)?.toInt(),
      feedbackRating: (json['feedbackRating'] as num?)?.toInt(),
      paceCvBasis: json['paceCvBasis'] as String? ?? 'unavailable',
      mainSetSplits: (json['mainSetSplits'] as num?)?.toInt() ?? 0,
      splitSegments: [
        for (final item in json['splitSegments'] as List? ?? const [])
          if (item is Map<String, dynamic>) SplitSegmentDraft.fromJson(item),
      ],
      score: (quality['score'] as num?)?.toInt(),
      grade: quality['grade'] as String? ?? 'unknown',
      confidence: quality['confidence'] as String? ?? 'low',
      components: [
        for (final item in quality['components'] as List? ?? const [])
          if (item is Map<String, dynamic>)
            QualityComponentDraft.fromJson(item),
      ],
      suggestions: [
        for (final item in quality['suggestions'] as List? ?? const [])
          if (item is String) item,
      ],
    );
  }
}

class PlanReviewDayDraft {
  const PlanReviewDayDraft({
    required this.date,
    required this.verdict,
    required this.plannedName,
    required this.actualWorkoutIds,
    required this.completion,
    required this.qualityScore,
  });

  final String date;
  final String verdict;
  final String? plannedName;
  final List<String> actualWorkoutIds;
  final double? completion;
  final int? qualityScore;

  factory PlanReviewDayDraft.fromJson(Map<String, dynamic> json) {
    return PlanReviewDayDraft(
      date: json['date'] as String? ?? '',
      verdict: json['verdict'] as String? ?? 'none',
      plannedName: json['plannedName'] as String?,
      actualWorkoutIds: [
        for (final item in json['actualWorkoutIds'] as List? ?? const [])
          if (item is String) item,
      ],
      completion: (json['completion'] as num?)?.toDouble(),
      qualityScore: (json['qualityScore'] as num?)?.toInt(),
    );
  }
}

class PlanReviewDraft {
  const PlanReviewDraft({
    required this.from,
    required this.to,
    required this.plannedDays,
    required this.completedDays,
    required this.missedDays,
    this.partialDays = 0,
    this.unverifiedDays = 0,
    required this.extraDays,
    required this.completionRate,
    required this.volumeCompletion,
    required this.averageQuality,
    required this.score,
    required this.grade,
    required this.confidence,
    required this.insights,
    required this.suggestions,
    required this.days,
  });

  final String from;
  final String to;
  final int plannedDays;
  final int completedDays;
  final int missedDays;
  final int partialDays;
  final int unverifiedDays;
  final int extraDays;
  final double? completionRate;
  final double? volumeCompletion;
  final double? averageQuality;
  final int? score;
  final String grade;
  final String confidence;
  final List<String> insights;
  final List<String> suggestions;
  final List<PlanReviewDayDraft> days;

  factory PlanReviewDraft.fromJson(Map<String, dynamic> json) {
    return PlanReviewDraft(
      from: json['from'] as String? ?? '',
      to: json['to'] as String? ?? '',
      plannedDays: (json['plannedDays'] as num?)?.toInt() ?? 0,
      completedDays: (json['completedDays'] as num?)?.toInt() ?? 0,
      missedDays: (json['missedDays'] as num?)?.toInt() ?? 0,
      partialDays: (json['partialDays'] as num?)?.toInt() ?? 0,
      unverifiedDays: (json['unverifiedDays'] as num?)?.toInt() ?? 0,
      extraDays: (json['extraDays'] as num?)?.toInt() ?? 0,
      completionRate: (json['completionRate'] as num?)?.toDouble(),
      volumeCompletion: (json['volumeCompletion'] as num?)?.toDouble(),
      averageQuality: (json['averageQuality'] as num?)?.toDouble(),
      score: (json['score'] as num?)?.toInt(),
      grade: json['grade'] as String? ?? 'unknown',
      confidence: json['confidence'] as String? ?? 'low',
      insights: [
        for (final item in json['insights'] as List? ?? const [])
          if (item is String) item,
      ],
      suggestions: [
        for (final item in json['suggestions'] as List? ?? const [])
          if (item is String) item,
      ],
      days: [
        for (final item in json['days'] as List? ?? const [])
          if (item is Map<String, dynamic>) PlanReviewDayDraft.fromJson(item),
      ],
    );
  }
}

final workoutQualityProvider =
    FutureProvider.family<WorkoutQualityDraft?, String>((ref, workoutId) async {
      try {
        final json = rust.workoutQualityJson(workoutId: workoutId);
        if (json == 'null') return null;
        return WorkoutQualityDraft.fromJson(
          jsonDecode(json) as Map<String, dynamic>,
        );
      } catch (_) {
        return null;
      }
    });

final planReviewProvider = FutureProvider.family<PlanReviewDraft?, int>((
  ref,
  days,
) async {
  try {
    final json = await rust.planReviewJson(days: days);
    return PlanReviewDraft.fromJson(jsonDecode(json) as Map<String, dynamic>);
  } catch (_) {
    return null;
  }
});
