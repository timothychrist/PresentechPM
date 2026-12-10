'use strict';

const {checkInEmail, checkOutEmail} = require('./templates');

/**
 * deps:
 *  - getRecipient(uid) -> Promise<{email, name} | null>
 *      null = jangan kirim (tidak ada email, akun nonaktif, atau opt-out)
 *  - sendMail({to, subject, text, html}) -> Promise
 *  - logger: {info, warn, error}
 */

function toDate(value) {
  if (!value) return null;
  if (typeof value.toDate === 'function') return value.toDate();
  const d = new Date(value);
  return Number.isNaN(d.getTime()) ? null : d;
}

async function deliver(kind, attendance, deps, buildMessage) {
  const {logger} = deps;

  try {
    if (!attendance || !attendance.uid) {
      logger.warn(`[${kind}] dokumen presensi tanpa uid, dilewati.`);
      return false;
    }

    const recipient = await deps.getRecipient(attendance.uid);
    if (!recipient || !recipient.email) {
      logger.info(`[${kind}] tidak ada penerima untuk uid=${attendance.uid}, dilewati.`);
      return false;
    }

    const name = recipient.name || attendance.name || 'Karyawan';
    const message = buildMessage(name);

    await deps.sendMail({to: recipient.email, ...message});
    logger.info(`[${kind}] email terkirim untuk uid=${attendance.uid}.`);
    return true;
  } catch (error) {
    // Jangan di-throw: kegagalan email tidak boleh memicu retry berulang
    // dan tidak boleh mempengaruhi data presensi.
    logger.error(`[${kind}] gagal mengirim email untuk uid=${attendance && attendance.uid}`, error);
    return false;
  }
}

async function handleCheckIn(attendance, deps) {
  const checkInAt = toDate(attendance && attendance.checkInAt);
  if (!checkInAt) return false;

  return deliver('check-in', attendance, deps, (name) =>
    checkInEmail({name, checkInAt}),
  );
}

async function handleAttendanceUpdate(before, after, deps) {
  const justCheckedOut = before && !before.checkOutAt && after && after.checkOutAt;
  if (!justCheckedOut) return false;

  const checkOutAt = toDate(after.checkOutAt);
  if (!checkOutAt) return false;

  const checkInAt = toDate(after.checkInAt);

  return deliver('check-out', after, deps, (name) =>
    checkOutEmail({name, checkInAt, checkOutAt}),
  );
}

module.exports = {handleCheckIn, handleAttendanceUpdate, toDate};
