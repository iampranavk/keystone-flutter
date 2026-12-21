import 'package:equatable/equatable.dart';

final class Profile extends Equatable {
  const new({required this.id, this.displayName});

  factory fromJson(Map<String, dynamic> json) => Profile(
    id: json['id'] as String,
    displayName: json['display_name'] as String?,
  );

  /// Matches the check constraint on `profiles.display_name`.
  static const maxDisplayNameLength = 50;

  final String id;
  final String? displayName;

  @override
  List<Object?> get props => [id, displayName];
}
