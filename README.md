# J.A.R.V.I.S. Tela — controle do celular pelo Termux

Faz o J.A.R.V.I.S. ver e controlar a tela de um celular Android sem root e sem PC. Tudo roda no Termux, no próprio aparelho:

- captura a tela com `adb exec-out screencap -p` e entrega em JPEG (MJPEG);
- lê a tela em texto pela árvore de acessibilidade do Android (`uiautomator dump`) e transmite ao vivo por SSE;
- traduz toques, arrastos, texto e teclas em `adb shell input ...`;
- pareia a Depuração sem fio do Android com o próprio aparelho (`adb pair` e `adb connect` em `127.0.0.1`);
- mantém o Termux vivo com `termux-wake-lock` e comandos de bateria via ADB;
- publica o painel por um endereço `https://...trycloudflare.com` temporário do `cloudflared`;
- protege tudo com um token aleatório gerado na instalação.

## Comando único

No Termux, cole e execute:

```bash
curl -fsSL https://raw.githubusercontent.com/Luke23090/jarvis-tela/main/install.sh | bash
```

O instalador:

1. instala `python`, `python-pillow`, `android-tools` (ADB), `cloudflared`, `libqrencode` (QR) e `termux-tools`;
2. instala o comando `jarvis` em `$PREFIX/bin` e o servidor em `~/.local/share/jarvis-tela/`;
3. gera o token em `~/.config/jarvis/token` com permissão `600`;
4. abre o assistente de pareamento do ADB, se houver terminal;
5. mostra os próximos passos.

Se preferir baixar o instalador antes de executar: `curl -fsSL -O https://raw.githubusercontent.com/Luke23090/jarvis-tela/main/install.sh` e depois `bash install.sh`. Nesse caso ele baixa o servidor do GitHub e instala igual.

No GitHub, o servidor viaja compactado (gzip + base64) em 26 partes na pasta `payload/`; o instalador baixa, junta, descompacta e confere antes de instalar. Nesta pasta versionada fica o código-fonte legível `jarvis.py` (o mesmo conteúdo).

## O que fazer no celular, passo a passo

1. **Abra o Termux** (use a versão do F-Droid ou do GitHub; a da Play Store é antiga) e rode o comando único acima.
2. **Ative as Opções do desenvolvedor**: Configurações > Sobre o telefone > toque 7 vezes em "Número da versão".
3. **Ative a Depuração sem fio**: Configurações > Opções do desenvolvedor > Depuração sem fio. Mantenha o celular conectado ao Wi-Fi.
4. **Pareie quando o instalador pedir**:
   - toque em **"Parear dispositivo com código"** e deixe a janela aberta;
   - informe a **porta de pareamento** e o **código de 6 dígitos** que aparecem na janela (se o Termux detectar a porta sozinho, só pressione Enter);
   - depois de pareado, feche a janela de pareamento, veja a tela "Depuração sem fio" e informe a **porta de conexão** (o instalador também tenta detectar sozinho).
5. **Permita que o Termux fique ligado**: Configurações > Apps > Termux > Bateria > **Sem restrições** (ou "Não otimizar"). Deixe a notificação do Termux ativa e não feche o app pelos recentes.
6. **Inicie**: digite `jarvis`. Aparece "Entrando no servidor..." e depois o link público.
7. **Mande o link para o J.A.R.V.I.S.**: copie a linha do link (ou leia o QR com o celular) e envie neste chat. A IA abre o link, cai no painel e controla a tela.

Para parear de novo depois (por exemplo, depois de reiniciar o celular ou desligar a Depuração sem fio): `jarvis pair`. Se o servidor estiver rodando, abra outra sessão do Termux para parear.

## Como usar o painel

- **Abas "Tela ao vivo" e "Texto ao vivo"**: a primeira mostra a tela em imagens. A segunda mostra a tela em texto, sem screenshots: pacote e atividade da janela e a lista de nós da árvore de acessibilidade com texto, descrição, classe, flags (clicável, focável, editável) e centro em `nx, ny` normalizados, no mesmo sistema de `/api/tap`. A lista atualiza sozinha a cada ~0,8 s e só redesenha quando a árvore muda. A aba funciona no navegador do celular; o vídeo é pausado enquanto ela está aberta.
- **Tela**: toque/clique = `tap`; segure e arraste = `swipe` (rolar, trocar de tela, abrir menus).
- **Modos**: "Tempo real" usa MJPEG contínuo. "Quadros" busca um JPEG novo várias vezes por segundo. Se o MJPEG não passar pelo túnel, o painel troca para "Quadros" sozinho.
- **Teclas**: Voltar, Início (Home), Recentes, Enter, Apagar, Tab, Esc, Menu, direcionais, Volume, Buscar, Acordar, Dormir e páginas.
- **Digitar**: campo de texto com "Digitar" e "Digitar + Enter". O `input text` do ADB aceita texto sem acento; para acentos e emojis, use o teclado do próprio celular.
- Aplicativos que bloqueiam captura por segurança (bancos, alguns vídeos) podem aparecer pretos.

