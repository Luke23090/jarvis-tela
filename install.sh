#!/usr/bin/env bash
# Instalador do J.A.R.V.I.S. Tela para Termux (Android ARM64, sem root).
# Uso: curl -fsSL https://raw.githubusercontent.com/Luke23090/jarvis-tela/main/install.sh | bash
set -euo pipefail

REPO_RAW="${JARVIS_RAW_BASE:-https://raw.githubusercontent.com/Luke23090/jarvis-tela/main}"
SHARE_DIR="$HOME/.local/share/jarvis-tela"
BIN_DIR="${PREFIX:-/usr}/bin"
BIN="$BIN_DIR/jarvis"

say() { printf '%s\n' "$*"; }
fail() { printf 'ERRO: %s\n' "$*" >&2; exit 1; }

say ""
say "J.A.R.V.I.S. — instalando o controle remoto do celular"
say "Aparelho: Termux / Android ARM64, sem root"
say ""

command -v pkg >/dev/null 2>&1 || fail "Este instalador foi feito para o Termux. Abra o Termux e rode o comando de novo."
command -v curl >/dev/null 2>&1 || fail "curl não encontrado. Rode: pkg install curl"

# ---------------------------------------------------------------------------
# 1. Pacotes
# ---------------------------------------------------------------------------
say "[1/4] Instalando pacotes: Python, Pillow, ADB, cloudflared e QR..."
# </dev/null evita que o pkg leia o próprio script quando ele vem de 'curl | bash'.
if ! pkg install -y python python-pillow android-tools cloudflared libqrencode termux-tools </dev/null; then
  say "Aviso: a instalação completa falhou em algum pacote opcional. Tentando o essencial..."
  pkg install -y python python-pillow android-tools </dev/null \
    || pkg install -y python android-tools </dev/null \
    || fail "Não foi possível instalar Python e ADB. Rode 'pkg update' e depois 'pkg install python python-pillow android-tools cloudflared'."
fi

command -v python >/dev/null 2>&1 || fail "Python não encontrado depois da instalação. Rode: pkg install python"

# cloudflared: usa o pacote do Termux; se faltar, baixa o binário ARM64 oficial.
if ! command -v cloudflared >/dev/null 2>&1; then
  say "cloudflared do Termux indisponível. Baixando o binário ARM64 oficial..."
  mkdir -p "$HOME/.local/bin"
  cf_tmp="$(mktemp)"
  if curl -fL --retry 2 --connect-timeout 20 --max-time 240 \
      "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm64" -o "$cf_tmp"; then
    chmod 700 "$cf_tmp"
    mv "$cf_tmp" "$HOME/.local/bin/cloudflared"
    say "cloudflared instalado em ~/.local/bin/cloudflared"
  else
    rm -f "$cf_tmp"
    say "Aviso: não foi possível baixar o cloudflared. O painel local ainda funciona."
    say "       Para o link público, rode depois: pkg install cloudflared"
  fi
fi

if command -v qrencode >/dev/null 2>&1; then
  say "QR no terminal: disponível."
else
  say "Aviso: QR no terminal indisponível (pacote libqrencode). O link será mostrado normalmente."
fi

if python -c "import PIL" >/dev/null 2>&1; then
  say "Pillow: disponível (quadros em JPEG)."
else
  say "Aviso: Pillow indisponível; os quadros vão em PNG, mais pesados. Rode: pkg install python-pillow"
fi

# ---------------------------------------------------------------------------
# 2. Servidor e comando jarvis
# ---------------------------------------------------------------------------
say ""
say "[2/4] Instalando o comando 'jarvis'..."
mkdir -p "$SHARE_DIR" "$BIN_DIR"

SELF_DIR=""
if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
  SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

py_tmp="$(mktemp "$SHARE_DIR/jarvis.py.XXXXXX")"
if [ -n "$SELF_DIR" ] && [ -f "$SELF_DIR/jarvis.py" ]; then
  cp "$SELF_DIR/jarvis.py" "$py_tmp"
else
  # No GitHub o servidor viaja compactado (gzip + base64) em partes pequenas.
  payload_dir="$(mktemp -d "$SHARE_DIR/jarvis-payload.XXXXXX")"
  part=0
  while [ "$part" -lt 21 ]; do
    num="$(printf '%02d' "$part")"
    if ! curl -fsSL --retry 3 --connect-timeout 20 --max-time 60 "$REPO_RAW/payload/jarvis.b64.$num" -o "$payload_dir/$num"; then
      rm -rf "$payload_dir" "$py_tmp"
      fail "Não foi possível baixar o servidor (parte $num). Confira a internet e rode o comando de novo."
    fi
    part=$((part + 1))
  done
  if ! python - "$payload_dir" "$py_tmp" <<'PY'
