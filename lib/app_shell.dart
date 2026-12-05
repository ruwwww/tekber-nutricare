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
import 'features/tracking/pages/food_diary_page.dart';

// Shell navigasi SEMENTARA (NavigationBar) sampai shell resmi dibuat.
// Halaman Food Diary lama tetap dipakai apa adanya.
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

  // Urutan tab: 0 Food Diary, 1 NutriPlate, 2 Dokter, 3 Record, 4 NutriSight.
  void _pindahTab(int index) => setState(() => _index = index);
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final pages = [
      const FoodDiaryPage(),
      NutriPlatePage(repository: _nutriPlateRepo),
      DokterPage(repository: _consultationRepo),
      ConsultationRecordPage(repository: _consultationRepo),
      // Dibuat oleh Fauzan Azura NRP 5026241161
      NutriSightPage(
        repository: _nutriSightRepo,
        promoRepository: _promoRepo,
        onBukaNutriPlate: () => _pindahTab(1),
        onBukaDokter: () => _pindahTab(2),
      ),
      // -----------------------------------------------------------------------
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.book_outlined),
            selectedIcon: Icon(Icons.book_rounded),
            label: 'Food Diary',
          ),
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
