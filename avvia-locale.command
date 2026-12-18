#!/bin/sh
# FluidNet sul tuo Mac, con le funzioni AI che usano Ollama.
# Doppio clic nel Finder, oppure ./avvia-locale.command nel Terminale. Ctrl+C per chiudere.
# Le funzioni AI si accendono solo con l'app aperta da http://localhost.
cd "$(dirname "$0")" || exit 1
PORT=${PORT:-8642}

if ! curl -s -m 2 http://localhost:11434/api/tags >/dev/null 2>&1; then
  if command -v ollama >/dev/null 2>&1; then
    echo "avvio Ollama…"
    ollama serve >/tmp/fluidnet-ollama.log 2>&1 &
    sleep 2
  else
    echo "Ollama non è installato: le funzioni AI non avranno un modello locale."
  fi
fi

echo "FluidNet: http://localhost:$PORT"
(sleep 1; open "http://localhost:$PORT/") &
exec python3 -m http.server "$PORT" --bind 127.0.0.1