import base64
import gzip
import sys
from pathlib import Path

parts = sorted(p for p in Path(sys.argv[1]).iterdir() if p.is_file())
if len(parts) != 21:
    raise SystemExit(1)
chunks = []
for part in parts:
    raw = part.read_bytes().strip()
    if not raw.startswith(b":"):
        raise SystemExit(1)
    chunks.append(raw[1:])
data = gzip.decompress(base64.b64decode(b"".join(chunks)))
if b"JARVIS_SCREEN_SERVER" not in data:
    raise SystemExit(1)
with open(sys.argv[2], "wb") as fh:
    fh.write(data)
PY
  then
    rm -rf "$payload_dir" "$py_tmp"
    fail "O pacote do servidor baixado não parece correto. Tente de novo em instantes."
  fi
  rm -rf "$payload_dir"
fi
if ! grep -q "JARVIS_SCREEN_SERVER" "$py_tmp"; then
  rm -f "$py_tmp"
  fail "O arquivo do servidor não parece correto. Tente de novo em instantes."
fi
chmod 755 "$py_tmp"
mv "$py_tmp" "$SHARE_DIR/jarvis.py"

bin_tmp="$(mktemp "$BIN_DIR/jarvis.XXXXXX")"
cat > "$bin_tmp" <<'LAUNCHER'
#!/usr/bin/env bash
set -euo pipefail
if [ "$#" -eq 0 ]; then
  printf '%s\n' "Entrando no servidor..."
fi
exec python "$HOME/.local/share/jarvis-tela/jarvis.py" "$@"
LAUNCHER
chmod 755 "$bin_tmp"
mv "$bin_tmp" "$BIN"
say "Comando instalado em: $BIN"

# Token aleatório gerado já na instalação (o servidor reaproveita este arquivo).
CONFIG_DIR="${JARVIS_HOME:-$HOME/.config/jarvis}"
if [ -z "${JARVIS_TOKEN:-}" ]; then
  python - "$CONFIG_DIR/token" <<'PY'
import os
import secrets
import sys

path = sys.argv[1]
if not os.path.exists(path) or os.path.getsize(path) == 0:
    folder = os.path.dirname(path)
    os.makedirs(folder, mode=0o700, exist_ok=True)
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as fh:
        fh.write(secrets.token_urlsafe(32) + "\n")
    os.chmod(path, 0o600)
PY
  say "Token de acesso: gerado e guardado com permissão 600 (não é mostrado aqui)."
fi

# ---------------------------------------------------------------------------
# 3. Pareamento ADB (interativo quando existe terminal)
# ---------------------------------------------------------------------------
say ""
say "[3/4] Pareamento do ADB sem fio"
PAIRED=0
if [ "${JARVIS_NO_PAIR:-0}" = "1" ]; then
  say "Pareamento pulado por JARVIS_NO_PAIR=1."
elif { : </dev/tty; } 2>/dev/null; then
  if "$BIN" pair </dev/tty; then
    PAIRED=1
  else
    say "Pareamento não concluído agora. Você pode fazer depois com: jarvis pair"
  fi
else
  say "Sem terminal interativo para o pareamento agora."
  say "Depois rode 'jarvis pair' no Termux para conectar o ADB."
fi

# ---------------------------------------------------------------------------
# 4. Fim
# ---------------------------------------------------------------------------
say ""
say "[4/4] Instalação concluída."
say ""
say "COMO USAR"
say "  1. Ative a Depuração sem fio (o instalador já tentou parear)."
say "  2. Digite: jarvis"
say "  3. Copie o LINK que aparecer (ou leia o QR) e envie para o J.A.R.V.I.S."
if [ "$PAIRED" -eq 1 ]; then
  say "     O ADB já está conectado."
else
  say "     Se o ADB ainda não estiver conectado, rode 'jarvis pair' em outra sessão do Termux."
fi
say ""
say "PARA MANTER VIVO"
say "  - Configurações > Apps > Termux > Bateria > Sem restrições."
say "  - Deixe a notificação do Termux ativa e não feche o app pelos recentes."
say ""
say "PARA PARAR"
say "  - Ctrl+C na sessão do jarvis, ou: jarvis stop"
say ""
say "SEGURANÇA"
say "  - O link contém um token aleatório e dá controle total do celular."
say "  - Não compartilhe o link nem o QR. Para invalidar, rode: jarvis reset-token"
say ""
