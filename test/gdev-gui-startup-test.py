#!/usr/bin/env python3
"""Prova l'ingresso grafico macOS e il nucleo nativo in una nuova istanza.

Preparare prima `gdev compile --native -w` con la cartella di stato indicata
da --build-state. --require rende l'assenza di una sessione Aqua un errore;
senza questa opzione una macchina senza GUI registra esplicitamente SKIPPED.
Prova sia bin/gdev emacs sia l'icona Emacs ordinaria, senza --init-directory,
dopo aver predisposto l'ingresso con configurazioni personali in conflitto.
Log e riscontri rimangono in --output, mentre stato e profilo vengono rimossi.
La cache copiata viene verificata esplicitamente prima della finestra, con
durata ed esito separati nel rapporto e inclusi nel tempo totale. Sulla cache
preparata le soglie sono 3 secondi per l'inizializzazione e 5 per il riscontro;
un secondo avvio sulla stessa cache deve completare il ridisegno in 3 secondi.
ready_seconds misura il primo redisplay Emacs dopo window-setup; observer_seconds
include l'attesa del riscontro AUTO ordinario, che non viene invocato dalla prova.
La politica strict richiede anche le soglie; report conserva le violazioni e
attesta soltanto il funzionamento, senza qualificare le prestazioni.
"""

# SPDX-License-Identifier: GPL-3.0-or-later

import argparse
import hashlib
import json
import math
import os
from pathlib import Path
import plistlib
import signal
import shutil
import subprocess
import sys
import tempfile
import time
import uuid


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_MAX_INIT_SECONDS = 3.0
DEFAULT_MAX_READY_SECONDS = 5.0
DEFAULT_MAX_WARM_SECONDS = 3.0
AUTO_RECEIPT_TIMEOUT_SECONDS = 5.0


class StartupBudgetExceeded(RuntimeError):
    """Conserva ricevute valide e ogni soglia superata per la politica dichiarata."""

    def __init__(self, startup, gui, failures):
        self.startup, self.gui, self.failures = startup, gui, failures
        super().__init__("; ".join(
            f"Soglia di avvio superata: {item['metric']}={item['seconds']:.3f}s, limite={item['maximum']:g}s"
            for item in failures
        ))


def positive_timeout(value):
    timeout = float(value)
    if not math.isfinite(timeout) or timeout <= 0:
        raise argparse.ArgumentTypeError("Il timeout deve essere positivo e finito")
    return timeout


def outcome(functional_ok, performance_ok, timing_policy):
    """Distingui ricevute valide, soglie e qualifica dell'intera prova."""
    if timing_policy not in ("strict", "report"):
        raise ValueError("Politica dei tempi non valida: " + str(timing_policy))
    performance_ok = bool(functional_ok and performance_ok)
    passed = functional_ok and (performance_ok or timing_policy == "report")
    return dict(status=("FUNCTIONAL_PASSED" if timing_policy == "report" else "PASSED") if passed else "FAILED",
                timing_policy=timing_policy, functional_ok=bool(functional_ok), performance_ok=performance_ok,
                performance_qualified=False,
                timing_status="NOT_VERIFIED" if not functional_ok else (
                    "WITHIN_LIMITS" if performance_ok else "EXCEEDED"))


def aqua_session():
    """Controlla il dominio della persona corrente, senza leggerne l'ambiente."""
    if sys.platform != "darwin":
        return False, "La prova richiede macOS e una sessione Aqua"
    try:
        result = subprocess.run(
            ["/bin/launchctl", "print", f"gui/{os.getuid()}"],
            stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True, timeout=5,
        )
    except (OSError, subprocess.TimeoutExpired) as error:
        return False, f"Sessione Aqua non verificabile: {error}"
    if result.returncode:
        return False, "Sessione Aqua assente: " + result.stderr.strip()
    return True, None


