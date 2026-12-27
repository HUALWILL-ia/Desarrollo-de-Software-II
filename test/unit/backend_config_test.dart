import 'package:ejemplos/core/config/backend.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sin defines, Firebase no se activa y el login explica cómo activarlo', () {
    expect(Backend.enabled, isFalse);
    expect(Backend.problem, contains('firebase.local.json'));
    expect(Backend.missing, contains('FIREBASE_API_KEY'));
    expect(Backend.hasStorage, isFalse);
  });
}
