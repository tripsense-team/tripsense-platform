import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trip/features/trips/presentation/trip_tools_screen.dart';

void main() {
  const key = 'tripsense:checklist:t1';
  const alice = TripToolsStorage(userId: 'alice');
  const bob = TripToolsStorage(userId: 'bob');

  test('each account keeps its own list for the same trip', () async {
    SharedPreferences.setMockInitialValues({});
    await alice.write(key, ['passport']);
    expect(await bob.read(key), isNull);
    expect(await alice.read(key), ['passport']);
  });

  test('a list saved before accounts were in the key is kept', () async {
    SharedPreferences.setMockInitialValues({key: '["charger"]'});
    expect(await alice.read(key), ['charger']);
    expect(await alice.read(key), ['charger']);
    expect(await bob.read(key), isNull);
  });
}
