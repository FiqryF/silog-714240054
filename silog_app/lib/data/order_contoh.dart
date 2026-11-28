import '../model/order.dart';

// Padanan untuk sepuluh judul dummy JSONPlaceholder. Order dengan judul
// lain (termasuk hasil input pengguna) tetap ditampilkan apa adanya.
const _pengiriman = [
  (
    asli: 'sunt aut facere repellat provident occaecati excepturi optio reprehenderit',
    judul: 'Pengiriman Sepatu Lari • Bandung → Surabaya',
    keterangan: '10 pasang sepatu lari pria • 3 koli • 42 kg • Layanan reguler',
  ),
  (
    asli: 'qui est esse',
    judul: 'Pengiriman Kaos Katun • Bandung → Makassar',
    keterangan: '120 kaos katun • 6 koli • 36 kg • Layanan kargo',
  ),
  (
    asli: 'ea molestias quasi exercitationem repellat qui ipsa sit aut',
    judul: 'Pengiriman Tas Ransel • Bandung → Medan',
    keterangan: '35 tas ransel • 5 koli • 28 kg • Layanan reguler',
  ),
  (
    asli: 'eum et est occaecati',
    judul: 'Pengiriman Buku • Bandung → Jakarta',
    keterangan: '80 buku pelajaran • 4 koli • 32 kg • Layanan ekspres',
  ),
  (
    asli: 'nesciunt quas odio',
    judul: 'Pengiriman Peralatan Dapur • Bandung → Semarang',
    keterangan: '12 set peralatan dapur • 3 koli • 24 kg • Layanan reguler',
  ),
  (
    asli: 'dolorem eum magni eos aperiam quia',
    judul: 'Pengiriman Jaket • Bandung → Yogyakarta',
    keterangan: '45 jaket • 3 koli • 18 kg • Layanan reguler',
  ),
  (
    asli: 'magnam facilis autem',
    judul: 'Pengiriman Aksesori Komputer • Bandung → Denpasar',
    keterangan: '25 paket aksesori komputer • 2 koli • 15 kg • Layanan ekspres',
  ),
  (
    asli: 'dolorem dolore est ipsam',
    judul: 'Pengiriman Kain • Bandung → Palembang',
    keterangan: '20 gulung kain • 4 koli • 60 kg • Layanan kargo',
  ),
  (
    asli: 'nesciunt iure omnis dolorem tempora et accusantium',
    judul: 'Pengiriman Helm • Bandung → Balikpapan',
    keterangan: '18 helm • 6 koli • 27 kg • Layanan reguler',
  ),
  (
    asli: 'optio molestias id quia eum',
    judul: 'Pengiriman Perlengkapan Kantor • Bandung → Malang',
    keterangan: '30 paket alat tulis • 3 koli • 21 kg • Layanan reguler',
  ),
];

Order tampilkanSebagaiPengiriman(Order order) {
  final id = order.id;
  if (id == null || id < 1 || id > _pengiriman.length) return order;
  final contoh = _pengiriman[id - 1];
  if (order.judul != contoh.asli) return order;
  return Order(
    id: order.id,
    idPelanggan: order.idPelanggan,
    judul: contoh.judul,
    keterangan: contoh.keterangan,
  );
}
