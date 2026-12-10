# Fitur Baru: Login Google, Lupa Password, Notifikasi Email

## Ringkasan perubahan

| Fitur | File |
|---|---|
| Login dengan Google | `lib/features/auth/auth_service.dart`, `login_page.dart`, `role_service.dart`, `pubspec.yaml` |
| Lupa password | `lib/features/auth/forgot_password_page.dart` (baru), `login_page.dart` |
| Notifikasi email | `functions/` (baru), `firebase.json` |

Setelah mengambil perubahan ini jalankan `flutter pub get`.

---

## 1. Login dengan Google

Kode sudah siap. Konfigurasi yang perlu dilakukan sekali:

1. **Firebase Console > Authentication > Sign-in method**: aktifkan **Google**.
2. **Authentication > Settings > User account linking**: pastikan
   **Link accounts that use the same email** aktif (default). Dengan ini karyawan
   yang sudah punya akun email/password dan login Google dengan email yang sama
   tetap memakai UID yang sama, sehingga data `employees/{uid}` tetap terbaca.
3. **Android**: daftarkan SHA-1 dan SHA-256 (`cd android && ./gradlew signingReport`)
   di Project settings > Your apps, lalu unduh ulang `android/app/google-services.json`.
4. **Web client ID**: salin client ID bertipe *Web application* (Google Cloud Console >
   APIs & Services > Credentials, atau `client_type: 3` di `google-services.json`), lalu:
   - jalankan dengan `flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com`, atau
   - isi `defaultValue` di `kGoogleServerClientId` pada `auth_service.dart`.
5. **iOS**: belum dikonfigurasi di `firebase_options.dart`. Jalankan `flutterfire configure`
   lalu tambahkan URL scheme sesuai dokumentasi `google_sign_in`.

Perilaku penting:
- Hanya akun yang sudah punya dokumen di `employees` yang boleh masuk. Email Google yang
  belum terdaftar ditolak dengan pesan "Hubungi administrator HR", dan akun Firebase yang
  baru terbentuk otomatis dihapus.
- Logout juga keluar dari sesi Google, sehingga pemilih akun muncul lagi saat login berikutnya.
- Tombol memakai huruf "G" sederhana. Ganti dengan logo resmi Google jika diperlukan.

## 2. Lupa password

Tombol "Lupa Kata Sandi?" membuka `ForgotPasswordPage` (email terisi otomatis dari kolom login).
Memakai `FirebaseAuth.sendPasswordResetEmail`.

- Pesan sukses selalu sama, apakah email terdaftar atau tidak (tidak membocorkan email mana yang terdaftar).
- Tombol kirim ulang diberi jeda 60 detik.
- Opsional: ubah bahasa dan isi template di Firebase Console > Authentication > Templates >
  Password reset (pilih bahasa Indonesia, ubah nama pengirim/subjek).

## 3. Notifikasi email

Email dikirim dari **Cloud Functions**, bukan dari aplikasi, supaya kredensial SMTP tidak
tertanam di APK.

| Kejadian | Pemicu | Isi email |
|---|---|---|
| Check-In | dokumen `attendances/*` dibuat | jam masuk, status tepat waktu / terlambat X menit (batas 08:00 WIB) |
| Check-Out | `checkOutAt` berubah dari null ke terisi | jam masuk, jam pulang, durasi kerja |

Alamat tujuan diambil dari field `email` di `employees/{uid}`; jika kosong dipakai email akun
Firebase Auth. Karyawan dengan `isActive: false` atau `emailNotifications: false` tidak dikirimi email.

### Deploy

Cloud Functions memerlukan project Firebase paket **Blaze** (bayar sesuai pemakaian; kuota gratis
biasanya cukup untuk skala ini).

```bash
npm install -g firebase-tools
firebase login
cd functions && npm install && cd ..

# 1. Atur SMTP
cp functions/.env.example functions/.env     # lalu isi host, port, user, MAIL_FROM
firebase functions:secrets:set SMTP_PASS     # password SMTP disimpan sebagai secret

# 2. Pastikan REGION di functions/index.js sama dengan lokasi Firestore

# 3. Deploy
firebase deploy --only functions
```

SMTP dengan Gmail: aktifkan verifikasi 2 langkah, buat **App Password**, pakai itu sebagai `SMTP_PASS`.
Untuk volume besar disarankan layanan khusus (SendGrid, Mailgun, Amazon SES) via SMTP yang sama.

### Uji

- Unit test logika email (tanpa jaringan): `cd functions && npm test`
- Uji nyata: check-in dari aplikasi, lalu lihat `firebase functions:log`.

### Pengembangan lanjut (belum dikerjakan)

- Switch "Notifikasi email" di halaman Profil yang menulis `emailNotifications` (perlu
  Firestore rules yang mengizinkan karyawan mengubah field itu pada dokumennya sendiri).
- Email ke admin HR untuk keterlambatan atau karyawan yang belum check-in.
