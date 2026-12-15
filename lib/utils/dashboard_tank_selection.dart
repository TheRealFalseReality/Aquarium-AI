import '../models/tank.dart';

Tank? selectDashboardTank(List<Tank> tanks, String? selectedTankId) {
  if (tanks.isEmpty) return null;
  for (final tank in tanks) {
    if (tank.id == selectedTankId) return tank;
  }
  return tanks.first;
}
