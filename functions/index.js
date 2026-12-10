'use strict';

const admin = require('firebase-admin');
const nodemailer = require('nodemailer');
const {logger, setGlobalOptions} = require('firebase-functions/v2');
const {
  onDocumentCreated,
  onDocumentUpdated,
} = require('firebase-functions/v2/firestore');
const {defineSecret, defineString} = require('firebase-functions/params');

const {handleCheckIn, handleAttendanceUpdate} = require('./src/handlers');

// Region HARUS sama dengan lokasi database Firestore
// (cek di Firebase Console > Firestore > Data > lokasi), mis.
// asia-southeast2 (Jakarta), us-central1, nam5 -> us-central1, dst.
const REGION = 'asia-southeast2';

setGlobalOptions({region: REGION, maxInstances: 5});

const SMTP_HOST = defineString('SMTP_HOST');
const SMTP_PORT = defineString('SMTP_PORT', {default: '587'});
const SMTP_USER = defineString('SMTP_USER');
const MAIL_FROM = defineString('MAIL_FROM', {default: ''});
const SMTP_PASS = defineSecret('SMTP_PASS');

admin.initializeApp();
const db = admin.firestore();

function createSendMail() {
  const port = Number(SMTP_PORT.value());

  const transporter = nodemailer.createTransport({
    host: SMTP_HOST.value(),
    port,
    secure: port === 465,
    auth: {user: SMTP_USER.value(), pass: SMTP_PASS.value()},
  });

  const from = MAIL_FROM.value() || SMTP_USER.value();

  return (message) => transporter.sendMail({from, ...message});
}

// Mengambil penerima email dari collection employees (field `email`),
// dengan cadangan email milik akun Firebase Auth.
// Karyawan bisa berhenti menerima email dengan field emailNotifications: false.
async function getRecipient(uid) {
  const snapshot = await db.collection('employees').doc(uid).get();
  let data = snapshot.exists ? snapshot.data() : null;

  // Cadangan: dokumen karyawan dengan ID bukan UID, dicari lewat email akun
  // (sama seperti EmployeeLookup di aplikasi; hanya untuk email terverifikasi).
  if (!data) {
    try {
      const authUser = await admin.auth().getUser(uid);
      if (authUser.email && authUser.emailVerified) {
        const found = await db
          .collection('employees')
          .where('email', '==', authUser.email)
          .limit(1)
          .get();
        if (!found.empty) data = found.docs[0].data();
      }
    } catch (error) {
      logger.warn(`Pencarian karyawan via email gagal untuk uid=${uid}`, error);
    }
  }

  if (!data) return null;
  if (data.isActive === false) return null;
  if (data.emailNotifications === false) return null;

  let email = typeof data.email === 'string' ? data.email.trim() : '';

  if (!email) {
    try {
      email = (await admin.auth().getUser(uid)).email || '';
    } catch (error) {
      logger.warn(`Tidak bisa membaca akun Auth untuk uid=${uid}`, error);
    }
  }

  return {email, name: data.name};
}

function buildDeps() {
  return {getRecipient, sendMail: createSendMail(), logger};
}

// Dipicu saat Check-In: dokumen attendances/{uid_yyyymmdd} dibuat.
exports.sendCheckInEmail = onDocumentCreated(
  {document: 'attendances/{attendanceId}', secrets: [SMTP_PASS]},
  async (event) => {
    const attendance = event.data && event.data.data();
    await handleCheckIn(attendance, buildDeps());
  },
);

// Dipicu saat Check-Out: field checkOutAt berubah dari null menjadi terisi.
exports.sendCheckOutEmail = onDocumentUpdated(
  {document: 'attendances/{attendanceId}', secrets: [SMTP_PASS]},
  async (event) => {
    if (!event.data) return;
    await handleAttendanceUpdate(
      event.data.before.data(),
      event.data.after.data(),
      buildDeps(),
    );
  },
);
