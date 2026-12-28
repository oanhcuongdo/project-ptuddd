import 'package:flutter_test/flutter_test.dart';
import 'package:nutritrack_ai/data/firestore/firestore_user_profile_repository.dart';
import 'package:nutritrack_ai/domain/entities/user_profile.dart';
import 'package:nutritrack_ai/domain/enums.dart';

void main() {
  final decode = FirestoreUserProfileRepository.profileFromMap;
  final encode = FirestoreUserProfileRepository.profileToMap;

  test('Tài khoản cũ giữ nguyên năm sinh, mục tiêu và xác nhận tuổi', () {
    final profile = decode('u1', {'birth_year': 2000, 'age_confirmed': true, 'goal': 'less_sugar'});
    expect(profile.birthYear, 2000);
    expect(profile.isOnboarded, isTrue);
    expect(profile.goal, Goal.lessSugar);
    expect(profile.nutrition.weightKg, isNull);
    expect(profile.nutrition.activity, isNull);
  });

  test('Sửa mục tiêu vẫn giữ số đo, xóa số đo ghi đè cả dữ liệu merge', () {
    final profile = decode('u1', {
      'nutrition': {
        'height_cm': 170,
        'weight_kg': 72.5,
        'target_weight_kg': 68,
        'activity': 'high',
      },
    });
    final updated = decode('u1', encode(profile.copyWith(goal: Goal.balanced)));
    expect(updated.nutrition.heightCm, 170.0);
    expect(updated.nutrition.weightKg, 72.5);
    expect(updated.nutrition.targetWeightKg, 68.0);
    expect(updated.nutrition.activity, ActivityLevel.high);
    final cleared = encode(updated.copyWith(nutrition: const NutritionProfile()));
    expect(cleared['nutrition'], {
      'height_cm': null,
      'weight_kg': null,
      'target_weight_kg': null,
      'activity': null,
    });
  });
}
