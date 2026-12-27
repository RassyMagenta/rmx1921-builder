# Put your patch here: recovery

Taruh file berakhiran `.patch` di folder ini.

## Aturan

1. Nama diawali angka, dijalankan dari yang terkecil: `1-fix.patch`, `2-lain.patch`, `20-baru.patch`.
2. Diterapkan dengan `patch -p1` dari root source OrangeFox, jadi path diawali `a/` dan `b/`.
3. Simpan dengan akhir baris LF (bukan CRLF).
4. Untuk device tree, path diawali `device/realme/rmx1921/`. `git diff` di dalam satu repo perlu tambahan `--src-prefix=a/<folder>/ --dst-prefix=b/<folder>/`.

## Contoh isi

```diff
--- a/bootable/recovery/file.cpp
+++ b/bootable/recovery/file.cpp
@@ -1,3 +1,3 @@
 baris sebelum
-baris lama
+baris baru
 baris sesudah
```

Baris konteks diawali satu spasi dan harus sama persis dengan file aslinya.

## Cara membuat

Di salinan source yang sama dengan yang dipakai build, edit filenya lalu:

```bash
git diff > 1-fix.patch
```

## Tes sebelum upload

```bash
patch -p1 --dry-run < 1-fix.patch
```

## Kalau gagal

Lihat `patch.log` dan file `.rej` di artifact log. Perbaiki mulai dari angka terkecil.
