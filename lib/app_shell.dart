import 'package:flutter/material.dart';

import 'core/app_config.dart';
import 'core/app_routes.dart';
import 'core/widgets/bottom_nav.dart';
import 'features/consultation/data/consultation_repository.dart';
import 'features/consultation/data/in_memory_consultation_repository.dart';
import 'features/consultation/data/supabase_consultation_repository.dart';
import 'features/consultation/pages/consultation_record_page.dart';
import 'features/consultation/pages/dokter_page.dart';
import 'features/nutriplate/data/in_memory_nutriplate_repository.dart';
import 'features/nutriplate/data/nutriplate_repository.dart';
import 'features/nutriplate/data/supabase_nutriplate_repository.dart';
import 'features/nutriplate/pages/nutriplate_page.dart';
// Dibuat oleh Fauzan Azura NRP 5026241161
import 'features/nutrisight/data/in_memory_nutrisight_repository.dart';
import 'features/nutrisight/data/nutrisight_repository.dart';
import 'features/nutrisight/data/supabase_nutrisight_repository.dart';
import 'features/nutrisight/pages/nutrisight_page.dart';
import 'features/promo/data/in_memory_promo_repository.dart';
import 'features/promo/data/promo_repository.dart';
import 'features/promo/data/supabase_promo_repository.dart';
// -----------------------------------------------------------------------------
// Dibuat oleh Azizah Alhasna NRP 5026241186
// Tab pertama memakai Nutri Track (desain 12) menggantikan Food Diary lama.
import 'features/tracking/pages/nutri_track_page.dart';
// -----------------------------------------------------------------------------
// Dibuat oleh Fabian NRP <5026241087>
import 'features/home/pages/home_page.dart';
import 'features/profile/pages/profile_page.dart';

// -----------------------------------------------------------------------------

// Memberi tahu AppShell saat pengguna kembali dari halaman di atasnya.
final appRouteObserver = RouteObserver<PageRoute<dynamic>>();

// Shell navigasi mahasiswa sesuai Figma. Tab: Home, Nutri Track, Nutrisight,
// Profile. NutriPlate, Dokter, dan Record dibuka sebagai halaman biasa.
class AppShell extends StatefulWidget {
  final NutriPlateRepository? nutriPlateRepository;
  final ConsultationRepository? consultationRepository;
  // Dibuat oleh Fauzan Azura NRP 5026241161
  final NutriSightRepository? nutriSightRepository;
  final PromoRepository? promoRepository;
  // ---------------------------------------------------------------------------

  const AppShell({
    super.key,
    this.nutriPlateRepository,
    this.consultationRepository,
    // Dibuat oleh Fauzan Azura NRP 5026241161
    this.nutriSightRepository,
    this.promoRepository,
    // -------------------------------------------------------------------------
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with RouteAware {
  int _index = 0;

  late final NutriPlateRepository _nutriPlateRepo =
      widget.nutriPlateRepository ??
      (AppConfig.useSupabase
          ? SupabaseNutriPlateRepository()
          : InMemoryNutriPlateRepository());

  late final ConsultationRepository _consultationRepo =
      widget.consultationRepository ??
      (AppConfig.useSupabase
          ? SupabaseConsultationRepository()
          : InMemoryConsultationRepository());

  // Dibuat oleh Fauzan Azura NRP 5026241161
  late final NutriSightRepository _nutriSightRepo =
      widget.nutriSightRepository ??
      (AppConfig.useSupabase
          ? SupabaseNutriSightRepository()
          : InMemoryNutriSightRepository());

  late final PromoRepository _promoRepo =
      widget.promoRepository ??
      (AppConfig.useSupabase
          ? SupabasePromoRepository()
          : InMemoryPromoRepository());

  // Urutan tab: 0 Home, 1 Nutri Track, 2 Nutrisight, 3 Profile.
  void _pindahTab(int index) => setState(() {
    _index = index;
    // Dibuat oleh Fabian NRP <5026241087>
    if (index == 0) _homeRefresh++;
    if (index == 3) _profilRefresh++;
  });

  // Dibuat oleh Fabian NRP <5026241087>
  // Dinaikkan setiap tab Home dibuka supaya Home memuat ulang datanya.
  int _homeRefresh = 0;
  // Dinaikkan setelah Home mencatat menu, supaya Nutri Track dimuat ulang.
  int _trackRefresh = 0;
  // ---------------------------------------------------------------------------
  int _profilRefresh = 0;
  bool _perluSegarkan = false;

  Future<void> _buka(Route<void> rute) {
    _perluSegarkan = true;
    return Navigator.of(context).push(rute);
  }

  void _bukaHalaman(Widget halaman) =>
      _buka(MaterialPageRoute<void>(builder: (_) => halaman));

  void _bukaNutriPlate() =>
      _bukaHalaman(NutriPlatePage(repository: _nutriPlateRepo));
  void _bukaDokter() => _bukaHalaman(DokterPage(repository: _consultationRepo));
  void _bukaRecord() =>
      _bukaHalaman(ConsultationRecordPage(repository: _consultationRepo));

  void _bukaScan() {
    _perluSegarkan = true;
    Navigator.of(context).pushNamed(AppRoutes.calorieScan);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final rute = ModalRoute.of(context);
    if (rute is PageRoute) appRouteObserver.subscribe(this, rute);
  }

  @override
  void didPopNext() {
    if (!_perluSegarkan) return;
    _perluSegarkan = false;
    setState(() {
      _homeRefresh++;
      _trackRefresh++;
    });
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      // Dibuat oleh Fabian NRP <5026241087>
      HomePage(
        nutriPlateRepository: _nutriPlateRepo,
        consultationRepository: _consultationRepo,
        nutriSightRepository: _nutriSightRepo,
        refreshSignal: _homeRefresh,
        onCatatanBaru: () => setState(() => _trackRefresh++),
        onBukaNutriTrack: () => _pindahTab(1),
        onBukaNutriPlate: _bukaNutriPlate,
        onBukaDokter: _bukaDokter,
        onBukaRecord: _bukaRecord,
        onBukaNutriSight: () => _pindahTab(2),
      ),
      // -----------------------------------------------------------------------
      // Dibuat oleh Azizah Alhasna NRP 5026241186
      NutriTrackPage(
        key: ValueKey('nutri-track-$_trackRefresh'),
        onBukaNutriPlate: _bukaNutriPlate,
      ),
      // -----------------------------------------------------------------------
      // Dibuat oleh Fauzan Azura NRP 5026241161
      NutriSightPage(
        repository: _nutriSightRepo,
        promoRepository: _promoRepo,
        onBukaNutriPlate: _bukaNutriPlate,
        onBukaDokter: _bukaDokter,
      ),
      // -----------------------------------------------------------------------
      ProfilePage(
        key: ValueKey('profil-$_profilRefresh'),
        consultationRepository: _consultationRepo,
        promoRepository: _promoRepo,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NutriBottomNav(
        index: _index,
        onPilih: _pindahTab,
        onScan: _bukaScan,
      ),
    );
  }
}
