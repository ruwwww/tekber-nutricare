// Dibuat oleh Fauzan Azura NRP 5026241161
// Kontrak data Promo E-Book (CRUD: Create, Read pada tabel klaim_ebook).
abstract interface class PromoRepository {
  // true kalau mahasiswa ini sudah pernah klaim promo yang sedang aktif.
  Future<bool> sudahKlaim();

  // Create klaim (status awal 'menunggu', aktif setelah reservasi pertama).
  // Return false kalau sudah pernah klaim (1 kali klaim per akun).
  Future<bool> klaim();
}
