# Cara kerja

## Dua peran

- **Anda: pemilik produk.** Anda memutuskan apa yang dibangun dan aturan bisnisnya. Anda juga menyetujui perubahan pada dokumen terlindungi dan melakukan UAT.
- **Claude: tim pembangun.** Satu koordinator memakai dua subagent:
  - `tiket:pelaksana` menulis kode;
  - `tiket:peninjau` meninjau hasilnya dengan konteks yang bersih.

## Alur besar

```
siapkan-proyek → rencanakan-produk → rencanakan-tahap → jalankan ⇄ catat-keputusan
                                           ↑                      │
                                           └── /retro ←── tahap selesai
                                                                  │
                                                       UAT → deploy
```

## Satu putaran `/tiket:jalankan`

1. **Pilih tiket.** Koordinator mengambil tiket bernomor terkecil yang memenuhi tiga syarat:
   - berlabel `ready-for-agent`;
   - tidak berlabel `needs-info`;
   - semua tiket di bagian "Blocked by"-nya sudah tertutup.
2. **Pelaksana menulis kode, test lebih dulu.** Setiap kriteria penerimaan dikerjakan dalam siklus merah → hijau. Selama bekerja, pelaksana hanya menjalankan test yang disentuhnya. Setelah commit, ia menjalankan perintah verify dan test e2e satu kali untuk seluruh proyek. Bila keduanya hijau, hasilnya tercatat untuk commit itu.
3. **Peninjau memeriksa dua sumbu.**
   - Spec: apakah ini yang diminta?
   - Standards: apakah ditulis dengan benar?

   Peninjau membaca catatan hasil pemeriksaan pelaksana, jadi tidak menjalankan ulang seluruh test.

   Hasilnya `PASS` atau `FIX`. Bila `FIX`, temuan dikirim ke pelaksana. Setelah tiga putaran yang masih `FIX`, tiket diparkir.
4. **Pemeriksaan lokal, PR, dan CI.** Koordinator memastikan perintah verify dan test e2e sudah hijau di laptop untuk commit yang akan di-push. Bila catatan pelaksana cocok dengan commit itu, pemeriksaan tidak diulang. Bila tidak cocok, misalnya setelah `main` digabungkan, pemeriksaan dijalankan lagi. Setelah itu koordinator push, membuka PR, dan mengecek CI tiap 60 detik.
   - Bila CI merah, pelaksana memperbaikinya, paling banyak dua putaran.
   - Bila yang gagal adalah test yang tidak disentuh perubahan itu, job yang gagal dijalankan ulang sekali dulu.
   - PR yang mengubah berkas terlindungi menunggu label dari Anda. Koordinator tidak ikut menunggu: ia lanjut ke tiket berikutnya, dan putaran berikutnya me-merge PR itu setelah labelnya terpasang.
5. **Merge, lalu kembali ke langkah 1.**

Selama CI sebuah PR berjalan di GitHub, koordinator sudah mulai mengerjakan tiket berikutnya, asalkan tiket itu tidak menunggu PR tersebut. Paling banyak dua tiket berjalan bersamaan: satu di CI dan satu sedang dikerjakan. PR tetap di-merge satu per satu. Alasannya ada di ADR-0005 kit.

Keadaan pekerjaan tersimpan di GitHub: issue, label, branch, dan PR. Kalau sesi terputus, `/tiket:jalankan` berikutnya melanjutkan dari situ.

## Dua jenis ketidakjelasan

Inilah inti cara kerja kit.

- **Teknis.** Contohnya nama berkas, pola kode, cara menguji, dan urutan tampil. Claude memutuskan sendiri, lalu mencatat keputusan, alasan, dan risikonya di PR.
- **Bisnis.** Contohnya rumus, angka, ambang, hak akses, dan apa yang dilihat pengguna. Claude tidak menebak. Tiketnya diparkir dengan label `needs-info`, dan Anda menerima pertanyaan beserta pilihan jawaban, salah satunya rekomendasi. Jawaban Anda dicatat oleh `/tiket:catat-keputusan` lewat PR keputusan. Tiket yang diparkir menunggu PR itu di-merge, lalu dikerjakan lagi oleh `/tiket:jalankan`.

Hal yang belum Anda putuskan dicatat di `docs/OPEN-DECISIONS.md`, lengkap dengan nilai contoh. Claude boleh memakai nilai contoh itu, ditandai `[CONTOH]`, supaya pekerjaan tidak berhenti. Nilai contoh tidak pernah menjadi aturan tetap.

## Pagar

- **Berkas terlindungi.** PRD, glosarium, ADR, aturan agent, dan CI hanya berubah lewat PR. PR itu harus berlabel `disetujui-pemilik`, dan label itu hanya Anda yang memasang. CI menolak PR yang mengubah berkas terlindungi tanpa label itu.
- **Daftar izin dependency.** Library baru di luar daftar membuat CI merah, dan tiketnya diparkir sampai Anda memutuskan.
- **CI hijau wajib.** Perubahan masuk ke `main` hanya lewat PR yang CI-nya hijau.
- **Izin agent.** `.claude/settings.json` melarang beberapa perintah, misalnya force-push, push langsung ke `main`, mengubah label, dan perintah yang menyebut label persetujuan.
- **Akun agen.** Agent menulis ke GitHub lewat akunnya sendiri, bukan akun Anda, dan menjaga lajunya. Lihat [Akun agen](agent-account.md).
- **Satu koordinator per akun agen.** Hanya satu `/tiket:jalankan` yang berjalan pada satu waktu, di semua repo Anda.

## Kapan sebuah tiket dianggap selesai

Sebuah tiket selesai bila keempat syarat ini terpenuhi:
- semua kriteria penerimaan tercentang;
- perintah verify hijau;
- peninjau memberi `PASS`;
- CI hijau.

Setelah itu tidak ada tambahan lagi.
