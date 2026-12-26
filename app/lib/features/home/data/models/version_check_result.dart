enum VersionCheckStatus { updated, outdatedButUsable, blocked }

class VersionCheckResult {
  final VersionCheckStatus status;

  const VersionCheckResult({required this.status});

  /// Text shown to the user for [status].
  String get message => switch (status) {
        VersionCheckStatus.updated => 'La app está actualizada.',
        VersionCheckStatus.outdatedButUsable =>
          'Hay una nueva versión disponible. Te recomendamos actualizar.',
        VersionCheckStatus.blocked =>
          'Esta versión de la app ya no está disponible.\n'
              'Comunicate con el administrador para conseguir la versión '
              'actualizada.',
      };

  factory VersionCheckResult.fromMap(Map<String, dynamic> map) {
    return VersionCheckResult(
      status: _statusFromString(map['status'] as String),
    );
  }

  static VersionCheckStatus _statusFromString(String raw) {
    switch (raw) {
      case 'updated':
        return VersionCheckStatus.updated;
      case 'outdated_but_usable':
        return VersionCheckStatus.outdatedButUsable;
      case 'blocked':
        return VersionCheckStatus.blocked;
      default:
        throw ArgumentError('Estado de versión desconocido: $raw');
    }
  }
}
