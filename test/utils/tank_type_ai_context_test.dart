import 'package:fish_ai/models/tank.dart';
import 'package:fish_ai/utils/tank_type_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('includes specialized, reef, and custom tank setup in AI context', () {
    final brackish = Tank.create(
      name: 'Brackish',
      type: 'freshwater',
      freshwaterSubtype: 'brackish',
    );
    final reef = Tank.create(name: 'Reef', type: 'marine', isReef: true);
    final custom = Tank.create(
      name: 'Custom',
      type: 'marine',
      customTypeName: 'Mangrove Estuary',
      customTypeDescription: 'Keep salinity low and stable.',
    );

    expect(getTankTypeAiContext(brackish), contains('brackish aquarium'));
    expect(getTankTypeAiContext(reef), contains('reef aquarium'));
    expect(getTankTypeAiContext(custom), contains('Mangrove Estuary'));
    expect(
      getTankTypeAiContext(custom),
      contains('Keep salinity low and stable.'),
    );
  });
}