### Vigia (câmera frontal)

- Aba **"Vigia"** no painel: liga/desliga o monitoramento, ajusta o intervalo (10 a 120 s) e escolhe a ação ao detectar desconhecido.
- **Cadastro**: toque em "Cadastrar rosto agora" com a câmera frontal apontada para o rosto (boa luz, de frente). É possível cadastrar mais de um rosto de confiança e adicionar mais amostras ao mesmo rosto (luzes/ângulos diferentes) para reduzir falso desconhecido. As fotos dos rostos ficam em `~/.config/jarvis/vigia_faces/` e podem ser limpas pelo botão "Limpar fotos".
- **Câmera**: o caminho natural no Termux é o `termux-api` (`termux-camera-photo -c 1 arquivo.jpg`), que exige o app **Termux:API** (gratuito, F-Droid e Play Store). Se não estiver instalado, o painel avisa "Câmera: indisponível" e o vigia fica em modo sem captura. Instale com `pkg install termux-api` **e** o app Termux:API. Sem senha nem chave.
- **Detecção**: usa OpenCV Haar se disponível; senão, uma heurística leve por cor de pele + componentes conexos em Pillow. O reconhecimento é por similaridade de template (cosseno) com limiar 0,78. Não é tão robusto quanto um modelo dedicado; falso desconhecido pode ocorrer com má iluminação ou ângulo.
- **Ação ao detectar desconhecido**: "Pedir para sair" (padrão) acorda a tela e fala por TTS (`termux-tts-speak`, se houver) a frase "Esta é uma área restrita. Por favor, deixe o celular do senhor Lucas." e envia notificação; "Dormir tela" envia `KEYCODE_POWER` (26). Há reconfirmação após ~3 s e no máximo uma ação por minuto por desconhecido. Quando o dono é reconhecido, nada acontece.
- **Quadro sem rosto com tela ligada** conta como desconhecido. Quadro sem rosto com tela apagada não gera ação.
- **Registro**: a aba "Vigia" mostra os últimos eventos (horário, resultado, confiança, ação) e o estado da última leitura. A API expõe `GET /api/vigia` e os POSTs `/api/vigia`, `/api/vigia/register`, `/api/vigia/remove`, `/api/vigia/add-sample`, `/api/vigia/clear-photos`, `/api/vigia/clear-events`, `/api/vigia/check`.
- **Limites honestos**: o vigia só funciona enquanto o `jarvis` estiver rodando no Termux. Se o Android fechar o Termux, ele para. A captura pela câmera frontal pode exigir a tela desbloqueada em alguns aparelhos e pode acender o LED/indicador de câmera. Nenhuma foto é enviada para fora do aparelho; se quiser, as fotos dos rostos podem ser limpas pelo botão. O processamento leva cerca de 0,2 a 0,5 s por quadro em um aparelho típico, usando poucos MB de RAM; meça no seu aparelho com o campo `duration_ms` da última leitura.

### Câmera ao vivo (olhos)