def copy_build_cache(build_state, state):
    """Copia soltanto librerie, senza seguire cartelle o link ricorsivi."""
    native_cache = build_state / "eln-cache"
    native_files = [path for path in native_cache.rglob("*.eln") if path.is_file()]
    if not native_files:
        raise RuntimeError("Cache nativa assente: esegui prima gdev compile --native -w")
    for source in native_files:
        target = state / "eln-cache" / source.relative_to(native_cache)
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, target)
    grammars = build_state / "tree-sitter"
    if grammars.is_dir():
        for source in grammars.iterdir():
            if source.suffix in {".dylib", ".so", ".dll"} and source.is_file():
                target = state / "tree-sitter" / source.name
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(source, target)
        queries = grammars / "queries"
        if queries.is_dir() and not queries.is_symlink():
            for directory, subdirectories, files in os.walk(queries, followlinks=False):
                directory = Path(directory)
                subdirectories[:] = [name for name in subdirectories if not (directory / name).is_symlink()]
                for name in files:
                    source = directory / name
                    if source.suffix == ".scm" and source.is_file():
                        target = state / "tree-sitter" / source.relative_to(grammars)
                        target.parent.mkdir(parents=True, exist_ok=True)
                        shutil.copy2(source, target)
    return len(native_files)


def prepare_verified_cache(env, output, timeout):
    """Genera l'attivazione pubblica e verifica gli ELN prima della finestra."""
    receipt = output / "cache-verification.json"
    form = """(progn
      (when (boundp 'kill-emacs-on-sigint) (setq kill-emacs-on-sigint nil))
      (require 'gdev-cli)
      (gdev-modules-load-selection)
      (require 'gdev-native-check)
      (require 'package)
      (let* ((started (float-time))
             (vendor (gdev-config-file "vendor/elpa/"))
             (package-directory-list (list vendor))
             (package-load-list (mapcar (lambda (entry) (list (car entry) (cadr entry))) gdev-bundled-packages))
             (expected (mapcar #'car gdev-bundled-packages)) activation)
        (unless (gdev-file-in-directory-p package-user-dir gdev-state-directory)
          (error "ELPA di destinazione fuori dal profilo isolato"))
        (make-directory package-user-dir t)
        (unless (null (directory-files package-user-dir nil directory-files-no-dot-files-regexp))
          (error "ELPA di destinazione non vuota"))
        (when (or (file-exists-p package-quickstart-file) (file-exists-p (concat package-quickstart-file "c")))
          (error "File di attivazione ereditato: richiesta generazione fresca"))
        (package-quickstart-refresh)
        (unless (and (file-regular-p package-quickstart-file)
                     (file-regular-p (concat package-quickstart-file "c"))
                     (not (file-newer-than-file-p package-quickstart-file (concat package-quickstart-file "c"))))
          (error "File di attivazione sorgente e bytecode assenti o incoerenti"))
        (unless (null (cl-set-exclusive-or expected (mapcar #'car package-alist)))
          (error "Descrittori dei fork pubblici incompleti o estranei al registro"))
        (dolist (entry package-alist)
          (dolist (descriptor (cdr entry))
            (unless (gdev-file-equal-p (package-desc-dir descriptor)
                                       (gdev-bundled-package-directory (car entry)))
              (error "Descrittore diverso dal fork pubblico corrente: %s" (car entry)))))
        ;; Il refresh continua dopo alcuni errori di attivazione: verifica
        ;; anche il file prodotto, senza aprire una finestra o caricare init.
        (let ((package-activated-list nil))
          (load (file-name-sans-extension package-quickstart-file) nil t)
          (unless (null (cl-set-exclusive-or expected package-activated-list))
            (error "File di attivazione non completo per il registro pubblico"))
          (setq activation
                (list :ok t :complete t :scope "public-vendor"
                      :root gdev-config-directory :state gdev-state-directory
                      :package_user_dir package-user-dir :vendor vendor
                      :configured_forks (vconcat (mapcar #'symbol-name expected))
                      :activated_packages (vconcat (mapcar #'symbol-name package-activated-list))
                      :files (vconcat
                              (mapcar (lambda (file)
                                        (with-temp-buffer
                                          (insert-file-contents-literally file)
                                          (list :path file :bytes (buffer-size)
                                                :sha256 (secure-hash 'sha256 (current-buffer)))))
                                      (list package-quickstart-file (concat package-quickstart-file "c")))))))
        (dolist (entry '((orderless-all-completions . "orderless") (yas-minor-mode . "yasnippet")
                         (consult-line . "consult")))
          (unless (and (fboundp (car entry))
                       (gdev-file-in-directory-p (locate-library (cdr entry))
                                                 (gdev-bundled-package-directory (intern (cdr entry)))))
            (error "Autoload pubblico non disponibile: %s" (car entry))))
        (setq activation (plist-put activation :seconds (- (float-time) started)))
        (let ((result (gdev-native-check-run #'gdev-cli--run)))
          (setq result (plist-put result :activation_cache activation))
          (let ((coding-system-for-write 'utf-8-unix))
            (with-temp-file (getenv "GDEV_GUI_CACHE_CHECK_RESULT")
              (insert (decode-coding-string (json-serialize result :null-object nil) 'utf-8-unix))))
          (kill-emacs (if (plist-get result :ok) 0 1)))))"""
    start = time.monotonic()
    with (output / "cache-verification.log").open("w") as log:
        process = subprocess.Popen(
            [str(ROOT / "bin/gdev"), "emacs", "--batch", "-Q",
             "-l", str(ROOT / "early-init.el"), "--eval", form],
            cwd=ROOT, env=dict(env, GDEV_GUI_CACHE_CHECK_RESULT=str(receipt)),
            stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT, start_new_session=True,
        )
        try:
            try:
                status = process.wait(timeout=timeout)
            except BaseException as error:
                # Il gestore CLI può così rilasciare il figlio della verifica.
                process.send_signal(signal.SIGINT)
                try:
                    process.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    pass
                if isinstance(error, subprocess.TimeoutExpired):
                    raise RuntimeError("Timeout durante la verifica della cache nativa") from error
                raise
        finally:
            stop_instance(process)
    if status:
        raise RuntimeError("Preparazione della cache pubblica o nativa fallita: " + str(output / "cache-verification.log"))
    result = json.loads(receipt.read_text())
    if (status or result.get("ok") is not True or result.get("native") is not True
            or result.get("scope") != "public-distribution"):
        raise RuntimeError("Verifica della cache nativa non riuscita: " + str(result.get("reason")))
    activation = result.get("activation_cache", {})
    expected_state = Path(env["GDEV_STATE_DIR"]) / "profiles" / env["GDEV_PROFILE"]
    if (activation.get("complete") is not True or activation.get("scope") != "public-vendor"
            or Path(activation.get("state", "")).resolve() != expected_state.resolve()
            or len(activation.get("files", [])) != 2):
        raise RuntimeError("Riscontro di attivazione pubblica assente o incoerente")
    for artifact in activation["files"]:
        path = Path(artifact["path"])
        if (not path.resolve().is_relative_to(expected_state.resolve()) or not path.is_file()
                or path.stat().st_size != artifact["bytes"]
                or hashlib.sha256(path.read_bytes()).hexdigest() != artifact["sha256"]):
            raise RuntimeError("File di attivazione diverso dal riscontro o fuori dal profilo")
    return {"status": "PASSED", "seconds": round(time.monotonic() - start, 3), "receipt": result}


