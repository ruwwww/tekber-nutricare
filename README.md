# NutriCare

Aplikasi mobile (Flutter + Supabase) untuk tracking gizi mahasiswa ITS. TEKBER FP 2026.

## Anggota Kelompok 1 (Teknologi Berkembang B)

| Nama | NRP | GitHub |
|------|-----|--------|
| Fabian Iqbal Firjatullah | 5026241087 | [@fabianiqbal](https://github.com/fabianiqbal) |
| Muhammad Fairuz Ahnaf | 5026241169 | [@fairuz-ahnaf](https://github.com/fairuz-ahnaf) |
| Fauzan Azura | 5026241161 | [@fauzanazura26-hub](https://github.com/fauzanazura26-hub) |
| Azizah Al Hasna | 5026241186 | [@AzizahAlhasna](https://github.com/AzizahAlhasna) |
| M Erfan Zidni | 5026241177 | [@Erfanzxz](https://github.com/Erfanzxz) |
| Abdurrahman Izzudin Al Faruq | 5026241093 | [@ruwwww](https://github.com/ruwwww) |
| Ida Bagus Satria Wiracita | 5026241144 | [@Wiracita](https://github.com/Wiracita) | 

## Setup
```bash
flutter pub get
cp .env.example .env   # isi SUPABASE_URL & SUPABASE_PUBLISHABLE_KEY (jangan di-commit)
flutter run
```

## Struktur
- `lib/core/` — config Supabase, theme
- `lib/features/{auth,tracking,consultation,profile}/` — per fitur
- `supabase/migrations/` — skema SQL (database & ERD)