- Aba **"Câmera"** no painel: mostra o último quadro da câmera frontal e atualiza sozinha enquanto os olhos estiverem abertos, com botão de ligar/desligar e o erro real da câmera se falhar.
- **"Olhos abertos"** liga/desliga no painel (ou via `POST /api/camera` com `enabled`). Na v1.4.0 os olhos já ligam sozinhos ao iniciar o `jarvis` (ao mesmo tempo que o microfone); para desativar defina `JARVIS_CAMERA_AUTO=0`. Captura a câmera frontal de tempos em tempos (padrão 4 s, configurável de 2 a 15 s) em thread de fundo, guarda só o último quadro em baixa resolução (480 px no maior lado, JPEG qualidade 60) e expõe `GET /api/camera/latest.jpg` (autenticado) com o último quadro e a hora (`X-Frame-Age-Ms`). O `POST` da captura responde rápido com o estado; o quadro novo chega ao próximo ciclo. Timeout curto (8 s) e repetição no ciclo seguinte; nada desliga o loop sozinho.
- **Monitoramento de memória**: pausa quando a tela está apagada, não acumula quadros, apaga os antigos, nunca mais de uma captura em andamento; pula se a memória livre for menor que 250 MB.
- **Diagnóstico real**: `GET /api/camera` e `POST /api/camera/capture` guardam e expõem `returncode`, `stderr`, tamanho e timeout da chamada ao `termux-camera-photo`. O erro aparece na aba e em `/api/camera/status`. Verifique: permissão CAMERA do app Termux:API (Configurações > Apps > Termux:API > Permissões), tela apagada/bloqueada, câmera ocupada, timeout.
- **Fila única do Termux:API**: todos os comandos do Termux:API (câmera, gravação, transcrição, TTS, probes) passam por uma fila única, um por vez, para evitar que fiquem pendurados. Câmera e microfone coexistem; um não desliga o outro.
- **Diagnóstico do Termux:API**: se `termux-camera-photo` ou `termux-speech-to-text` estourarem o tempo, o painel testa um comando rápido do Termux:API (`termux-battery-status`/`termux-toast`) e mostra se o app responde. Timeout costuma indicar que o app Termux:API está parado pelo Android (bateria) ou desinstalado, mesmo com as permissões dadas. Use `termux-camera-info` para ver as câmeras; se o `camera_id` atual não existir, o JARVIS troca para o primeiro disponível. Se o `termux-camera-photo` continuar sem resposta, use a captura de tela (screencap) do painel — isso mostra o que está na tela, não uma foto da câmera.
- API: `GET /api/camera`, `GET /api/camera/latest.jpg`, `POST /api/camera`, `POST /api/camera/capture`.

### Microfone (ouvidos)

- **Escuta automática**: na v1.4.0 os ouvidos já ligam sozinhos ao iniciar o `jarvis` ao mesmo tempo que a câmera (rodadas curtas de gravação com `termux-microphone-record`, depois transcrição opcional e curta); para desativar defina `JARVIS_MIC_AUTO=0`. A aba Microfone mostra se a escuta está ligada, os erros e o texto. A gravação não para sozinha; se a transcrição falhar, o áudio fica salvo.
- **Botão "Ouvir"** no painel e API equivalente: `POST /api/mic/record` com duração de 5 a 10 s (padrão 8 s) ou `POST /api/mic/listen`. Primeiro grava o áudio em arquivo (`termux-microphone-record`) para não perder a fala; depois tenta transcrever com `termux-speech-to-text`. Se o reconhecimento de voz estourar o tempo, o erro real aparece e o áudio fica disponível em `GET /api/mic/last`. Usa `termux-microphone-record` se existir (Termux:API já instalado), com fallback; guarda o áudio no celular, apaga os antigos, e expõe o estado e a última gravação (`GET /api/mic/last`). Exige permissão de microfone do Termux:API (Configurações > Apps > Termux:API > Permissões).
- **Transcrição**: usa `termux-speech-to-text` (reconhecimento de voz do Android, gratuito, sem chave) quando disponível; é o caminho mais leve. Se não houver, o botão mostra "transcrição não configurada" sem quebrar. Se houver OpenJarvis acessível, define `JARVIS_OPENJARVIS_URL` (e opcionalmente `JARVIS_OPENJARVIS_KEY` e `JARVIS_OPENJARVIS_PATH`) para enviar o texto transcrito e mostrar a resposta; com `termux-tts-speak` a resposta é falada em voz alta. A configuração fica por arquivo `.env`/variável de ambiente no celular, documentada aqui; nenhuma chave é pedida no chat.
- **Resultado**: mostra no painel o texto transcrito (última fala e histórico curto) e a resposta; a última transcrição também fica em `GET /api/mic` para leitura externa.
- API: `GET /api/mic`, `GET /api/mic/last`, `POST /api/mic/record`, `POST /api/mic/listen`, `POST /api/mic/speak`.

Rotas para a IA, todas protegidas pelo token:

