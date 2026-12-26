import 'package:flutter_test/flutter_test.dart';
import 'package:luma/features/home/data/models/version_check_result.dart';

void main() {
  VersionCheckResult fromStatus(String status) {
    return VersionCheckResult.fromMap({'status': status});
  }

  test('uses the app text when the version is blocked', () {
    expect(
      fromStatus('blocked').message,
      'Esta versión de la app ya no está disponible.\n'
      'Comunicate con el administrador para conseguir la versión '
      'actualizada.',
    );
  });

  test('uses the app text when an update is recommended', () {
    expect(
      fromStatus('outdated_but_usable').message,
      'Hay una nueva versión disponible. Te recomendamos actualizar.',
    );
  });

  test('uses the app text when the version is up to date', () {
    expect(fromStatus('updated').message, 'La app está actualizada.');
  });

  test('ignores any other field sent by the server', () {
    final result = VersionCheckResult.fromMap({
      'status': 'blocked',
      'message': 'Server text',
    });

    expect(result.message, fromStatus('blocked').message);
  });

  test('throws on an unknown status', () {
    expect(() => fromStatus('other'), throwsArgumentError);
  });
}
