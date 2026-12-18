# AI in locale con Ollama

Le funzioni AI (per ora *esplodi concetti*) sono spente per tutti con la scritta "in arrivo".
Si accendono solo nella copia dell'app aperta da questo Mac, all'indirizzo `http://localhost`,
e lì possono usare i modelli di Ollama. Il testo della mappa resta sul computer.

## Avvio

Doppio clic su `avvia-locale.command`. In alternativa, nel Terminale, dalla cartella del progetto:

```
./avvia-locale.command
```

Lo script avvia Ollama, se non è già acceso, e apre <http://localhost:8642>. Per chiudere l'app
premi **Ctrl+C** nel Terminale. Ollama resta acceso: per spegnerlo usa `pkill ollama`.

La prima volta macOS può bloccare lo script perché scaricato da internet. In quel caso fai clic
destro → **Apri**.

## Prima configurazione

1. Premi **E** per aprire il pannello AI.
2. Nella sezione **Ollama**, scegli il modello. L'elenco si riempie da solo con i modelli
   scaricati; se è vuoto, premi **cerca modelli**.
3. Premi **salva**.

Le chiavi di Gemini e OpenRouter sono facoltative. Se le inserisci, fanno da riserva quando
Ollama non risponde.

## Quale modello

| modello | su un M3 con 16 GB |
|---|---|
| `gemma3:4b` | **consigliato**: da 1 a 3 minuti per una richiesta |
| `gemma3:12b` | troppo lento: oltre 5 minuti, la richiesta viene interrotta |
| `qwen2.5vl:7b` | non provato |

Per scaricare un altro modello: `ollama pull <nome>`. Poi premi **cerca modelli**. Prova un
modello piccolo con almeno 4B di parametri: per esempio `qwen3:4b`, oppure `llama3.2:3b`, più
veloce ma meno preciso.

## Da sapere

- **Le mappe locali sono separate da quelle del sito.** Il browser tiene le mappe per indirizzo:
  quelle create su `localhost` non compaiono su `bileragger.github.io`, e viceversa. Le mappe nel
  cloud sono visibili da entrambi dopo l'accesso con la tua email.
- **Si accende solo su localhost.** Con un altro indirizzo, anche se di questo Mac, le funzioni AI
  restano "in arrivo".
- **"Ollama rifiuta questa pagina".** Succede se apri l'app da un indirizzo diverso da `localhost`
  o `127.0.0.1`. Ollama accetta solo pagine locali, a meno che non imposti `OLLAMA_ORIGINS`.