def validate_receipts(output, process, token, state, private, *,
                      max_init_seconds=DEFAULT_MAX_INIT_SECONDS,
                      max_ready_seconds=DEFAULT_MAX_READY_SECONDS):
    """Richiede i due riscontri della stessa istanza e i percorsi isolati."""
    startup = json.loads((output / "result.json").read_text())
    gui = json.loads((output / "gui-result.json").read_text())
    if (output / "status").read_text().strip() != "ready" or startup.get("ok") is not True:
        raise RuntimeError("Avvio GDev incompleto: " + str(startup.get("reason")))
    if startup.get("pid") != process.pid or gui.get("pid") != process.pid or gui.get("token") != token:
        raise RuntimeError("Il riscontro non appartiene all'istanza avviata dalla prova")
    if Path(startup.get("root", "")).resolve() != ROOT or Path(startup.get("private", "")).resolve() != private:
        raise RuntimeError("L'avvio ha caricato un checkout o un profilo diverso da quello richiesto")
    if Path(gui.get("state", "")).resolve() != state or Path(gui.get("private", "")).resolve() != private:
        raise RuntimeError("La finestra non usa le cartelle isolate della prova")
    if not all(gui.get(key) is True for key in ("ok", "graphical", "visible", "native")) or gui.get("window_system") != "ns":
        raise RuntimeError("Verifica GUI non riuscita: " + str(gui.get("reason")))
    if (gui.get("redisplay_performed") is not True or gui.get("inhibit_redisplay") is not False
            or gui.get("keyboard_macro_active") is not False):
        raise RuntimeError("La prima finestra non attesta un ridisegno Emacs completato")
    if gui.get("auto_receipt_status") != "ready":
        raise RuntimeError("Il riscontro AUTO ordinario non è stato validato")
    if not startup.get("graphical") or not startup.get("workbench"):
        raise RuntimeError("Il riscontro dell'avvio non conferma finestra e Workbench")
    for key in ("init_seconds", "ready_seconds", "observer_seconds"):
        seconds = gui.get(key)
        if (isinstance(seconds, bool) or not isinstance(seconds, (float, int))
                or not math.isfinite(seconds) or seconds < 0):
            raise RuntimeError("Tempo di avvio assente o non valido: " + key)
    if gui["ready_seconds"] < gui["init_seconds"]:
        raise RuntimeError("Il riscontro della finestra precede la fine dell'inizializzazione")
    if gui["observer_seconds"] < gui["ready_seconds"]:
        raise RuntimeError("Il riscontro AUTO precede la misura del ridisegno")
    failures = [dict(metric=key, seconds=gui[key], maximum=maximum)
                for key, maximum in (("init_seconds", max_init_seconds), ("ready_seconds", max_ready_seconds))
                if gui[key] > maximum]
    if failures:
        raise StartupBudgetExceeded(startup, gui, failures)
    return startup, gui


