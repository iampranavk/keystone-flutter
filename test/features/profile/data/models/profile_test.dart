import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/features/profile/data/models/profile.dart';

void main() {
  group('Profile.fromJson', () {
    test('reads a row from public.profiles', () {
      expect(
        Profile.fromJson(const {'id': 'u1', 'display_name': 'Pranav'}),
        const Profile(id: 'u1', displayName: 'Pranav'),
      );
    });

    test('allows an empty display name', () {
      expect(
        Profile.fromJson(const {'id': 'u1', 'display_name': null}),
        const Profile(id: 'u1'),
      );
    });
  });
}
