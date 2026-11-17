# CADCraft (Officine Forgiarini): compilazione e aggiornamento

Copia di lavoro interna di [CADCraft](https://github.com/storytold/cadcraft) (Rust, licenza MIT o
Apache-2.0) con il **pannello Attributi**: selezionando un riferimento di blocco con attributi si apre
un pannello sotto Layer con una riga per attributo, modificabile sul posto.

La stessa modifica e' proposta al progetto originale: <https://github.com/storytold/cadcraft/pull/2058>.
Se verra' accettata, si torna alla versione ufficiale e questo ramo non serve piu'.

## Rami

| Ramo | Cosa contiene |
|---|---|
| `main` | Copia del `main` ufficiale (non si modifica) |
| `attributes-panel` | Il ramo della pull request: `main` piu' la modifica, nient'altro |
| `forgiarini` | `attributes-panel` piu' questa cartella `docs/forgiarini/`. **E' il ramo di lavoro** |

Remote consigliati, da una copia locale:

```
git remote add upstream https://github.com/storytold/cadcraft.git   # progetto originale
git remote add fork     https://github.com/lforgiarini/cadcraft.git  # fork per la pull request
```

`origin` e' questo GitLab.

## Prerequisiti (Windows 10/11 x64)

1. **Rust stabile**, 1.95 o piu' recente (provato con 1.99.1), da <https://rustup.rs>:
   `rustup default stable` e `rustup target add wasm32-unknown-unknown` (serve solo per il controllo wasm).
2. **Build Tools di Visual Studio 2022** con il carico di lavoro *Sviluppo desktop con C++*
   (compilatore MSVC e Windows SDK). Il programma di installazione e' firmato Microsoft: `https://aka.ms/vs/17/release/vs_BuildTools.exe`.
3. Git. Per lo zip portatile **non** servono .NET, WiX ne' firme digitali.

Il progetto non compila su questa rete se i download Microsoft o GitHub sono bloccati dal firewall: in tal caso sbloccarli
temporaneamente.

## Compilare lo zip portatile

```
powershell -ExecutionPolicy Bypass -File docs\forgiarini\build-portable.ps1
```

Crea `dist\release\cadcraft-<versione>-attributi-windows-x64-portable.zip` (circa 29 MB) con `cadcraft.exe` e
`cadcraft-cli.exe`, piu' il file `.sha256`. Il runtime C e' incluso, quindi sugli altri PC basta estrarre ed eseguire.
La prima compilazione richiede 5-10 minuti.

Lo zip **non e' firmato**: al primo avvio Windows SmartScreen puo' mostrare un avviso.

## Compilare l'installer MSI (consigliato per installare)

L'MSI si installa **sopra** la versione ufficiale gia' presente (stesso codice di aggiornamento, per tutti gli utenti, in
`C:\Program Files\CADCraft`): non serve disinstallare. Mantiene collegamenti e associazioni dei file.

```
powershell -ExecutionPolicy Bypass -File docs\forgiarini\build-msi.ps1 -Revisione 1
```

- **Revisione nostra.** Gli MSI accettano solo tre numeri. La versione e' `<maggiore>.<minore>.<1000 + revisione>`:
  con `-Revisione 1` su CADCraft 0.12.x viene **0.12.1001**. E' piu' alta di qualsiasi 0.12.x ufficiale, quindi non viene
  sostituita per sbaglio da una versione ufficiale 0.12; la 0.13.0 ufficiale, invece, la sostituira' (e va bene: o la
  pull request e' stata accettata, o si ricompila su 0.13). Per ogni nuova build alzare la revisione (2, 3, ...). Una
  versione piu' bassa di quella installata non si installa (messaggio di Windows).
- Produce in `dist\msi`: `cadcraft-0.12.1001-windows-x64.msi`, lo zip portatile con la stessa versione e i `.sha256`.
- **Non firmato**: all'installazione manuale Windows mostra "editore sconosciuto" (SmartScreen). Con una distribuzione
  centralizzata (criteri di gruppo, script) l'avviso non compare. Per firmare serve un certificato di firma del codice.
- Il programma, nella finestra "Informazioni", mostra ancora la versione di Cargo (0.12.0): la revisione nostra sta
  nel numero dell'MSI e in *App e funzionalita'* di Windows. `cadcraft-cli --version` mostra anche il commit.