def stop_instance(process):
    """Termina esclusivamente il processo creato, senza cercare altre istanze."""
    if process.poll() is None:
        process.terminate()
        try:
            process.wait(timeout=5)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait(timeout=5)


def macos_app_executable(executable):
    """Usa l'ingresso dichiarato dall'app, non un binario interno d'architettura."""
    for app in Path(executable).parents:
        if app.suffix == ".app":
            with (app / "Contents/Info.plist").open("rb") as metadata:
                name = plistlib.load(metadata)["CFBundleExecutable"]
            if not isinstance(name, str) or Path(name).name != name:
                raise RuntimeError("CFBundleExecutable non valido nell'app Emacs")
            launcher = app / "Contents/MacOS" / name
            if not launcher.is_file():
                raise RuntimeError("Ingresso dichiarato dall'app Emacs assente")
            return str(launcher)
    return executable


def prepare_standard_entry(directory, env, output, timeout):
    """Installa l'ingresso condiviso in una HOME di prova con precedenze reali."""
    home_directory = directory / "home con spazi è"
    env["HOME"] = str(home_directory)
    env["XDG_CONFIG_HOME"] = str(home_directory / ".config")
    originals = {name: f';; originale {name}\n(error "Configurazione originale oscurante")\n'
                 for name in (".emacs", ".emacs.el", ".emacs.elc", ".emacs.d/init.el", ".emacs.d/early-init.el")}
    for name, text in originals.items():
        target = home_directory / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text)
    xdg = home_directory / ".config/emacs/init.el"
    xdg.parent.mkdir(parents=True)
    xdg.write_text(';; configurazione XDG da conservare\n(error "XDG originale")\n')
    receipt = output / "installation.json"
    form = """(progn
      (require 'gdev-install)
      (let ((result (gdev-install-standard-entry %s))
            (coding-system-for-write 'utf-8-unix))
        (with-temp-file %s
          (insert (json-serialize
            (list :entry (plist-get result :entry) :backup (plist-get result :backup)
                  :executable (expand-file-name invocation-name invocation-directory)
                  :environment (vconcat gdev-install-launcher-environment)))))))""" % (
        json.dumps(str(home_directory)), json.dumps(str(receipt)))
    # Usa il selettore dell'eseguibile di bin/gdev per preparare l'ingresso;
    # il successivo avvio grafico userà direttamente quell'Emacs, senza opzioni init.
    with (output / "installation.log").open("w") as log:
        subprocess.run([str(ROOT / "bin/gdev"), "emacs", "--batch", "-Q",
                        "-l", str(ROOT / "early-init.el"), "--eval", form],
                       cwd=ROOT, env=env, stdin=subprocess.DEVNULL, stdout=log,
                       stderr=subprocess.STDOUT, timeout=timeout, check=True)
    installed = json.loads(receipt.read_text())
    backup = Path(installed["backup"])
    for name, text in originals.items():
        if (backup / name).read_text() != text:
            raise RuntimeError("Configurazione originale non conservata: " + name)
    if not (backup / "ripristino.eld").is_file() or xdg.read_text() != ';; configurazione XDG da conservare\n(error "XDG originale")\n':
        raise RuntimeError("Manifest di ripristino o configurazione XDG non conservati")
    # Il Dock non eredita le opzioni della shell d'installazione. L'elenco
    # viene dall'installatore, così la prova non ne mantiene una seconda copia.
    for name in installed["environment"]:
        env.pop(name, None)
    installed["app_executable"] = macos_app_executable(installed["executable"])
    receipt.write_text(json.dumps(installed, ensure_ascii=False, indent=2) + "\n")
    return installed["app_executable"], home_directory / ".emacs.d"


