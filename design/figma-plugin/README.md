# Plugin Figma: Generator Layar Cowork Tugas

Plugin kecil untuk file **Cowork Tugas – UI Design**. Sekali jalan, plugin ini:

1. Mengganti palet warna (v3): biru lembut `#4C6FFF`, netral hangat, latar gelap **navy** `#12162A`
   untuk layar panggilan. Semua layar lama ikut berubah karena warnanya terikat ke *Variables*.
2. Membuat **20 layar** di halaman **Screens**:
   - **2 · Utama**: Beranda kosong
   - **3 · Grup**: Buat grup, Gabung grup, Scan QR, Info grup, Undang anggota
   - **4 · Chat**: Daftar pesan, Chat grup, Chat pribadi (gaya WhatsApp × Discord)
   - **5 · Tugas**: Buat tugas, Bagian selesai (Oke/Revisi), Minta revisi, Tugas selesai, Tab File
   - **6 · Panggilan**: Panggilan masuk, Video call grup, Panggilan suara, serta konsep Discord:
     Video call + chat (layar terbagi), Chat + video mengambang (PiP), Ruang suara grup

Aman dijalankan berulang: layar dengan nama yang sama dihapus lalu dibuat ulang.

## Cara menjalankan

Butuh **aplikasi Figma desktop** (plugin pengembangan tidak bisa diimpor dari browser).

1. Buka file **Cowork Tugas – UI Design** di Figma desktop.
2. Menu **Plugins → Development → Import plugin from manifest…**
3. Pilih file `manifest.json` di folder ini.
4. Jalankan: **Plugins → Development → Cowork Tugas – Generator Layar**.
5. Tunggu sampai muncul pesan *"Selesai: palet diperbarui + 17 layar dibuat."*
   Kalau muncul pesan *"Gagal: …"*, salin pesannya untuk diperbaiki.

## Gaya chat (WhatsApp × Discord)

| Dari WhatsApp | Dari Discord |
|---|---|
| Gelembung kiri/kanan, pesan sendiri berwarna biru | Pesan dikelompokkan per pengirim (avatar + nama berwarna) |
| Jam & centang dibaca di dalam gelembung | Reaksi emoji di bawah pesan |
| Balas pesan (kutipan) | Mention `@nama` disorot kuning |
| Pesan suara dengan gelombang | Kartu tugas (*embed*) dengan tombol Oke / Perlu revisi |
| Kolom input bulat + tombol mic | Pesan sistem: "Andi menyelesaikan Bab 3" |
