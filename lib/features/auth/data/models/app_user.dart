import 'package:equatable/equatable.dart';

class AppUser extends Equatable {
  const new({required this.id, this.email});

  final String id;
  final String? email;

  @override
  List<Object?> get props => [id, email];
}
