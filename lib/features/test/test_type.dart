// lib/features/test/test_type.dart
enum TestType { strabismus, phoria }

extension TestTypeX on TestType {
  String get label => this == TestType.strabismus ? "사시" : "사위";
}