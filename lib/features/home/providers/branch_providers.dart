import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../data/models/branch.dart';
import '../../../data/models/court.dart';
import '../../../data/repositories/gym_repositories.dart';
import '../../../core/branding/brand_provider.dart';
import '../../court_reservations/providers/court_providers.dart';

class OverallOccupancy {
  const OverallOccupancy({required this.current, required this.max});

  final int current;
  final int max;

  double get ratio => max <= 0 ? 0 : current / max;
}

final branchesProvider = StreamProvider<List<Branch>>((ref) {
  final brand = ref.watch(activeBrandProvider);
  return ref.watch(branchRepositoryProvider).watchBranches(brand.id);
});

final overallOccupancyProvider = Provider<OverallOccupancy?>((ref) {
  final branches = ref.watch(branchesProvider).value;
  if (branches == null || branches.isEmpty) return null;
  var current = 0;
  var max = 0;
  for (final branch in branches) {
    current += branch.currentCapacity;
    max += branch.maxCapacity;
  }
  return OverallOccupancy(current: current, max: max);
});

/// Sede elegida por el cliente — persiste en SharedPreferences.
/// Se usa en el selector multi-sede.
class SelectedBranchNotifier extends Notifier<String?> {
  static const _key = 'selected_branch_id';

  @override
  String? build() {
    Future.microtask(_load);
    return null;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (state == null) state = prefs.getString(_key);
  }

  Future<void> select(String branchId) async {
    state = branchId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, branchId);
  }
}

final selectedBranchIdProvider =
    NotifierProvider<SelectedBranchNotifier, String?>(
      SelectedBranchNotifier.new,
    );

/// Sede activa del cliente: la elegida manualmente, si no la de su
/// ficha (`member.branchId`), si no la primera disponible. Null si el
/// club aún no publica sedes (los docs pueden tardar en existir).
final activeBranchProvider = Provider<Branch?>((ref) {
  final branches = ref.watch(branchesProvider).value ?? const <Branch>[];
  if (branches.isEmpty) return null;
  final selected = ref.watch(selectedBranchIdProvider);
  if (selected != null) {
    for (final b in branches) {
      if (b.id == selected) return b;
    }
  }

  /// Sin selección manual, se usa la sede de registro del cliente.
  final memberBranchId = ref.watch(memberProvider).value?.branchId;
  if (memberBranchId != null && memberBranchId.isNotEmpty) {
    for (final b in branches) {
      if (b.id == memberBranchId) return b;
    }
  }
  return branches.first;
});

/// Las canchas visibles en la sede activa. Si la sede no tiene canchas
/// propias solo se conserva el fallback legacy cuando el club tiene una
/// única sede; en multi-sede nunca se muestran canchas de otra sede.
final visibleCourtsProvider = Provider<List<Court>>((ref) {
  final courts = ref.watch(courtsProvider).value ?? const <Court>[];
  final branches = ref.watch(branchesProvider).value ?? const <Branch>[];
  final branch = ref.watch(activeBranchProvider);
  if (branch == null) return courts;
  final own = courts.where((c) => c.branchId == branch.id).toList();
  return own.isEmpty && branches.length == 1 ? courts : own;
});