- `/` — painel;
- `/stream` — vídeo MJPEG;
- `/frame.jpg` — último quadro (`?fresh=1` captura um novo);
- `/api/status` — estado do servidor, incluindo `ui` (intervalo, última árvore, nº de nós e último erro);
- `GET /api/ui` — roda `adb exec-out uiautomator dump /dev/tty` (com queda para dump em arquivo) e `dumpsys window` e devolve JSON: `package`, `activity`, `window`, `screen` (`width`, `height`), `nodes` (até 120 nós, só com texto, descrição, clicável ou editável; campos `text`, `content_desc`, `class`, `clickable`, `focusable`, `editable`, `nx`, `ny`), `count`, `truncated`, `ts` e `age_ms`. Usa cache de 0,4 s; `?fresh=1` força uma leitura nova;
- `GET /api/ui/stream` — fluxo SSE (`text/event-stream`) em HTTP/1.1 com `Transfer-Encoding: chunked`. Logo na abertura manda `retry: 2000`, uma linha de preenchimento (comentário SSE) que enche buffers de proxy e, se já houver leitura anterior, a última árvore como primeiro `event: ui`. Depois faz uma leitura a cada 0,8 s e envia `event: ui` com o mesmo JSON de `/api/ui` só quando a árvore muda. Erros de ADB viram `event: uierror`; um comentário `: ping` mantém a conexão viva a cada 10 s. Exemplo: `curl -N -H "Authorization: Bearer $TOKEN" https://SEU-LINK/api/ui/stream`.
- No painel, a aba "Texto ao vivo" usa o fluxo SSE e cai sozinha para consultas a `GET /api/ui` (a cada 2 s, com o cache padrão, uma por vez) se o fluxo não entregar a primeira árvore em ~3,5 s ou se a conexão falhar. **O túnel rápido `trycloudflare.com` não entrega SSE em `GET`** (limitação do Cloudflare: o corpo fica retido até a conexão fechar; só `POST` ou tipos como o MJPEG passam em fluxo). Pelo link rápido, a aba cai no polling depois de ~3,5 s e continua mostrando o texto; em `jarvis --local` ou em túnel nomeado o fluxo SSE funciona.

## Manter vivo e reconectar

- `jarvis` chama `termux-wake-lock` e, ao sair, `termux-wake-unlock`.
- Quando o ADB conecta, o servidor pede ao Android, via ADB:
  - `dumpsys deviceidle whitelist +com.termux` (lista branca de bateria);
  - `appops set com.termux RUN_ANY_IN_BACKGROUND allow`;
  - `am set-standby-bucket com.termux active`;
  - `settings put global settings_enable_monitor_phantom_procs false`.
  Alguns Androids recusam parte desses comandos; o ajuste manual em Bateria > Sem restrições continua valendo.
- Um laço verifica o ADB a cada 5 segundos e tenta reconectar pela última porta e por portas anunciadas pelo Android (`adb mdns services`).
- A porta da Depuração sem fio muda quando ela é desligada ou o celular reinicia. Nesse caso, rode `jarvis pair` de novo.

## Segurança

- O endereço público dá **controle total** do celular. Não compartilhe o link, o QR nem o token.
- O token tem 256 bits aleatórios, fica em arquivo `600` e é exigido na página e em todas as rotas, exceto `/healthz`. O link completo (`/?t=TOKEN`) troca o token por um cookie `HttpOnly` e redireciona para `/`.
- O token não é registrado nos logs do servidor, e o texto digitado também não.
- Para invalidar links antigos: `jarvis reset-token` e depois `jarvis` de novo.
- O servidor escuta só em `127.0.0.1`; quem publica é o túnel do Cloudflare. O endereço `trycloudflare.com` é temporário e muda quando o túnel reinicia.
- O programa não grava senhas de contas nem pede dados pessoais.

## Parar

- `Ctrl+C` na sessão do `jarvis`, ou `jarvis stop` em outra sessão. Isso encerra o servidor, o túnel e o wake lock.

## Comandos e variáveis

```text
jarvis              inicia o servidor e o túnel público
jarvis --local      só em 127.0.0.1, sem túnel (teste local)
jarvis pair         pareamento guiado do ADB sem fio
jarvis link         mostra o link e o QR da sessão que está rodando
jarvis stop         para tudo
jarvis reset-token  gera outro token e invalida os links antigos
jarvis help         ajuda
```

Opcionais: `JARVIS_PORT=8765`, `JARVIS_FPS=4`, `JARVIS_JPEG_QUALITY=70`, `JARVIS_MAX_WIDTH=720`.

## Problemas comuns

- **"ADB desconectado"**: rode `jarvis pair`; confira se a Depuração sem fio continua ligada e se a porta não mudou.
- **Porta 8765 ocupada**: `JARVIS_PORT=8766 jarvis`.
- **Túnel não abre**: confira a internet; rode `pkg install cloudflared`. O painel local continua funcionando com `jarvis --local`.
- **Tela preta**: o app pode bloquear captura, ou a tela está apagada/bloqueada. Use "Acordar" e desbloqueie no celular.
- **Acento não digita**: limitação do `input text`; use o teclado do celular.
- **Tempo real não carrega**: use o modo "Quadros". O MJPEG pode ser segurado por algumas redes ou pelo túnel.
- **"Texto ao vivo" demora a atualizar pelo link `trycloudflare.com`**: é o túnel rápido do Cloudflare, que não entrega SSE. O painel cai sozinho para consultas a `/api/ui` a cada 2 s; como o `uiautomator` leva de 9 a 15 s no aparelho, a lista muda nesse ritmo. Não precisa fazer nada.