def run(args, output, entry="explicit"):
    timing_policy = getattr(args, "timing_policy", "strict")
    available, reason = aqua_session()
    if not available:
        result = outcome(False, False, timing_policy)
        result.update(status="FAILED" if args.require else "SKIPPED", reason=reason)
        return result
    with tempfile.TemporaryDirectory(prefix="gdev-gui-session-") as temporary:
        directory = Path(temporary).resolve()
        token = uuid.uuid4().hex
        profile = "gui-" + token[:12]
        state = directory / "state/profiles" / profile
        private = directory / "user/profiles" / profile
        state.mkdir(parents=True)
        (private / "snippets").mkdir(parents=True)
        copy_start = time.monotonic()
        native_count = copy_build_cache(args.build_state.resolve(), state)
        copy_seconds = round(time.monotonic() - copy_start, 3)
        # Il profilo univoco isola anche nome e socket del server Emacs.
        env = dict(os.environ, GDEV_PROFILE=profile,
                   GDEV_STATE_DIR=str(directory / "state"),
                   GDEV_USER_DIR=str(directory / "user"),
                   GDEV_TOOLS_DIR=str(directory / "tools"),
                   GDEV_APPLICATIONS_DIR=str(directory / "Applications"),
                   GDEV_STARTUP_CHECK_DIR=str(output),
                   GDEV_STARTUP_REQUIRE_WORKBENCH="1", GDEV_STARTUP_REQUIRE_GRAPHICAL="1",
                   GDEV_GUI_AUTO_RECEIPT_TIMEOUT=str(min(args.timeout, AUTO_RECEIPT_TIMEOUT_SECONDS)),
                   GDEV_GUI_TEST_TOKEN=token)
        env.setdefault("GDEV_STARTUP_TELEMETRY", "1")
        env.pop("GDEV_DEBUG", None)
        preparation = prepare_verified_cache(env, output, args.timeout)
        startup_directory = None
        entry_preparation_start = time.monotonic()
        if entry == "standard":
            executable, startup_directory = prepare_standard_entry(directory, env, output, args.timeout)
            command = [executable]
        else:
            command = [str(ROOT / "bin/gdev"), "emacs"]
        entry_preparation_seconds = round(time.monotonic() - entry_preparation_start, 3)
        metadata = dict(copied_native_files=native_count, cache_copy_seconds=copy_seconds,
                        cache_preparation=preparation, entry_preparation_seconds=entry_preparation_seconds,
                        entry=entry, profile=profile, state=str(state), private=str(private), timing_policy=timing_policy)
        metadata["auto_receipt_timeout_seconds"] = min(args.timeout, AUTO_RECEIPT_TIMEOUT_SECONDS)
        # La prova resta disponibile anche quando una verifica successiva rifiuta l'avvio.
        (output / "preparation.json").write_text(json.dumps(metadata, indent=2) + "\n")
        command += ["--no-splash",
                   "--eval", "(setq native-comp-jit-compilation nil)",
                   "--load", str(ROOT / "test/gdev-gui-startup-check.el")]
        def launch(evidence, launch_token, max_init, max_ready):
            launch_env = dict(env, GDEV_STARTUP_CHECK_DIR=str(evidence), GDEV_GUI_TEST_TOKEN=launch_token)
            process = None
            launched = time.monotonic()
            try:
                with (evidence / "emacs.log").open("w") as log:
                    launched = time.monotonic()
                    process = subprocess.Popen(command, cwd=ROOT, env=launch_env, stdin=subprocess.DEVNULL,
                                               stdout=log, stderr=subprocess.STDOUT, start_new_session=True)
                    (evidence / "launch.json").write_text(json.dumps(
                        dict(pid=process.pid, command=command, entry=entry,
                             expected_state=str(state), expected_private=str(private)), indent=2) + "\n")
                    deadline = time.monotonic() + args.timeout
                    auto_deadline = None
                    while process.poll() is None:
                        now = time.monotonic()
                        if now >= deadline:
                            raise RuntimeError(f"Timeout di {args.timeout:g} secondi in attesa della finestra e dei riscontri")
                        if auto_deadline is None and (evidence / "ready-observation.json").is_file():
                            auto_deadline = now + min(args.timeout, AUTO_RECEIPT_TIMEOUT_SECONDS)
                        if auto_deadline is not None and now >= auto_deadline:
                            raise RuntimeError("Deadline monotona del riscontro AUTO superata")
                        time.sleep(0.1)
                    if process.returncode != 0:
                        raise RuntimeError(f"Emacs è terminato con stato {process.returncode}; consulta emacs.log e i riscontri")
                    budget_failure = None
                    try:
                        startup, gui = validate_receipts(
                            evidence, process, launch_token, state, private,
                            max_init_seconds=max_init, max_ready_seconds=max_ready,
                        )
                    except StartupBudgetExceeded as error:
                        # Il confronto resta invariato anche quando la politica
                        # richiede soltanto il funzionamento delle quattro finestre.
                        budget_failure = error
                        startup, gui = error.startup, error.gui
                    if startup_directory is not None:
                        for key, name in (("early_init_file", "early-init.el"), ("user_init_file", "init.el")):
                            if Path(gui.get(key, "")).resolve() != startup_directory / name:
                                raise RuntimeError("Emacs non ha scelto l'ingresso ordinario nella HOME di prova: " + key)
                    result = outcome(True, budget_failure is None, timing_policy)
                    result.update(startup=startup, gui=gui, budget_failures=[],
                                  limits_seconds={"init": max_init, "ready": max_ready})
                    if budget_failure:
                        result.update(reason=str(budget_failure), budget_failures=budget_failure.failures)
            except (OSError, RuntimeError, ValueError, TypeError, AttributeError, subprocess.SubprocessError) as error:
                result = outcome(False, False, timing_policy)
                result.update(reason=str(error), limits_seconds={"init": max_init, "ready": max_ready})
                # Questi dati restano diagnostici: nessuna ricevuta non valida
                # viene trasformata in un successo della politica report.
                for key, name in (("startup", "result.json"), ("gui", "gui-result.json")):
                    try:
                        data = json.loads((evidence / name).read_text())
                        json.dumps(data, allow_nan=False)
                        if isinstance(data, dict):
                            result[key] = data
                    except (OSError, ValueError):
                        pass
            finally:
                if process is not None:
                    stop_instance(process)
            result["launch_to_exit_seconds"] = round(time.monotonic() - launched, 3)
            return result

        result = launch(output, token,
                        getattr(args, "max_init_seconds", DEFAULT_MAX_INIT_SECONDS),
                        getattr(args, "max_ready_seconds", DEFAULT_MAX_READY_SECONDS))
        warm_output = output / "warm"
        warm_output.mkdir(mode=0o700)
        warm_budget = getattr(args, "max_warm_seconds", DEFAULT_MAX_WARM_SECONDS)
        result["warm"] = launch(warm_output, uuid.uuid4().hex, warm_budget, warm_budget)
        result["cold_status"] = result["status"]
        result["cold_functional_ok"] = result["functional_ok"]
        result["cold_performance_ok"] = result["performance_ok"]
        result.update(outcome(result["functional_ok"] and result["warm"]["functional_ok"],
                              result["performance_ok"] and result["warm"]["performance_ok"], timing_policy))
        if result["warm"].get("reason"):
            result.setdefault("reason", "Riavvio: " + result["warm"]["reason"])
        result.update(metadata)
        return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build-state", type=Path, required=True,
                        help="Cartella di stato già compilata con --native")
    parser.add_argument("--output", type=Path, required=True,
                        help="Cartella in cui conservare log e riscontri")
    parser.add_argument("--timeout", type=positive_timeout, default=60)
    parser.add_argument("--timing-policy", choices=("strict", "report"), default="strict",
                        help="strict qualifica le soglie; report attesta il funzionamento e conserva i tempi")
    parser.add_argument("--max-init-seconds", type=positive_timeout, default=DEFAULT_MAX_INIT_SECONDS,
                        help="Soglia dell'inizializzazione con cache preparata e verificata (3s)")
    parser.add_argument("--max-ready-seconds", type=positive_timeout, default=DEFAULT_MAX_READY_SECONDS,
                        help="Soglia del primo riscontro su cache verificata: finestra visibile e nucleo nativo (5s)")
    parser.add_argument("--max-warm-seconds", type=positive_timeout, default=DEFAULT_MAX_WARM_SECONDS,
                        help="Soglia del secondo avvio sulla stessa cache, fino al riscontro della finestra (3s)")
    parser.add_argument("--require", action="store_true", help="Fallisci se la sessione Aqua non è disponibile")
    parser.add_argument("--entry", choices=("both", "explicit", "standard"), default="both",
                        help="Ingresso da provare; per impostazione predefinita entrambi")
    args = parser.parse_args()
    output = args.output.resolve()
    # Una cartella per esecuzione conserva anche le prove precedenti.
    output.mkdir(parents=True, exist_ok=True)
    output = output / ("run-" + uuid.uuid4().hex[:12])
    output.mkdir(mode=0o700)
    start = time.monotonic()
    runs = []
    for entry in (("explicit", "standard") if args.entry == "both" else (args.entry,)):
        evidence = output / entry
        evidence.mkdir(mode=0o700)
        try:
            result = run(args, evidence, entry)
        except (OSError, RuntimeError, ValueError, TypeError, AttributeError, subprocess.SubprocessError) as error:
            result = outcome(False, False, args.timing_policy)
            result.update(reason=str(error), warm=dict(outcome(False, False, args.timing_policy),
                                                     status="NOT_RUN", reason="Preparazione o ingresso non disponibili"))
            # Non attestano validità: conservano la diagnosi anche dopo un errore funzionale.
            for name in ("preparation.json", "ready-observation.json", "gui-result.json", "cache-verification.json"):
                artifact = evidence / name
                if artifact.is_file():
                    try:
                        result.setdefault("incomplete_evidence", {})[name] = json.loads(artifact.read_text())
                    except (OSError, ValueError) as invalid:
                        result.setdefault("incomplete_evidence", {})[name] = {"read_error": str(invalid)}
        result.update(entry=entry, evidence=str(evidence))
        runs.append(result)
    requested_launches = 4 if args.entry == "both" else 2
    recorded_launches = sum(bool(sample.get("gui")) for result in runs for sample in (result, result.get("warm", {})))
    report = outcome(all(result.get("functional_ok") is True for result in runs) and recorded_launches == requested_launches,
                     all(result.get("performance_ok") is True for result in runs), args.timing_policy)
    if all(result["status"] == "SKIPPED" for result in runs):
        report["status"] = "SKIPPED"
    report.update(runs=runs, entry_scope=args.entry, requested_launches=requested_launches,
                  recorded_launches=recorded_launches,
                  limits_seconds={"init": args.max_init_seconds, "ready": args.max_ready_seconds,
                                  "warm": args.max_warm_seconds},
                  budget_failures=[dict(entry=result["entry"], launch=phase, **failure)
                                   for result in runs for phase, sample in (("cold", result), ("warm", result.get("warm", {})))
                                   for failure in sample.get("budget_failures", [])])
    report["performance_qualified"] = (args.timing_policy == "strict" and args.entry == "both"
                                       and report["functional_ok"] and report["performance_ok"]
                                       and report["limits_seconds"] == {"init": 3.0, "ready": 5.0, "warm": 3.0})
    report.update(schema_version=1, seconds=round(time.monotonic() - start, 3), evidence=str(output))
    (output / "report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n")
    print(json.dumps(report, ensure_ascii=False))
    return 1 if report["status"] == "FAILED" else 0


if __name__ == "__main__":
    raise SystemExit(main())
