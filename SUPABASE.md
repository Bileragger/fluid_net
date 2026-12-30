# Mappe condivise: configurazione

Senza configurazione FluidNet funziona come prima, solo in locale.
Con un progetto Supabase gratuito si aggiungono:

- accesso con un codice ricevuto via email;
- mappe nel cloud;
- inviti per email, con permesso di modifica o di sola lettura;
- modifica insieme in tempo reale.

Servono circa 15 minuti.

## 1. Progetto Supabase

1. Crea un account su <https://supabase.com> e un nuovo progetto (piano Free).
   Il nome è libero. La password del database non ti servirà per l'app.
2. Apri **SQL Editor → New query**, incolla tutto il contenuto di
   [`supabase/schema.sql`](supabase/schema.sql) e premi **Run**.
   Lo script crea le tabelle, le regole di accesso, l'archivio delle immagini e i permessi dei
   canali in tempo reale. Puoi rieseguirlo senza problemi.

## 2. Email con il codice

**Perché serve.** Per accedere, FluidNet chiede un indirizzo email, Supabase manda un'email e
l'utente digita nell'app il **codice di 6 cifre** che trova dentro.
Di serie, però, le email di Supabase contengono solo un *link* da cliccare, senza codice.
Il link non va bene per FluidNet: dall'app Mac non riporterebbe dentro l'app.
Bisogna quindi aggiungere il codice al testo delle email.

**Quali email.** Supabase usa due modelli diversi:

- **Confirm signup**: la prima volta che un indirizzo accede (registrazione);
- **Magic Link**: tutte le volte successive.

Vanno modificati entrambi, altrimenti il primo accesso o i successivi arrivano senza codice.

**Come.**

1. Nella dashboard del progetto vai su **Authentication → Emails** (a seconda della versione la voce
   può chiamarsi *Email Templates*).
2. Apri il modello **Confirm signup**. Nel campo **Message body** (HTML) sostituisci tutto con:

   ```html
   <h2>Il tuo codice per FluidNet</h2>
   <p>Inserisci questo codice nell'app:</p>
   <p style="font-size:24px;letter-spacing:4px"><b>{{ .Token }}</b></p>
   <p>Se non hai chiesto tu di accedere, ignora questa email.</p>
   ```

   Puoi cambiare anche l'oggetto (*Subject*), per esempio `Il tuo codice FluidNet`.
   Premi **Save**.
3. Ripeti lo stesso per il modello **Magic Link**.

`{{ .Token }}` è un segnaposto: al momento dell'invio Supabase lo sostituisce con il codice.
Va scritto esattamente così, con le doppie graffe e il punto.

**Da sapere:** il codice scade dopo un'ora e se ne può chiedere uno nuovo ogni 60 secondi.

## 3. Server di posta (SMTP)

**Perché serve.** Supabase include un servizio di email pensato solo per le prove, con due limiti:

- consegna **solo agli indirizzi dei membri del team** del progetto Supabase (in pratica a te).
  Chiunque altro riceve l'errore *Email address not authorized* e non può accedere;
- invia **pochissime email all'ora**.

Per far entrare le persone che inviti bisogna fargli usare un servizio di posta esterno (SMTP),
che spedisce le email al posto suo. Tutte le opzioni qui sotto sono gratuite.

**Quale scegliere.**

