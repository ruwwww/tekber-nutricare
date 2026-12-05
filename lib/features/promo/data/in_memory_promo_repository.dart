// Dibuat oleh Fauzan Azura NRP 5026241161
import '../../../core/demo_session.dart';
import 'promo_repository.dart';

// Implementasi default tanpa database. Klaim bertahan selama app hidup.
class InMemoryPromoRepository implements PromoRepository {
  final DemoSession session;
  final Set<String> _sudahKlaim = {};

  InMemoryPromoRepository({this.session = demoSession});

  @override
  Future<bool> sudahKlaim() async => _sudahKlaim.contains(session.userId);

  @override
  Future<bool> klaim() async => _sudahKlaim.add(session.userId);
}
