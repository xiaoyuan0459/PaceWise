import 'package:flutter_test/flutter_test.dart';
import 'package:pacebridge/data/prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'privacy_notice_seen_v1': true});
  });

  test('sync failure persists until a successful sync clears it', () async {
    await SyncPrefs.recordError('Network unreachable');
    expect(await SyncPrefs.lastError(), 'Network unreachable');

    await SyncPrefs.recordNow();
    expect(await SyncPrefs.lastError(), isNull);
    expect(await SyncPrefs.lastSync(), isNotNull);
  });
}
