// FluidNet: email d'invito automatica quando si condivide una mappa.
// Funzione Supabase (Edge Function) chiamata dall'app subito dopo aver aggiunto un indirizzo.
// Istruzioni per installarla: SUPABASE.md, sezione "Inviti automatici".
//
// Controlli fatti dal database (funzione claim_invite in schema.sql), con l'utente che chiama:
// - solo il proprietario della mappa può invitare, e solo indirizzi già aggiunti alla condivisione;
// - stessa persona e stessa mappa: al massimo un'email ogni 2 minuti;
// - al massimo 30 inviti all'ora per chi invita.
// La funzione non usa la chiave service_role: agisce con i permessi di chi invita.
//
// Segreti da impostare (Edge Functions → Secrets):
//   SMTP_HOST, SMTP_PORT (465), SMTP_USER, SMTP_PASS, SMTP_FROM (facoltativo), APP_URL

import { createClient } from 'npm:@supabase/supabase-js@2';
import nodemailer from 'npm:nodemailer@6';

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};
const reply = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { ...CORS, 'Content-Type': 'application/json' } });

const env = (k: string) => Deno.env.get(k) ?? '';
const html = (s: string) => s.replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]!));

Deno.serve(async req => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: CORS });
  if (req.method !== 'POST') return reply(405, { error: 'metodo non ammesso' });

  const auth = req.headers.get('Authorization') ?? '';
  const key = env('SUPABASE_ANON_KEY') || req.headers.get('apikey') || '';
  if (!auth.startsWith('Bearer ') || !key) return reply(401, { error: 'accesso richiesto' });
  if (!env('SMTP_HOST') || !env('SMTP_USER') || !env('SMTP_PASS')) return reply(503, { error: 'posta non configurata sul server' });

  let body: { map_id?: string; email?: string; title?: string };
  try { body = await req.json(); } catch { return reply(400, { error: 'richiesta non valida' }); }
  const mapId = String(body.map_id ?? ''), email = String(body.email ?? '').trim().toLowerCase();
  if (!mapId || !email.includes('@')) return reply(400, { error: 'richiesta non valida' });

  // tutto con i permessi di chi chiama: il database decide se l'invito è ammesso
  const sb = createClient(env('SUPABASE_URL'), key, {
    global: { headers: { Authorization: auth } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: who, error: authErr } = await sb.auth.getUser(auth.slice(7));
  if (authErr || !who?.user) return reply(401, { error: 'accesso scaduto: accedi di nuovo' });

  const { data, error } = await sb.rpc('claim_invite', { mid: mapId, em: email });
  if (error) {
    const m = error.message || '';
    if (m.includes('troppo presto')) return reply(429, { error: 'invito già inviato da poco: riprova tra qualche minuto' });
    if (m.includes('troppi inviti')) return reply(429, { error: 'troppi inviti in poco tempo: riprova più tardi' });
    if (m.includes('non ammesso')) return reply(403, { error: 'puoi invitare solo sulle tue mappe' });
    return reply(500, { error: 'invito non registrato' });
  }
  const row = Array.isArray(data) ? data[0] : data;
  // nome salvato sul server; se manca, il titolo che l'app mostra a chi invita (il primo concetto)
  const mapName = (row?.map_name !== 'senza titolo' && row?.map_name) || String(body.title ?? '').slice(0, 120) || 'senza titolo';
  const inviter = row?.inviter || who.user.email || 'qualcuno';
  const viewer = row?.role === 'viewer';
  const appUrl = env('APP_URL') || 'https://bileragger.github.io/fluid_net/';

  const what = viewer ? 'vedere' : 'modificare insieme';
  const text = [
    'Ciao,',
    '',
    `${inviter} ti ha invitato a ${what} la mappa "${mapName}" su FluidNet.`,
    '',
    'Per aprirla:',
    `1. vai su ${appUrl}`,
    `2. premi il pulsante di condivisione in alto (o il tasto C) e accedi con questo indirizzo: ${email}`,
    '3. inserisci il codice che ti arriva per email: la mappa comparirà nel tuo elenco.',
    '',
    'FluidNet è in beta sperimentale.',
  ].join('\n');
  const page = `<div style="font-family:system-ui,-apple-system,Segoe UI,sans-serif;font-size:15px;line-height:1.6;color:#111;max-width:520px">
<p>Ciao,</p>
<p><b>${html(inviter)}</b> ti ha invitato a ${what} la mappa <b>“${html(mapName)}”</b> su FluidNet.</p>
<p><a href="${html(appUrl)}" style="display:inline-block;padding:10px 18px;background:#111;color:#fff;text-decoration:none;border-radius:6px">apri FluidNet</a></p>
<ol style="padding-left:20px">
<li>premi il pulsante di condivisione in alto (o il tasto C)</li>
<li>accedi con questo indirizzo: <b>${html(email)}</b></li>
<li>inserisci il codice che ti arriva per email: la mappa comparirà nel tuo elenco</li>
</ol>
<p style="color:#777;font-size:13px">FluidNet è in beta sperimentale.</p>
</div>`;

  try {
    const port = Number(env('SMTP_PORT') || 465);
    const mail = nodemailer.createTransport({
      host: env('SMTP_HOST'), port, secure: port === 465,
      auth: { user: env('SMTP_USER'), pass: env('SMTP_PASS') },
    });
    await mail.sendMail({
      from: { name: 'FluidNet', address: env('SMTP_FROM') || env('SMTP_USER') },
      to: email,
      replyTo: inviter.includes('@') ? inviter : undefined,
      subject: `${inviter} ti ha condiviso una mappa su FluidNet`,
      text, html: page,
    });
  } catch (e) {
    console.error('invio non riuscito', e);
    return reply(502, { error: 'il server di posta non ha accettato l\'email' });
  }
  return reply(200, { ok: true });
});
