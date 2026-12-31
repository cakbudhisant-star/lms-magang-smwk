// Konfigurasi LMS Magang SMK Wahana Karya Surabaya.
//
// Kosong = Mode Demo lokal (data CONTOH di perangkat ini saja).
// Untuk mode online, isi dua nilai di bawah dari dashboard project database:
//   Settings -> API -> Project URL dan publishable key (anon public).
//
// PENTING: hanya isi publishable key (anon public).
// JANGAN PERNAH mengisi secret key / service_role key di file ini,
// karena file ini bisa dibaca siapa saja yang membuka website.
// Keamanan data dijaga oleh Row Level Security (RLS) di database,
// lihat supabase-schema.sql.
window.LMS_CONFIG = {
  supabaseUrl: "",
  supabaseAnonKey: ""
};
