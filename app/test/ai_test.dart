import 'package:flutter_test/flutter_test.dart';
import 'package:pacebridge/data/ai.dart';
import 'package:pacebridge/data/format.dart';

String _planJson({required String date}) =>
    '''
{"format":"zeppbridge-plan/3","from":"$date","to":"$date","workouts":[
  {"date":"$date","sport":"running","name":"轻松跑","focus":"有氧基础",
   "description":"保持能对话的强度",
   "steps":[{"kind":"warmup","duration":"10min"},{"kind":"active","duration":"30min","target":"hr 135-150"}]}
]}''';

void main() {
  test('extracts a plan block from an assistant reply', () {
    final today = formatIsoDate(DateTime.now());
    final reply =
        '先给结论：这周以轻松跑为主。\n\n'
        '```plan\n${_planJson(date: today)}\n```\n\n'
        '推送前请在课表页确认。';
    final plan = extractPlanDocument(reply);
    expect(plan, isNotNull);
    expect(plan!.workouts.length, 1);
    expect(plan.workoutOn(today)?.name, '轻松跑');
  });

  test('ignores replies without a valid plan', () {
    expect(extractPlanDocument('今天适合休息。'), isNull);
    expect(extractPlanDocument('```plan\n{"workouts":[]}\n```'), isNull);
    expect(extractPlanDocument('```json\n{"foo":1}\n```'), isNull);
  });

  test('drops workouts outside the editor horizon', () {
    final today = formatIsoDate(DateTime.now());
    final old = formatIsoDate(
      DateTime.now().subtract(const Duration(days: 10)),
    );
    final plan = extractPlanDocument(
      '```plan\n'
      '{"workouts":['
      '{"date":"$old","sport":"running","name":"旧课","steps":[{"kind":"active","duration":"20min"}]},'
      '{"date":"$today","sport":"running","name":"新课","steps":[{"kind":"active","duration":"20min"}]}'
      ']}\n```',
    )!;
    final fitted = fitPlanToHorizon(plan);
    expect(fitted.dropped, 1);
    expect(fitted.document!.workouts.length, 1);
    expect(fitted.document!.from, today);
    expect(
      fitted.document!.to,
      formatIsoDate(DateTime.now().add(const Duration(days: 27))),
    );
  });

  test('a plan entirely outside the horizon is rejected', () {
    final old = formatIsoDate(
      DateTime.now().subtract(const Duration(days: 10)),
    );
    final plan = extractPlanDocument('```plan\n${_planJson(date: old)}\n```')!;
    expect(fitPlanToHorizon(plan).document, isNull);
  });

  test('every expert carries a prompt', () {
    for (final expert in AiExpert.values) {
      expect(expert.prompt.trim(), isNotEmpty);
    }
  });
}
