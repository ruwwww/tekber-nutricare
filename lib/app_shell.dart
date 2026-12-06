import 'package:flutter/material.dart';

import 'core/app_config.dart';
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
// -----------------------------------------------------------------------------

// Shell navigasi SEMENTARA (NavigationBar) sampai shell resmi dibuat.
// Tab pertama: Home (Fabian), lalu Nutri Track (pengganti Food Diary lama).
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

class _AppShellState extends State<AppShell> {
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

  // Urutan tab: 0 Home, 1 Nutri Track, 2 NutriPlate, 3 Dokter, 4 Record,
  // 5 NutriSight.
  void _pindahTab(int index) => setState(() {
    _index = index;
    // Dibuat oleh Fabian NRP <5026241087>
    if (index == 0) _homeRefresh++;
  });

  // Dibuat oleh Fabian NRP <5026241087>
  // Dinaikkan setiap tab Home dibuka supaya Home memuat ulang datanya.
  int _homeRefresh = 0;
  // Dinaikkan setelah Home mencatat menu, supaya Nutri Track dimuat ulang.
  int _trackRefresh = 0;
  // ---------------------------------------------------------------------------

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
        onBukaNutriPlate: () => _pindahTab(2),
        onBukaDokter: () => _pindahTab(3),
        onBukaRecord: () => _pindahTab(4),
        onBukaNutriSight: () => _pindahTab(5),
      ),
      // -----------------------------------------------------------------------
      // Dibuat oleh Azizah Alhasna NRP 5026241186
      NutriTrackPage(
        key: ValueKey('nutri-track-$_trackRefresh'),
        onBukaNutriPlate: () => _pindahTab(2),
      ),
      // -----------------------------------------------------------------------
      NutriPlatePage(repository: _nutriPlateRepo),
      DokterPage(repository: _consultationRepo),
      ConsultationRecordPage(repository: _consultationRepo),
      // Dibuat oleh Fauzan Azura NRP 5026241161
      NutriSightPage(
        repository: _nutriSightRepo,
        promoRepository: _promoRepo,
        onBukaNutriPlate: () => _pindahTab(2),
        onBukaDokter: () => _pindahTab(3),
      ),
      // -----------------------------------------------------------------------
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _pindahTab,
        destinations: const [
          // Dibuat oleh Fabian NRP <5026241087>
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          // -------------------------------------------------------------------
          // Dibuat oleh Azizah Alhasna NRP 5026241186
          NavigationDestination(
            icon: Icon(Icons.edit_note_outlined),
            selectedIcon: Icon(Icons.edit_note_rounded),
            label: 'Nutri Track',
          ),
          // -------------------------------------------------------------------
          NavigationDestination(
            icon: Icon(Icons.restaurant_outlined),
            selectedIcon: Icon(Icons.restaurant_rounded),
            label: 'NutriPlate',
          ),
          NavigationDestination(
            icon: Icon(Icons.medical_services_outlined),
            selectedIcon: Icon(Icons.medical_services_rounded),
            label: 'Dokter',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note_rounded),
            label: 'Record',
          ),
          // Dibuat oleh Fauzan Azura NRP 5026241161
          NavigationDestination(
            icon: Icon(Icons.newspaper_outlined),
            selectedIcon: Icon(Icons.newspaper_rounded),
            label: 'NutriSight',
          ),
          // -------------------------------------------------------------------
        ],
      ),
    );
  }
}
