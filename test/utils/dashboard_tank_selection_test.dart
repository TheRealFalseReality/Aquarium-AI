import 'package:fish_ai/models/tank.dart';
import 'package:fish_ai/utils/dashboard_tank_selection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final tankA = Tank.create(name: 'A', type: 'freshwater');
  final tankB = Tank.create(name: 'B', type: 'freshwater');
  final tankC = Tank.create(name: 'C', type: 'marine');

  test('preserves selected tank when an earlier tank is removed', () {
    final selected = selectDashboardTank([tankB, tankC], tankB.id);

    expect(selected, same(tankB));
  });

  test('falls back to the first tank only when the selected ID is missing', () {
    expect(
      selectDashboardTank([tankA, tankB, tankC], 'deleted-id'),
      same(tankA),
    );
    expect(selectDashboardTank([], 'deleted-id'), isNull);
  });
}
