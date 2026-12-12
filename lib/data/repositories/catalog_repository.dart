import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../mock/mock_data.dart';
import '../models/coupon.dart';
import '../models/promo.dart';
import '../models/sponsor_ad.dart';

abstract class CatalogRepository {
  Stream<List<Promo>> watchPromotions(String? branchId);
  Stream<List<Coupon>> watchCoupons(String? branchId);
  /// Los anuncios ya no se segmentan por sede — cualquier ad activo lo
  /// ven TODOS los socios, sin importar su sucursal.
  Stream<List<SponsorAd>> watchSponsorAds();
}

bool _isFutureOrNull(dynamic ts) {
  if (ts == null) return true;
  final ms = ts is Timestamp ? ts.millisecondsSinceEpoch : ts as num?;
  return ms == null || ms.toInt() > DateTime.now().millisecondsSinceEpoch;
}

bool _targetsBranch(Map<String, dynamic> map, String? branchId) {
  final docBranch = map['branch_id'];
  return branchId == null || docBranch == null || docBranch == branchId;
}

class FirestoreCatalogRepository implements CatalogRepository {
  FirestoreCatalogRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Stream<List<Promo>> watchPromotions(String? branchId) {
    return _db
        .collection('promotions')
        .where('type', isEqualTo: 'banner')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .where(
                (doc) =>
                    _isFutureOrNull(doc.data()['expires_at']) &&
                    _targetsBranch(doc.data(), branchId),
              )
              .map((doc) => Promo.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Stream<List<Coupon>> watchCoupons(String? branchId) {
    return _db
        .collection('promotions')
        .where('type', isEqualTo: 'coupon')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .where(
                (doc) =>
                    _isFutureOrNull(doc.data()['expires_at']) &&
                    _targetsBranch(doc.data(), branchId),
              )
              .map((doc) => Coupon.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Stream<List<SponsorAd>> watchSponsorAds() {
    return _db
        .collection('sponsorAds')
        .where('status', isEqualTo: 'ACTIVE')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .where((doc) => _isFutureOrNull(doc.data()['ends_at']))
              .map((doc) => SponsorAd.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }
}

class MockCatalogRepository implements CatalogRepository {
  @override
  Stream<List<Promo>> watchPromotions(String? branchId) async* {
    yield mockPromos;
  }

  @override
  Stream<List<Coupon>> watchCoupons(String? branchId) async* {
    yield mockCoupons;
  }

  @override
  Stream<List<SponsorAd>> watchSponsorAds() async* {
    yield mockSponsorAds;
  }
}

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return AppConfig.firebaseActive
      ? FirestoreCatalogRepository()
      : MockCatalogRepository();
});