- Installazione senza interfaccia (per piu' PC): `msiexec /i cadcraft-0.12.1001-windows-x64.msi /qn`.
  Con registro: aggiungere `/l*v installazione.log`.
- Installare **un PC alla volta, provando prima su un PC non critico**: la nostra build porta tutte le novita' del progetto
  dalla versione ufficiale installata in poi, non solo il pannello Attributi.

Strumenti in piu' rispetto allo zip, solo per l'MSI (installati senza amministratore, in cartelle utente):

1. **.NET 8 SDK**: script ufficiale firmato Microsoft, `https://dot.net/v1/dotnet-install.ps1 -Channel 8.0 -InstallDir
   %USERPROFILE%\tools\dotnet -NoPath`.
2. **WiX 5.0.2**: `dotnet tool install --tool-path %USERPROFILE%\tools\wix wix --version 5.0.2`, poi
   `wix extension add -g WixToolset.UI.wixext/5.0.2` (con `DOTNET_ROOT` e `PATH` che puntano al .NET del passo 1).
3. Il **Windows SDK** (risorse e icona) e' gia' compreso nei Build Tools C++ con il carico di lavoro indicato sopra.

Se il firewall blocca `builds.dotnet.microsoft.com` o `api.nuget.org`, sbloccarli temporaneamente.

## Controlli prima di distribuire

```
cargo fmt --all --check
cargo clippy --workspace --exclude xtask --all-targets -- -D warnings
cargo test --workspace --exclude xtask
cargo xtask layers
cargo xtask assets
cargo xtask wasm
```

`cargo xtask ci` completo si ferma, sul `main` ufficiale, per un import inutilizzato in `xtask/src/stats.rs` (`walk`):
non dipende da noi. Ultimo stato verificato (24/10/2026, versione 0.12.0): 88 suite, 2373 test superati, 0 falliti.

## Aggiornare a una nuova versione ufficiale

Il progetto pubblica una versione ogni uno o due giorni: non serve seguirle tutte. Si sceglie una versione, la si prova sui
nostri schemi e solo allora si aggiorna.

```
git fetch upstream --tags
git switch main
git merge --ff-only upstream/main
git switch forgiarini
git rebase main            # ritocca docking.rs / palettes.rs se ci sono conflitti
```

Poi i controlli sopra, `build-msi.ps1 -Revisione <n+1>` (o `build-portable.ps1`), prova su uno schema reale (con una copia
del file) e distribuzione. Gli installer compilati si conservano in `progetti_sviluppo/cadcraft-releases`.
Se `git rebase` da' conflitti, i file toccati dalla modifica sono `crates/ui-egui/src/docking.rs`,
`crates/ui-egui/src/palettes.rs`, `crates/ui-egui/src/i18n/it.tsv` e `docs/gaps.md`.

Per pubblicare su GitLab dopo l'aggiornamento: `git push origin main forgiarini attributes-panel --force-with-lease`.

## Come funziona il pannello

- `Panel::Attributes` e' un pannello agganciabile "su richiesta", come QuickCalc. Si apre quando e' selezionato **un solo**
  riferimento di blocco con attributi, e si chiude quando la selezione cambia. Se lo chiudi a mano resta chiuso finche'
  non cambi selezione.
- Ogni riga e' un attributo (tag e valore). Il valore si conferma con `Invio` o uscendo dal campo, tramite il comando
  `attedit` esistente (quindi con annullamento).
- Sono di sola lettura gli attributi costanti e quelli con tag ripetuto nello stesso blocco.
- Con piu' blocchi selezionati (tutti con attributi) mostra i valori uguali e `***` per quelli diversi; la modifica va a tutti, in un solo annullamento.
- Limiti noti: non crea ne' elimina attributi (restano `BATTMAN` e `ATTDEF`); se nella selezione c'e' un oggetto che non e' un blocco con attributi, il pannello non si
  apre.

## Versione web e cartella di rete

- La versione web **non apre ne' salva DWG** (`docs/gaps.md`, voce FF12) e non ha salvataggio automatico: per ora si
  usa la versione desktop.
- Per avere un solo punto di aggiornamento: mettere lo zip estratto su una condivisione di rete e lanciare da li'; per
  aggiornare si sostituisce la cartella (a programma chiuso su tutti i PC). Da definire: percorso della condivisione.

## Cose da sapere

- `target\` e `dist\` non si versionano.
- Gli accessi (GitHub, GitLab) non vanno mai scritti in file del repository.
- Licenza: tenere `LICENSE-MIT`, `LICENSE-APACHE` e `NOTICE`. Nome e loghi ArtCraft sono marchi del progetto originale.

## Controlli prima di ogni commit

Il progetto chiede `cargo xtask ci` prima di ogni commit (`AGENTS.md`), ma sul `main` ufficiale quel comando si ferma al
clippy per un import inutilizzato in `xtask` (`walk`). Per non dimenticare i controlli c'e' un hook di git nel repo:

```powershell
git config core.hooksPath .githooks   # una volta per ogni copia del repo
```

L'hook (`.githooks/pre-commit`) blocca il commit se:
- nei file da committare restano marcatori di conflitto (`<<<<<<<`, `=======`, `>>>>>>>`);
- cambia codice Rust e `cargo fmt --check` o `cargo clippy --workspace --exclude xtask -- -D warnings` falliscono.

I test completi sono lenti: `CC_HOOK_TESTS=1 git commit ...` li aggiunge. Si salta solo con `--no-verify`, scrivendolo nel
messaggio. L'hook esiste solo nel ramo `forgiarini`: sui rami delle PR (`attributes-panel`, ...) non c'e' e i controlli
vanno lanciati a mano.

Prima di pubblicare una PR, oltre a fmt, clippy e test:
- provare il **percorso di errore** di ogni comando nuovo (handle inesistente, lista vuota, un solo elemento non valido
  tra tanti) e verificare che il test **fallisca senza la correzione**;
- ogni funzione e ogni test nuovi hanno un commento `///`;
- aggiornare `docs/gaps.md` (riga di revisione e riga di stato) e la descrizione dei parametri del comando;
- ricontrollare che la PR sia ancora `MERGEABLE` e leggere i commenti di CodeRabbit sui commit nuovi.
