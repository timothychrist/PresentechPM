'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');

const t = require('../src/templates');
const {handleCheckIn, handleAttendanceUpdate} = require('../src/handlers');

// 2026-12-09 00:52 UTC = 07:52 WIB
const onTime = new Date('2026-12-09T00:52:00Z');
// 08:00:30 WIB -> belum dianggap terlambat (sama dengan aturan di app)
const exactlyEight = new Date('2026-12-09T01:00:30Z');
// 08:25 WIB
const late = new Date('2026-12-09T01:25:00Z');
// 17:10 WIB
const out = new Date('2026-12-09T10:10:00Z');

test('format WIB', () => {
  assert.equal(t.formatTime(onTime), '07:52 WIB');
  assert.equal(t.formatDate(onTime), 'Rabu, 9 Desember 2026');
});

test('hari berganti mengikuti WIB, bukan UTC', () => {
  // 23:30 UTC tanggal 9 = 06:30 WIB tanggal 10
  assert.equal(t.formatDate(new Date('2026-12-09T23:30:00Z')), 'Kamis, 10 Desember 2026');
});

test('minutesLate', () => {
  assert.equal(t.minutesLate(onTime), 0);
  assert.equal(t.minutesLate(exactlyEight), 0);
  assert.equal(t.minutesLate(late), 25);
});

test('formatDuration', () => {
  assert.equal(t.formatDuration(onTime, out), '9 jam 18 menit');
  assert.equal(t.formatDuration(onTime, new Date(onTime.getTime() + 3 * 3600000)), '3 jam');
  assert.equal(t.formatDuration(onTime, new Date(onTime.getTime() + 20 * 60000)), '20 menit');
  assert.equal(t.formatDuration(out, onTime), '0 menit');
});

test('email check-in tepat waktu vs terlambat', () => {
  const ok = t.checkInEmail({name: 'Budi', checkInAt: onTime});
  assert.match(ok.subject, /Check-In berhasil/);
  assert.match(ok.text, /Tepat waktu/);

  const lt = t.checkInEmail({name: 'Budi', checkInAt: late});
  assert.match(lt.subject, /terlambat 25 menit/);
  assert.match(lt.html, /Terlambat 25 menit/);
});

test('nama di-escape pada HTML', () => {
  const m = t.checkInEmail({name: '<script>alert(1)</script>', checkInAt: onTime});
  assert.ok(!m.html.includes('<script>'));
  assert.ok(m.html.includes('&lt;script&gt;'));
});

test('email check-out memuat durasi', () => {
  const m = t.checkOutEmail({name: 'Budi', checkInAt: onTime, checkOutAt: out});
  assert.match(m.text, /Durasi kerja: 9 jam 18 menit/);
  assert.match(m.html, /17:10 WIB/);
});

function makeDeps(recipient) {
  const sent = [];
  const logs = {info: [], warn: [], error: []};
  return {
    sent,
    logs,
    getRecipient: async () => recipient,
    sendMail: async (m) => sent.push(m),
    logger: {
      info: (...a) => logs.info.push(a),
      warn: (...a) => logs.warn.push(a),
      error: (...a) => logs.error.push(a),
    },
  };
}

const ts = (d) => ({toDate: () => d}); // meniru Firestore Timestamp

test('handleCheckIn mengirim email ke penerima', async () => {
  const deps = makeDeps({email: 'budi@example.com', name: 'Budi S.'});
  const ok = await handleCheckIn({uid: 'u1', name: 'Budi', checkInAt: ts(late)}, deps);
  assert.equal(ok, true);
  assert.equal(deps.sent.length, 1);
  assert.equal(deps.sent[0].to, 'budi@example.com');
  assert.match(deps.sent[0].text, /Halo Budi S\./);
});

test('handleCheckIn dilewati jika opt-out / tanpa email / tanpa uid', async () => {
  const d1 = makeDeps(null);
  assert.equal(await handleCheckIn({uid: 'u1', checkInAt: ts(onTime)}, d1), false);
  const d2 = makeDeps({email: ''});
  assert.equal(await handleCheckIn({uid: 'u1', checkInAt: ts(onTime)}, d2), false);
  const d3 = makeDeps({email: 'a@b.c'});
  assert.equal(await handleCheckIn({checkInAt: ts(onTime)}, d3), false);
  assert.equal(d1.sent.length + d2.sent.length + d3.sent.length, 0);
});

test('kegagalan SMTP tidak di-throw', async () => {
  const deps = makeDeps({email: 'a@b.c'});
  deps.sendMail = async () => {
    throw new Error('SMTP down');
  };
  const ok = await handleCheckIn({uid: 'u1', checkInAt: ts(onTime)}, deps);
  assert.equal(ok, false);
  assert.equal(deps.logs.error.length, 1);
});

test('handleAttendanceUpdate hanya kirim saat checkOutAt baru terisi', async () => {
  const deps = makeDeps({email: 'a@b.c', name: 'Budi'});

  // update lain (mis. updatedAt) -> tidak kirim
  assert.equal(
    await handleAttendanceUpdate(
      {uid: 'u1', checkInAt: ts(onTime), checkOutAt: null},
      {uid: 'u1', checkInAt: ts(onTime), checkOutAt: null},
      deps,
    ),
    false,
  );

  // check-out -> kirim
  assert.equal(
    await handleAttendanceUpdate(
      {uid: 'u1', checkInAt: ts(onTime), checkOutAt: null},
      {uid: 'u1', checkInAt: ts(onTime), checkOutAt: ts(out)},
      deps,
    ),
    true,
  );

  // sudah check-out lalu ada update lagi -> tidak kirim ulang
  assert.equal(
    await handleAttendanceUpdate(
      {uid: 'u1', checkInAt: ts(onTime), checkOutAt: ts(out)},
      {uid: 'u1', checkInAt: ts(onTime), checkOutAt: ts(out)},
      deps,
    ),
    false,
  );

  assert.equal(deps.sent.length, 1);
  assert.match(deps.sent[0].subject, /Check-Out berhasil/);
});
