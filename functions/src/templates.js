'use strict';

// Zona waktu aplikasi: WIB (UTC+7, tanpa DST). Sama dengan tampilan "WIB" di app.
const WIB_OFFSET_MS = 7 * 60 * 60 * 1000;

// Jam masuk kantor 08:00. Aturan terlambat sama dengan home_page.dart:
// terlambat jika check-in lewat dari 08:00 (menit >= 1).
const WORK_START_MINUTES = 8 * 60;

const MONTHS = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];
const DAYS = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];

const NAVY = '#173A7E';
const MUTED = '#34497A';
const LINE = '#C3D6F5';
const GREEN = '#0E8A63';
const ORANGE = '#F7930F';

function toWib(date) {
  return new Date(date.getTime() + WIB_OFFSET_MS);
}

function pad(n) {
  return String(n).padStart(2, '0');
}

function formatTime(date) {
  const d = toWib(date);
  return `${pad(d.getUTCHours())}:${pad(d.getUTCMinutes())} WIB`;
}

function formatDate(date) {
  const d = toWib(date);
  return `${DAYS[d.getUTCDay()]}, ${d.getUTCDate()} ${MONTHS[d.getUTCMonth()]} ${d.getUTCFullYear()}`;
}

function minutesLate(checkInAt) {
  const d = toWib(checkInAt);
  const minutes = d.getUTCHours() * 60 + d.getUTCMinutes();
  return Math.max(0, minutes - WORK_START_MINUTES);
}

function formatDuration(from, to) {
  const totalMinutes = Math.max(0, Math.floor((to.getTime() - from.getTime()) / 60000));
  const hours = Math.floor(totalMinutes / 60);
  const minutes = totalMinutes % 60;

  if (hours === 0) return `${minutes} menit`;
  if (minutes === 0) return `${hours} jam`;
  return `${hours} jam ${minutes} menit`;
}

function escapeHtml(value) {
  return String(value)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');
}

function layout({title, intro, rows, statusLabel, statusColor, footer}) {
  const rowsHtml = rows
    .map(
      ([label, value]) => `
        <tr>
          <td style="padding:8px 0;color:${MUTED};font-size:13px;">${escapeHtml(label)}</td>
          <td style="padding:8px 0;color:#14285A;font-size:13px;font-weight:700;text-align:right;">${escapeHtml(value)}</td>
        </tr>`,
    )
    .join('');

  return `<!doctype html>
<html lang="id">
  <body style="margin:0;padding:24px;background:#EEF4FF;font-family:Arial,Helvetica,sans-serif;">
    <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="max-width:480px;margin:0 auto;background:#ffffff;border:1px solid ${LINE};border-radius:12px;">
      <tr>
        <td style="background:${NAVY};color:#ffffff;padding:18px 24px;border-radius:12px 12px 0 0;font-size:16px;font-weight:700;">
          PresenTech
        </td>
      </tr>
      <tr>
        <td style="padding:24px;">
          <h1 style="margin:0 0 8px;font-size:18px;color:${NAVY};">${escapeHtml(title)}</h1>
          <p style="margin:0 0 16px;font-size:13px;line-height:1.5;color:${MUTED};">${intro}</p>
          <span style="display:inline-block;padding:4px 10px;border-radius:999px;background:${statusColor};color:#ffffff;font-size:11px;font-weight:700;">${escapeHtml(statusLabel)}</span>
          <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="margin-top:12px;border-top:1px solid ${LINE};">
            ${rowsHtml}
          </table>
        </td>
      </tr>
      <tr>
        <td style="padding:14px 24px;border-top:1px solid ${LINE};font-size:11px;line-height:1.5;color:#7A8AAE;">
          ${footer}
        </td>
      </tr>
    </table>
  </body>
</html>`;
}

const FOOTER_TEXT =
  'Email ini dikirim otomatis oleh PresenTech. Jika data presensi di atas tidak sesuai, hubungi administrator HR.';

function checkInEmail({name, checkInAt}) {
  const late = minutesLate(checkInAt);
  const isLate = late > 0;
  const status = isLate ? `Terlambat ${late} menit` : 'Tepat waktu';
  const date = formatDate(checkInAt);
  const time = formatTime(checkInAt);

  const subject = isLate
    ? `Check-In tercatat (terlambat ${late} menit) • ${date}`
    : `Check-In berhasil • ${date}`;

  const text = [
    `Halo ${name},`,
    '',
    `Check-In kamu tercatat pada ${date}, pukul ${time}.`,
    `Status: ${status} (batas masuk 08:00 WIB).`,
    '',
    FOOTER_TEXT,
  ].join('\n');

  const html = layout({
    title: 'Check-In berhasil',
    intro: `Halo <strong>${escapeHtml(name)}</strong>, presensi masuk kamu sudah tercatat.`,
    statusLabel: status,
    statusColor: isLate ? ORANGE : GREEN,
    rows: [
      ['Tanggal', date],
      ['Jam masuk', time],
      ['Batas masuk', '08:00 WIB'],
    ],
    footer: FOOTER_TEXT,
  });

  return {subject, text, html};
}

function checkOutEmail({name, checkInAt, checkOutAt}) {
  const date = formatDate(checkOutAt);
  const duration = checkInAt ? formatDuration(checkInAt, checkOutAt) : null;

  const subject = `Check-Out berhasil • ${date}`;

  const textLines = [
    `Halo ${name},`,
    '',
    `Check-Out kamu tercatat pada ${date}, pukul ${formatTime(checkOutAt)}.`,
  ];
  if (checkInAt) textLines.push(`Jam masuk: ${formatTime(checkInAt)}`);
  if (duration) textLines.push(`Durasi kerja: ${duration}`);
  textLines.push('', FOOTER_TEXT);

  const rows = [['Tanggal', date]];
  if (checkInAt) rows.push(['Jam masuk', formatTime(checkInAt)]);
  rows.push(['Jam pulang', formatTime(checkOutAt)]);
  if (duration) rows.push(['Durasi kerja', duration]);

  const html = layout({
    title: 'Check-Out berhasil',
    intro: `Halo <strong>${escapeHtml(name)}</strong>, presensi pulang kamu sudah tercatat. Terima kasih untuk hari ini!`,
    statusLabel: 'Presensi selesai',
    statusColor: GREEN,
    rows,
    footer: FOOTER_TEXT,
  });

  return {subject, text: textLines.join('\n'), html};
}

module.exports = {
  WORK_START_MINUTES,
  formatTime,
  formatDate,
  formatDuration,
  minutesLate,
  escapeHtml,
  checkInEmail,
  checkOutEmail,
};
