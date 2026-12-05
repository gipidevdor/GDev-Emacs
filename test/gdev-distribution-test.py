#!/usr/bin/env python3
"""Verifica nativa, GUI, latenza e perimetro della copertura in una copia isolata.

SPDX-License-Identifier: GPL-3.0-or-later
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import shutil
import signal
import stat
import subprocess
import sys
import tempfile
import time
import uuid

ROOT = Path(__file__).resolve().parents[1]


def inventory(root):
    """Dichiara i file misurati senza trasformarli in copertura globale."""
    import re
    files = sorted(p.relative_to(root).as_posix() for base in ('lisp', 'modules')
                   for p in (root / base).rglob('*.el'))
    selected = sorted(set(re.findall(r'"((?:lisp|modules)/[^"\n]+\.el)"',
                                    (root / 'test/gdev-coverage.el').read_text())))
    if not selected or set(selected) - set(files):
        raise RuntimeError('Perimetro di copertura assente o fuori dalle sorgenti')
    return {'production_files': len(files), 'instrumented_files': selected,
            'not_instrumented_files': sorted(set(files) - set(selected)),
            'global_line_coverage_measured': False,
            'meaning': 'La copertura delle righe vale solo per i file strumentati; le altre prove funzionali restano distinte.'}


def coverage_functions(root):
    """Esegui tutte le entrate pubbliche dichiarate dal misuratore Lisp."""
    import re
    names = re.findall(r'^\(defun gdev-coverage-([a-z][a-z0-9-]*)\s+\(\s*\)',
                       (root / 'test/gdev-coverage.el').read_text(), re.MULTILINE)
    if not names or len(set(names)) != len(names):
        raise RuntimeError('Entrate di copertura assenti o duplicate')
    return names


def snapshot(destination):
    """Include il lavoro corrente, senza bytecode/cache o file privati."""
    subprocess.run(['git', 'clone', '--quiet', '--shared', '--no-hardlinks', '--no-checkout',
                    str(ROOT), str(destination)], check=True)
    # Conserva la base Git per i comandi della prova, senza scrivere l'albero
    # di HEAD sopra il quale andrebbe risolto ogni cambio di tipo e percorso.
    subprocess.run(['git', '-C', str(destination), 'read-tree', 'HEAD'], check=True)
    names = subprocess.check_output(['git', '-C', str(ROOT), 'ls-files', '-z', '--cached', '--others', '--exclude-standard']).split(b'\0')
    digest = hashlib.sha256()
    for raw in sorted(set(filter(None, names))):
        name = Path(os.fsdecode(raw))
        source, target = ROOT / name, destination / name
        # L'indice può elencare figli di una cartella sostituita da un link.
        if any((ROOT / parent).is_symlink() or (destination / parent).is_symlink()
               for parent in reversed(name.parents)):
            continue
        try:
            mode = source.lstat().st_mode
        except (FileNotFoundError, NotADirectoryError):
            continue
        if stat.S_ISDIR(mode):
            continue
        if not (stat.S_ISREG(mode) or stat.S_ISLNK(mode)):
            raise RuntimeError(f'Sorgente non regolare: {name}')
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, target, follow_symlinks=False)
        mode = target.lstat().st_mode
        content = os.fsencode(os.readlink(target)) if stat.S_ISLNK(mode) else target.read_bytes()
        digest.update(raw + b'\0' + str(stat.S_IFMT(mode) | stat.S_IMODE(mode)).encode()
                      + b'\0' + hashlib.sha256(content).digest())
    return digest.hexdigest()


def grammar_source(env):
    """Risolvi la cache richiesta, prima di sostituire lo stato del processo."""
    if env.get('GDEV_TEST_GRAMMARS'):
        return Path(env['GDEV_TEST_GRAMMARS']).expanduser().resolve()
    state = Path(env.get('GDEV_STATE_DIR') or
                 str(Path(env.get('XDG_STATE_HOME') or '~/.local/state') / 'gdev-emacs')).expanduser()
    if env.get('GDEV_PROFILE'):
        state = state / 'profiles' / env['GDEV_PROFILE']
    return (state / 'tree-sitter').resolve()


def copy_grammars(source, destination):
    """Copia librerie e query grammaticali, senza attraversare cartelle collegate."""
    copied = 0
    if source.is_dir():
        for library in source.iterdir():
            if library.suffix in {'.so', '.dylib', '.dll'} and library.is_file():
                destination.mkdir(parents=True, exist_ok=True)
                shutil.copy2(library, destination / library.name)
                copied += 1
        queries = source / 'queries'
        if queries.is_dir() and not queries.is_symlink():
            for directory, subdirectories, files in os.walk(queries, followlinks=False):
                directory = Path(directory)
                subdirectories[:] = [name for name in subdirectories if not (directory / name).is_symlink()]
                for name in files:
                    query = directory / name
                    if query.suffix == '.scm' and query.is_file():
                        target = destination / query.relative_to(source)
                        target.parent.mkdir(parents=True, exist_ok=True)
                        shutil.copy2(query, target)
    return copied


def _process_table():
    """Leggi solo identità e parentela POSIX, senza cercare processi per nome."""
    result = subprocess.run(['/bin/ps', '-axo', 'pid=,ppid=,pgid=,stat=,lstart='],
                            check=True, text=True, stdout=subprocess.PIPE,
                            stderr=subprocess.PIPE, timeout=5)
    rows = {}
    for line in result.stdout.splitlines():
        fields = line.split(None, 4)
        if len(fields) == 5:
            pid, parent, group, state, born = fields
            rows[int(pid)] = dict(parent=int(parent), group=int(group), state=state, born=born)
    return rows


def _owned_processes(process, known, sessions, include_sessions=False):
    """Conserva i discendenti osservati e ritrova gli orfani delle loro sessioni."""
    rows = _process_table()
    session_ids = {}

    def session(pid):
        if pid not in session_ids:
            try:
                session_ids[pid] = os.getsid(pid)
            except OSError:
                session_ids[pid] = None
        return session_ids[pid]

    owned = {pid for pid, identity in known.items()
             if pid in rows and rows[pid]['born'] == identity['born']
             and session(pid) == identity['session']}
    if process.returncode is None and process.pid in rows:
        owned.add(process.pid)
    valid_sessions = {sid for sid in sessions
                      if sid not in rows or sid not in known
                      or rows[sid]['born'] == known[sid]['born']}
    changed = True
    while changed:
        changed = False
        for pid, row in rows.items():
            if (pid in owned or row['parent'] in owned
                    or (include_sessions and session(pid) in valid_sessions)):
                sid = session(pid)
                if sid is None:
                    continue
                if pid not in owned:
                    owned.add(pid)
                    changed = True
                if sid not in sessions:
                    sessions.add(sid)
                    valid_sessions.add(sid)
                    changed = True
                known[pid] = dict(born=row['born'], session=sid, group=row['group'])
    return {pid: known[pid] for pid in owned if not rows[pid]['state'].startswith('Z')}


def _signal_owned(owned, signum):
    """Segnala soltanto gruppi ancora appartenenti ai processi osservati."""
    groups = set()
    for pid, identity in owned.items():
        try:
            if os.getsid(pid) == identity['session'] and os.getpgid(pid) == identity['group']:
                groups.add(identity['group'])
        except ProcessLookupError:
            pass
    for group in groups:
        if group == os.getpgrp():
            raise RuntimeError('Il gruppo del runner non può essere terminato come figlio')
        try:
            os.killpg(group, signum)
        except ProcessLookupError:
            pass


def _stop_owned(process, known, sessions):
    """Dai tempo alla chiusura cooperativa, poi raccogli tutti i figli osservati."""
    stopped = set()
    for signum, grace in ((signal.SIGINT, 2), (signal.SIGTERM, 1), (signal.SIGKILL, 2)):
        owned = _owned_processes(process, known, sessions, include_sessions=True)
        if not owned:
            break
        stopped.update(set(owned) - {process.pid})
        _signal_owned(owned, signum)
        deadline = time.monotonic() + grace
        while time.monotonic() < deadline:
            process.poll()  # Raccoglie il figlio diretto anche dopo l'uscita del leader.
            if not _owned_processes(process, known, sessions, include_sessions=True):
                break
            time.sleep(0.05)
    process.wait(timeout=2)
    if _owned_processes(process, known, sessions, include_sessions=True):
        raise RuntimeError('Un processo della qualificazione non è stato arrestato')
    return sorted(stopped)


def execute_command(command, *, cwd, env, stdout, stderr, timeout):
    """Esegui un passo e chiudi la sua discendenza prima di archiviare gli esiti."""
    posix = os.name == 'posix'
    if posix:
        _process_table()  # Se il controllo non è disponibile, non avviare figli.
    process = subprocess.Popen(command, cwd=cwd, env=env, stdout=stdout, stderr=stderr,
                               start_new_session=posix)
    known, sessions = {}, {process.pid}
    deadline = time.monotonic() + timeout
    try:
        while True:
            if posix:
                _owned_processes(process, known, sessions)
            status = process.poll()
            if status is not None:
                break
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                raise subprocess.TimeoutExpired(command, timeout)
            try:
                status = process.wait(timeout=min(1, remaining))
                break
            except subprocess.TimeoutExpired:
                pass
    except BaseException:
        if posix:
            _stop_owned(process, known, sessions)
        else:
            process.kill()
            process.wait()
        raise
    result = subprocess.CompletedProcess(command, status)
    if posix:
        result.terminated_descendants = _stop_owned(process, known, sessions)
    else:
        result.terminated_descendants = []
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, default=ROOT / '.gdev/assurance/reports/distribution-verification')
    parser.add_argument('--inventory-only', action='store_true')
    parser.add_argument('--mode', choices=('qualification', 'ci-functional'), default='qualification',
                        help='Qualificazione sul banco dedicato (predefinita) o CI funzionale con tempi riportati')
    args = parser.parse_args()
    archive = args.output.resolve()
    archive.mkdir(parents=True, exist_ok=True)
    output = archive / ('run-' + uuid.uuid4().hex)
    output.mkdir()
    timing_policy = 'report' if args.mode == 'ci-functional' else 'strict'
    report = {'schema_version': 2, 'checks': [], 'ok': False, 'status': 'RUNNING',
              'mode': 'inventory' if args.inventory_only else args.mode,
              'timing_policy': timing_policy, 'functional_ok': False,
              'performance_ok': None, 'performance_qualified': False,
              'evidence': str(output),
              'environment': {'system': platform.system(), 'release': platform.release(),
                              'machine': platform.machine(), 'host': platform.node(),
                              'python': sys.version},
              'performance_scope': 'Banco Mac dedicato; soglie 3/5/3 obbligatorie' if timing_policy == 'strict'
                                   else 'CI condivisa; tempi e violazioni non qualificano le prestazioni'}
    # Anche un arresto prima del finally deve invalidare il vecchio successo.
    (archive / 'result.json').write_text(json.dumps(report, indent=2) + '\n')
    try:
        if args.inventory_only:
            report['coverage_scope'] = inventory(ROOT)
            report['status'] = 'INVENTORY_ONLY'
            return 0
        with tempfile.TemporaryDirectory(prefix='gdev-distribution-') as temporary:
            temporary = Path(temporary)
            root = temporary / 'checkout'
            report['source_digest'] = snapshot(root)
            report['coverage_scope'] = inventory(root)
            report['coverage_functions'] = coverage_functions(root)
            state, user = temporary / 'state', temporary / 'user'
            (user / 'snippets').mkdir(parents=True)
            env = dict(os.environ, GDEV_STATE_DIR=str(state), GDEV_USER_DIR=str(user))
            for name in ('GDEV_PROFILE', 'GDEV_DEBUG', 'GDEV_STARTUP_CHECK_DIR',
                         'GDEV_STARTUP_REQUIRE_WORKBENCH', 'GDEV_STARTUP_REQUIRE_GRAPHICAL'):
                env.pop(name, None)
            existing = grammar_source(os.environ)
            report['grammar_source'] = str(existing)
            report['copied_grammars'] = copy_grammars(existing, state / 'tree-sitter')
            env['GDEV_TEST_GRAMMARS'] = str(state / 'tree-sitter')
            env['GDEV_APPLICATIONS_DIR'] = str(temporary / 'Applications')
            def run(name, command, timeout=900, defer_failure=False):
                start = time.monotonic()
                row = {'name': name, 'command': command, 'exit': None, 'status': 'FAILED'}
                try:
                    with (output / (name + '.log')).open('w') as log:
                        result = execute_command(command, cwd=root, env=env, stdout=log,
                                                 stderr=subprocess.STDOUT, timeout=timeout)
                    stopped = getattr(result, 'terminated_descendants', [])
                    row.update(exit=result.returncode,
                               status='PASSED' if result.returncode == 0 and not stopped else 'FAILED')
                    if stopped:
                        row['terminated_descendants'] = stopped
                        row['error'] = 'Il comando è terminato prima dei figli; i processi residui sono stati arrestati'
                except KeyboardInterrupt:
                    row.update(error='Esecuzione annullata', status='CANCELLED')
                    raise
                except (OSError, subprocess.SubprocessError) as error:
                    row.update(error=str(error), status='TIMED_OUT' if isinstance(error, subprocess.TimeoutExpired) else 'FAILED')
                    raise
                finally:
                    row['seconds'] = round(time.monotonic() - start, 3)
                    report['checks'].append(row)
                    print(json.dumps(row), flush=True)
                if getattr(result, 'terminated_descendants', []) or (result.returncode and not defer_failure):
                    raise RuntimeError(f'{name} fallito: {output / (name + ".log")}')
                return result
            # Il passo formale riceve uno stato vuoto. La preparazione deve
            # essere reale anche senza una cache grammaticale da riusare.
            run('sync', ['./bin/gdev', 'sync', '--no-docs'])
            run('environment', ['./bin/gdev', 'info'], timeout=60)
            report['emacs_info'] = (output / 'environment.log').read_text()
            run('native', ['./bin/gdev', 'compile', '--native', '-w'])
            # I nuovi percorsi devono funzionare anche dagli ELN preparati,
            # prima che Edebug sostituisca le funzioni con quelle strumentate.
            selector = r"^gdev-test-\(?:module-processes-\|sensitive-files-\|core-sensitive-aliases-\|native-check-\|compile-reuses-\)"
            native_probe = """(progn
              (require 'gdev-flymake) (require 'gdev-native-check)
              (dolist (symbol '(gdev-flymake-start gdev-sensitive-file-p gdev-native-check-run gdev-native-prepare-run))
                (unless (and (subrp (symbol-function symbol))
                             (subr-native-elisp-p (symbol-function symbol)))
                  (error "Percorso non caricato da ELN: %%s" symbol)))
              (ert-run-tests-batch-and-exit %s))""" % json.dumps(selector)
            run('native-integrations', ['./bin/gdev', 'emacs', '--batch', '-Q',
                '-l', 'early-init.el', '-l', 'test/gdev-test.el', '--eval', native_probe])
            for function in report['coverage_functions']:
                run('coverage-' + function, ['./bin/gdev', 'emacs', '--batch', '-Q', '-l', 'early-init.el',
                    '-l', 'test/gdev-test.el', '-l', 'test/gdev-coverage.el', '-f', 'gdev-coverage-' + function])
            run('workbench', ['./bin/gdev', 'bench', 'flussi'], timeout=180)
            if sys.platform == 'darwin':
                gui_result = run('gui', [sys.executable, 'test/gdev-gui-startup-test.py', '--require',
                    '--timing-policy', timing_policy, '--build-state', str(state),
                    '--output', str(output / 'gui')], timeout=300, defer_failure=True)
                # Conserva anche le violazioni di un tentativo strict fallito.
                # Timeout e annullamenti mantengono l'esito originale; il manifesto
                # archivia comunque i riscontri grezzi, anche parziali o corrotti.
                reports = list((output / 'gui').glob('run-*/report.json'))
                if len(reports) == 1:
                    gui = json.loads(reports[0].read_text())
                    if (not isinstance(gui, dict) or not isinstance(gui.get('runs'), list)
                            or any(not isinstance(row, dict) or not isinstance(row.get('entry'), str)
                                   or not isinstance(row.get('warm'), dict)
                                   for row in gui['runs'])):
                        raise RuntimeError('Schema della ricevuta GUI non valido')
                    report['gui'] = gui
                    report['performance_ok'] = gui.get('performance_ok')
                gui = report.get('gui', {})
                if (gui.get('timing_policy') != timing_policy or gui.get('functional_ok') is not True
                        or gui.get('limits_seconds') != {'init': 3.0, 'ready': 5.0, 'warm': 3.0}
                        or sorted(row.get('entry', '') for row in gui.get('runs', [])) != ['explicit', 'standard']
                        or any(row.get('functional_ok') is not True
                               or row.get('warm', {}).get('functional_ok') is not True
                               for row in gui.get('runs', []))
                        or not isinstance(gui.get('performance_ok'), bool)
                        or gui.get('performance_qualified') is not (timing_policy == 'strict' and gui.get('performance_ok') is True)):
                    raise RuntimeError('Ricevuta GUI incompleta o incompatibile con la modalità richiesta')
                report['functional_ok'] = True
                if gui_result.returncode or (timing_policy == 'strict' and gui.get('performance_ok') is not True):
                    raise RuntimeError('Qualificazione GUI fallita; tempi e violazioni conservati nel rapporto')
            else:
                report['gui'] = {'status': 'NOT_APPLICABLE', 'reason': 'Ingresso AppKit specifico di macOS; GUI non attestata su altre piattaforme'}
            report['functional_ok'] = True
            report['performance_qualified'] = timing_policy == 'strict' and sys.platform == 'darwin'
            report['ok'] = True
            report['status'] = 'FUNCTIONAL_PASSED' if args.mode == 'ci-functional' else 'PASSED'
        return 0
    except KeyboardInterrupt:
        report['status'] = 'CANCELLED'
        report['error'] = 'Qualificazione annullata'
        raise
    except (OSError, ValueError, subprocess.SubprocessError, RuntimeError) as error:
        report['status'] = 'FAILED'
        report['error'] = str(error)
        print(error, file=sys.stderr)
        return 1
    finally:
        # I tentativi precedenti conservano anche i dettagli del guasto.
        report['artifacts'] = [
            {'path': path.relative_to(archive).as_posix(),
             'sha256': hashlib.sha256(path.read_bytes()).hexdigest(), 'bytes': path.stat().st_size}
            for path in sorted(output.rglob('*')) if path.is_file() and not path.is_symlink()
            and path != output / 'result.json'
        ]
        payload = json.dumps(report, indent=2) + '\n'
        (output / 'result.json').write_text(payload)
        pending = archive / ('result-' + output.name + '.tmp')
        pending.write_text(payload)
        pending.replace(archive / 'result.json')


if __name__ == '__main__':
    sys.exit(main())