| Hai… | Usa | Note |
|---|---|---|
| un account Gmail | **Gmail** | la più semplice; fino a circa 500 email al giorno |
| nessuna casella adatta | **[Brevo](https://www.brevo.com)** | 300 email al giorno; basta verificare un indirizzo mittente |
| un dominio tuo (es. `tuonome.it`) | **[Resend](https://resend.com)** | senza dominio verificato spedisce solo a te stesso |

**Con Gmail.**

1. Sul tuo account Google attiva la **verifica in due passaggi**
   (<https://myaccount.google.com/security>). Senza, le password per le app non sono disponibili.
2. Vai su <https://myaccount.google.com/apppasswords>, crea una password per le app chiamata
   `Supabase` e copia le 16 lettere che compaiono. Servono solo a questo; non è la password di Gmail.
3. In Supabase vai su **Authentication → Emails → SMTP Settings**
   (o **Project Settings → Authentication → SMTP**), attiva **Enable custom SMTP** e compila:

   | campo | valore |
   |---|---|
   | Sender email | il tuo indirizzo Gmail |
   | Sender name | `FluidNet` |
   | Host | `smtp.gmail.com` |
   | Port | `465` |
   | Username | il tuo indirizzo Gmail |
   | Password | le 16 lettere della password per le app, senza spazi |

4. Premi **Save**.

**Con Brevo.** Registrati, verifica un indirizzo mittente in **Senders & IP → Senders**, poi in
**SMTP & API → SMTP** prendi host (`smtp-relay.brevo.com`), porta (`587`), login e chiave SMTP.
Inseriscili negli stessi campi di Supabase.

**Dopo aver configurato l'SMTP.** Il limite sale a 30 email all'ora. Si può alzare in
**Authentication → Rate Limits**, ma per un gruppo piccolo basta.

**Prova.** Apri l'app, premi **C**, inserisci un indirizzo *diverso* dal tuo (per esempio quello di
un amico) e verifica che l'email con il codice arrivi. Se non arriva, controlla anche lo spam e le
impostazioni SMTP: un carattere sbagliato nella password basta a bloccare tutto.

## 4. Collegare l'app

In **Project Settings → API Keys** copia:

- **Project URL** (`https://xxxx.supabase.co`), anche da **Project Settings → Data API**;
- la chiave **anon** (o **publishable**).

Incollali in `index.html`, nel blocco `CLOUD_CONFIG`:

```js
const CLOUD_CONFIG = {
  url: 'https://xxxx.supabase.co',
  key: 'eyJ...',
};
```

La chiave anon può stare nel codice pubblico: chi può leggere o modificare cosa lo decidono le
regole create dallo script SQL, non la chiave. **Non usare mai** la chiave `service_role` o `secret`.

## 5. Pubblicare su GitHub Pages (gratis)

Il repository git locale è già pronto, con un primo commit.

1. Su github.com premi **New repository**. Dai un nome (per esempio `fluid_net`), lascialo
   **vuoto**: niente README, niente .gitignore, niente licenza. Con un account gratuito
   Pages funziona solo se il repository è **pubblico**. Non c'è niente di segreto dentro:
   la chiave publishable è pubblica per natura.
2. Nel Terminale, nella cartella del progetto:
   ```
   git remote add origin https://github.com/<utente>/fluid_net.git
   git push -u origin main
   ```
   La prima volta GitHub chiede di accedere: segui la finestra che si apre, oppure usa un
   *personal access token* come password.
3. Nel repository vai su **Settings → Pages → Build and deployment → Deploy from a branch**,
   scegli `main` e `/ (root)`, poi **Save**.
4. Dopo un paio di minuti l'app è su `https://<utente>.github.io/fluid_net/`.
5. In Supabase, **Authentication → URL Configuration**, metti quell'indirizzo come **Site URL**
   (non serve per il codice, ma evita link sbagliati nelle email di Supabase).
6. Metti lo stesso indirizzo in `CLOUD_CONFIG.appUrl` dentro `index.html`, poi
   `git commit -am "indirizzo dell'app"` e `git push`. Così il link compare anche nelle
   email d'invito mandate dall'app per Mac.

### Le email d'invito

Quando premi **invita**, l'app chiede a Supabase di spedire l'email d'invito (sezione 6).
Finché la sezione 6 non è fatta, l'app apre invece il tuo programma di posta con un
messaggio già scritto: link dell'app, indirizzo con cui accedere e istruzioni; devi solo
premere **Invia**. Accanto a ogni persona nell'elenco c'è la busta per rimandare l'invito.

L'app Mac (`macos/build.sh`) usa lo stesso `index.html`: ricompilala dopo aver inserito
`CLOUD_CONFIG` e anche lei potrà accedere alle mappe condivise.

## 6. Inviti automatici (facoltativo)

Con questa parte, chi inviti riceve l'email subito, senza passare dal tuo programma di posta.
L'invio lo fa una piccola funzione su Supabase (`supabase/functions/invite/index.ts`) usando
lo stesso server di posta della sezione 3. Serve averla completata.

1. **Aggiorna il database.** Riesegui `supabase/schema.sql` nel **SQL Editor**: aggiunge il
   controllo degli inviti (`claim_invite`) e il registro che ne limita la frequenza.
2. **Crea la funzione.** In Supabase vai su **Edge Functions → Deploy a new function →
   Via Editor**. Chiamala esattamente `invite`, cancella il codice di esempio, incolla tutto il
   contenuto di `supabase/functions/invite/index.ts` e premi **Deploy function**.
3. **Disattiva il controllo JWT di Supabase.** Nella pagina della funzione, in **Details** (o
   **Settings**), spegni **Verify JWT** (o **Enforce JWT verification**) e salva. La funzione
   controlla da sola chi la chiama; con il controllo acceso le nuove chiavi *publishable* possono
   venire rifiutate.
4. **Inserisci i dati del server di posta.** In **Edge Functions → Secrets** aggiungi:

   | nome | valore |
   |---|---|
   | `SMTP_HOST` | lo stesso della sezione 3 (es. `smtp.gmail.com`) |
   | `SMTP_PORT` | `465` (la porta 587 non è utilizzabile dalle funzioni Supabase) |
   | `SMTP_USER` | lo stesso username della sezione 3 |
   | `SMTP_PASS` | la stessa password (per Gmail: la password per le app) |
   | `SMTP_FROM` | facoltativo: l'indirizzo mittente, se diverso da `SMTP_USER` (con Brevo serve: il mittente verificato) |
   | `APP_URL` | `https://bileragger.github.io/fluid_net/` |

5. **Prova.** Ricarica l'app, apri una mappa nel cloud, premi **C** e invita un indirizzo tuo
   diverso. Deve comparire *invito inviato a …* e l'email deve arrivare (controlla lo spam).
   Se invece si apre il programma di posta, la funzione non risponde: in **Edge Functions →
   invite → Logs** trovi il motivo.

**Come funziona.** L'email parte a nome di **FluidNet** dal tuo indirizzo; se chi la riceve
risponde, la risposta va a chi ha invitato. Il database controlla ogni invito: solo il
proprietario della mappa può farlo, solo verso indirizzi già aggiunti alla condivisione, non più
di uno ogni 2 minuti per la stessa persona e non più di 30 all'ora. La funzione agisce con i
permessi di chi invita: non serve, e non va mai inserita, la chiave `service_role`.

## Come si usa

- **A** (o l'icona della persona in alto) apre il pannello **account**. Inserisci la tua email,
  poi il codice che ti arriva. Dopo l'accesso, al posto dell'icona compare l'iniziale della tua
  email; il pannello mostra con quale indirizzo sei entrato.
- Dal pannello account puoi salvare nel cloud la mappa aperta o tutte le mappe locali. Nell'elenco
  (**M**) ogni mappa locale ha anche il pulsante con la nuvola. Le mappe nel cloud si salvano da
  sole e le ritrovi su ogni dispositivo in cui accedi con la stessa email.
- **C** apre il pannello **condivisione**. Su una mappa nel cloud invita le persone per email
  scegliendo *può modificare* o *può solo vedere*.
- Chi inviti apre il link dell'app, accede con la propria email e trova la mappa nell'elenco (**M**).
- Nel pannello vedi chi è online. Il numero sul pulsante di condivisione indica quante altre persone
  stanno guardando la mappa.
- Quando esci dall'account, le copie delle mappe nel cloud (tue e condivise) vengono tolte dal
  dispositivo, ma restano nel cloud. Le mappe locali restano.

## Limiti di questa versione

- **Modifiche contemporanee.** Se due persone modificano lo stesso testo nello stesso istante,
  vince l'ultima e le copie possono differire finché qualcuno non riapre la mappa.
  Si risolverà con un CRDT (Yjs).
- **Trascinamento.** Gli altri vedono lo spostamento di un concetto quando lo rilasci, non durante.
- **Rimangono su ogni dispositivo:** cronologia delle versioni, chiave Gemini e suggerimenti AI.
- **Immagini.** Quelle tolte da una mappa condivisa restano nell'archivio finché la mappa non viene
  eliminata.
- **Progetti inattivi.** Supabase mette in pausa i progetti gratuiti dopo una settimana senza attività;
  si riattivano dalla dashboard.