## Testes

Testado nesta entrega, sem Android:

- sintaxe Python, JavaScript do painel e `bash -n`/ShellCheck nos scripts;
- `install.sh` com `pkg` falso: pacotes, arquivos, token `600`, launcher e `jarvis --help`;
- vigia: `/api/vigia`, cadastro e verificação com câmera falsa (rosto de pele sintético), detecção de rosto, reconhecimento do dono (similaridade 1,0) e desconhecido, ações registradas; servidor com câmera ausente retorna `no_camera`;
- `/api/ui` e `/api/ui/stream` com ADB falso e dump de exemplo: pacote e atividade, filtro de nós, centro normalizado, flags, 401 sem token, estado em `/api/status`, SSE com `Transfer-Encoding: chunked`, preenchimento e árvore em cache na abertura, envio da árvore nova e só quando o texto muda, e a aba "Texto ao vivo" no HTML do painel;
- comando único real (`curl -fsSL https://raw.githubusercontent.com/Luke23090/jarvis-tela/main/install.sh | bash`) em ambiente Termux falso: baixou as 26 partes do GitHub, remontou o `jarvis.py` idêntico ao fonte, instalou o launcher e gerou o token `600`;
- servidor completo com ADB falso e cloudflared falso: 100 verificações de token, login, cookie, 401/400/415/413, MJPEG com dois JPEGs, quadro único, `/api/ui`, `/api/ui/stream`, tap/swipe/teclas/texto, queda e reconexão do ADB, keepalive, `jarvis link`, `jarvis stop` e encerramento do túnel;
- túnel rápido real do Cloudflare com `cloudflared` oficial 2026.12.2 para Linux x64 (não ARM64) e ADB falso: painel por HTTPS, status, quadro JPEG, 12 quadros MJPEG em 10 s, toque via POST e encerramento. Esse teste cria um túnel público temporário; rode só se quiser;
- medição do fluxo pelo túnel rápido real (2026.12.2): SSE em `GET` com `text/event-stream` e `chunked` chega com cabeçalhos 200 e corpo vazio enquanto a conexão está aberta, mesmo com 16 KB de preenchimento e a árvore em cache; MJPEG em `GET` passa em fluxo. É a limitação do Cloudflare para túnel rápido; a aba cai para o polling de `GET /api/ui` nesse caso. Em `jarvis --local`, o SSE entrega o primeiro evento na hora (17 KB em menos de 3 s, com chunked);
- painel aberto em navegador Chromium (via pré-visualização) com ADB falso: login por token, MJPEG, troca para "Quadros", clique na tela, tecla Voltar e texto com Enter.

Os scripts de teste ficam na pasta local versionada do projeto (não são publicados no GitHub e não são necessários para instalar). Para repetir os testes locais (precisa de Pillow):

```bash
PYTHONPATH=/caminho/do/pillow python3 tests/smoke_test.py
PYTHONPATH=/caminho/do/pillow bash tests/install_smoke.sh
JARVIS_CLOUDFLARED=/caminho/cloudflared python3 tests/real_tunnel_check.py   # opcional, usa internet e túnel público
```

**Não testado em aparelho real:** `pkg install` no Termux, pareamento `adb pair`/`adb connect` em `127.0.0.1`, `screencap` e `input` reais, `uiautomator dump` e `dumpsys window` reais, whitelist de bateria em cada fabricante, `cloudflared` ARM64 do Termux, QR no terminal e navegador de celular real; também `termux-camera-photo`/`termux-camera-info`, permissões de câmera e microfone do Termux:API, `termux-microphone-record`, `termux-speech-to-text` e `termux-tts-speak` no aparelho do Lucas (Motorola, ~4 GB de RAM). A aba "Texto ao vivo" não foi aberta em navegador de celular nem atrás do túnel real; o SSE foi testado direto no servidor local. Teste primeiro com `jarvis --local` se quiser isolar o túnel.

## Arquivos

- `install.sh` — instalador para Termux.
- `jarvis.py` — servidor, página, controles, ADB, túnel e CLI (só biblioteca padrão + Pillow opcional).
- `payload/jarvis.b64.00` a `payload/jarvis.b64.25` — o mesmo `jarvis.py` compactado em partes, usado pelo instalador quando ele é baixado do GitHub.
- `tests/` (somente na pasta local versionada, fora do GitHub) — `smoke_test.py`, `fake_adb.py`, `fake-cloudflared`, `install_smoke.sh` e `real_tunnel_check.py`.

Licença MIT. Veja `LICENSE`.
