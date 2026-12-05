"""Contratti del runner completo: copia verificata, isolamento ed esiti reali."""

# SPDX-License-Identifier: GPL-3.0-or-later

import importlib.util
import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import sys
import tempfile
import time
from types import SimpleNamespace
import unittest
from unittest.mock import patch


sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("gdev_distribution", Path(__file__).with_name("gdev-distribution-test.py"))
runner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(runner)


class DistributionRunnerContracts(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory(prefix="gdev-distribution-contract-")
        self.addCleanup(temporary.cleanup)
        self.directory = Path(temporary.name).resolve()
        self.source = self.directory / "source"
        self.make_sources(self.source)
        self.output = self.directory / "output"

    def make_sources(self, root):
        (root / "lisp").mkdir(parents=True)
        (root / "modules").mkdir()
        (root / "test").mkdir()
        (root / "lisp/core.el").write_text("(provide 'core)\n")
        (root / "test/gdev-coverage.el").write_text(
            '(defun gdev-coverage-first () (measure "lisp/core.el"))\n'
            '(defun gdev-coverage-second () (measure "lisp/core.el"))\n')

    def git(self, *arguments):
        return subprocess.run(["git", "-c", "core.hooksPath=/dev/null", "-C", str(self.source), *arguments],
                              check=True, capture_output=True, text=True)

    def init_git(self):
        self.git("init", "-q")
        self.git("config", "user.name", "Prova")
        self.git("config", "user.email", "prova@example.org")
        self.git("add", ".")
        self.git("commit", "-qm", "Sorgenti della prova")

    def fake_snapshot(self, destination):
        self.make_sources(destination)
        return "f" * 64

    def worker_command(self, name, *, resist=False, normal_exit=False, new_session=True):
        """Un leader CLI e un worker shell, anche in una sessione separata."""
        leader_pid = self.directory / (name + "-leader.pid")
        worker_pid = self.directory / (name + "-worker.pid")
        worker = ("trap '' INT TERM; " if resist else "")
        worker += 'printf "%s" "$$" > "$GDEV_WORKER_TEST_PID"; sleep 60'
        script = self.directory / (name + ".py")
        script.write_text(
            "import os,pathlib,signal,subprocess,sys,time\n"
            "signal.signal(signal.SIGINT, lambda *_: sys.exit(0))\n"
            + "options=" + ("dict(start_new_session=True)" if new_session else "dict(preexec_fn=os.setpgrp)") + "\n"
            + "worker=subprocess.Popen(['/bin/sh','-c'," + repr(worker) + "], env=dict(os.environ, GDEV_WORKER_TEST_PID="
            + repr(str(worker_pid)) + "), **options)\n"
            + "pathlib.Path(" + repr(str(leader_pid)) + ").write_text(str(os.getpid()))\n"
            + "while not pathlib.Path(" + repr(str(worker_pid)) + ").exists(): time.sleep(.01)\n"
            + ("time.sleep(.2)\n" if normal_exit else "time.sleep(60)\n"))
        return [sys.executable, str(script)], leader_pid, worker_pid

    def assert_fixture_stopped(self, *files):
        for path in files:
            self.assertTrue(path.is_file())
            pid = int(path.read_text())
            deadline = time.monotonic() + 2
            while pid in runner._process_table() and time.monotonic() < deadline:
                time.sleep(.05)
            self.assertNotIn(pid, runner._process_table(), "Il processo della prova deve essere raccolto")

    def cleanup_fixture(self, *files):
        for path in files:
            if path.is_file():
                pid = int(path.read_text())
                try:
                    os.kill(pid, signal.SIGKILL)
                except ProcessLookupError:
                    pass
                try:
                    os.waitpid(pid, 0)
                except ChildProcessError:
                    pass

    def invoke(self, *arguments):
        with patch.object(runner, "ROOT", self.source), patch.object(
                sys, "argv", ["gdev-distribution-test.py", "--output", str(self.output), *arguments]):
            status = runner.main()
        return status, json.loads((self.output / "result.json").read_text())

    def test_snapshot_fingerprints_the_copied_bytes_despite_concurrent_source_edits(self):
        self.init_git()
        core = self.source / "lisp/core.el"
        original = core.read_bytes()
        copy = shutil.copy2

        def copy_then_edit(source, target, **options):
            result = copy(source, target, **options)
            if source == core:
                core.write_text("(error \"Modifica concorrente dopo la copia\")\n")
            return result

        with patch.object(runner, "ROOT", self.source):
            with patch.object(runner.shutil, "copy2", side_effect=copy_then_edit):
                changed = runner.snapshot(self.directory / "snapshot-1")
            core.write_bytes(original)
            stable = runner.snapshot(self.directory / "snapshot-2")
        self.assertEqual(changed, stable)
        self.assertEqual(original, (self.directory / "snapshot-1/lisp/core.el").read_bytes())

    @unittest.skipUnless(os.name == "posix", "Permessi eseguibili POSIX")
    def test_snapshot_distinguishes_executable_modes(self):
        self.init_git()
        core = self.source / "lisp/core.el"
        with patch.object(runner, "ROOT", self.source):
            before = runner.snapshot(self.directory / "before")
            core.chmod(core.stat().st_mode | 0o100)
            after = runner.snapshot(self.directory / "after")
        self.assertNotEqual(before, after)

    def test_snapshot_keeps_renames_and_deletions_with_the_git_baseline(self):
        deleted = self.source / "lisp/deleted.el"
        deleted.write_text(";; file to delete\n")
        (self.source / ".gitignore").write_text("*.elc\n")
        self.init_git()
        original = self.source / "lisp/core.el"
        renamed = original.with_name("new name.el")
        original.rename(renamed)
        deleted.unlink()
        renamed.with_suffix(".elc").write_bytes(b"bytecode ignored")
        copy = self.directory / "snapshot"
        with patch.object(runner, "ROOT", self.source):
            runner.snapshot(copy)
        self.assertEqual((copy / renamed.relative_to(self.source)).read_bytes(), renamed.read_bytes())
        for absent in (original, deleted, renamed.with_suffix(".elc")):
            self.assertFalse((copy / absent.relative_to(self.source)).exists())
        for arguments in (("rev-parse", "HEAD"), ("status", "--porcelain")):
            self.assertEqual(self.git(*arguments).stdout, subprocess.check_output(
                ["git", "-C", str(copy), *arguments], text=True))

    def test_snapshot_copies_working_tree_file_and_directory_replacements(self):
        directory = self.source / "was-directory"
        directory.mkdir()
        tracked = directory / "tracked"
        tracked.write_text("old child\n")
        regular = self.source / "was-file"
        regular.write_text("old file\n")
        self.init_git()
        tracked.unlink()
        directory.rmdir()
        directory.write_text("new file\n")
        regular.unlink()
        regular.mkdir()
        (regular / "new-child").write_text("new child\n")
        copy = self.directory / "snapshot"
        with patch.object(runner, "ROOT", self.source):
            runner.snapshot(copy)
        self.assertEqual("new file\n", (copy / "was-directory").read_text())
        self.assertEqual("new child\n", (copy / "was-file/new-child").read_text())

    def test_snapshot_preserves_symlink_without_copying_tracked_descendants(self):
        directory = self.source / "linked"
        directory.mkdir()
        tracked = directory / "tracked"
        tracked.write_text("former tracked file\n")
        self.init_git()
        tracked.unlink()
        directory.rmdir()
        outside = self.directory / "outside"
        outside.mkdir()
        external = outside / "tracked"
        external.write_text("external file\n")
        directory.symlink_to(outside, target_is_directory=True)
        first_copy = self.directory / "first"
        second_copy = self.directory / "second"
        with patch.object(runner, "ROOT", self.source):
            before = runner.snapshot(first_copy)
            external.write_text("external file changed after capture\n")
            after = runner.snapshot(second_copy)
        self.assertEqual(before, after)
        self.assertEqual(outside, (first_copy / "linked").readlink())
        self.assertEqual(outside, (second_copy / "linked").readlink())
        self.assertEqual("external file changed after capture\n", external.read_text())

    def test_grammar_cache_selection_keeps_profiles_and_ignores_recursive_links(self):
        base = self.directory / "state"
        grammar = base / "profiles/laboratorio/tree-sitter/core.so"
        grammar.parent.mkdir(parents=True)
        grammar.write_bytes(b"grammatica")
        (grammar.parent / "recursive").symlink_to(grammar.parent, target_is_directory=True)
        (grammar.parent / "not-a-library.txt").write_text("stato da non copiare")
        queries = grammar.parent / "queries/c"
        queries.mkdir(parents=True)
        (queries / "highlights.scm").write_text("(identifier) @variable\n")
        (queries / "recursive").symlink_to(grammar.parent, target_is_directory=True)
        env = {"GDEV_STATE_DIR": str(base), "GDEV_PROFILE": "laboratorio"}
        self.assertEqual(grammar.parent, runner.grammar_source(env))
        override = self.directory / "explicit"
        self.assertEqual(override, runner.grammar_source(dict(env, GDEV_TEST_GRAMMARS=str(override))))
        destination = self.directory / "copied"
        self.assertEqual(1, runner.copy_grammars(grammar.parent, destination))
        self.assertEqual(["core.so", "queries/c/highlights.scm"],
                         sorted(path.relative_to(destination).as_posix()
                                for path in destination.rglob("*") if path.is_file()))

    def test_coverage_discovers_new_public_entries_and_rejects_duplicates(self):
        path = self.source / "test/gdev-coverage.el"
        original = path.read_text()
        path.write_text(original + '(defun gdev-coverage-added () (measure "lisp/core.el"))\n')
        self.assertEqual(["first", "second", "added"], runner.coverage_functions(self.source))
        path.write_text(original + '(defun gdev-coverage-first () nil)\n')
        with self.assertRaisesRegex(RuntimeError, "duplicate"):
            runner.coverage_functions(self.source)

    def test_failed_attempt_logs_and_receipts_survive_the_next_attempt(self):
        with patch.object(runner, "snapshot", side_effect=self.fake_snapshot), \
                patch.object(runner, "execute_command", return_value=SimpleNamespace(returncode=7)):
            first_status, first = self.invoke()
            first_result = Path(first["evidence"]) / "result.json"
            saved = first_result.read_bytes()
            first_log = Path(first["evidence"]) / "sync.log"
            second_status, second = self.invoke()
        self.assertEqual((1, 1), (first_status, second_status))
        self.assertNotEqual(first["evidence"], second["evidence"])
        self.assertEqual(saved, first_result.read_bytes())
        self.assertTrue(first_log.is_file())
        self.assertEqual("sync.log", Path(first["artifacts"][0]["path"]).name)
        self.assertEqual(runner.hashlib.sha256(first_log.read_bytes()).hexdigest(),
                         first["artifacts"][0]["sha256"])
        self.assertEqual(second, json.loads((self.output / "result.json").read_text()))

    def test_failed_inventory_replaces_a_previous_success_report(self):
        self.output.mkdir()
        (self.output / "result.json").write_text('{"ok": true, "status": "PASSED"}')
        (self.source / "test/gdev-coverage.el").write_text("nessuna sorgente strumentata\n")
        status, report = self.invoke("--inventory-only")
        self.assertEqual(1, status)
        self.assertFalse(report["ok"])
        self.assertEqual("FAILED", report["status"])
        self.assertIn("Perimetro di copertura", report["error"])

    def test_inventory_is_not_a_successful_qualification(self):
        status, report = self.invoke("--inventory-only")
        self.assertEqual(0, status)
        self.assertEqual("INVENTORY_ONLY", report["status"])
        self.assertFalse(report["ok"])
        self.assertEqual([], report["checks"])

    def test_qualification_prepares_isolated_state_and_uses_the_same_emacs_selector(self):
        original_state = self.directory / "original-state"
        grammar = original_state / "profiles/laboratorio/tree-sitter/core.so"
        grammar.parent.mkdir(parents=True)
        grammar.write_bytes(b"grammatica")
        calls = []

        def execute(command, **options):
            calls.append((command, options["cwd"], dict(options["env"])))
            env = options["env"]
            self.assertNotIn("GDEV_PROFILE", env)
            self.assertNotIn("GDEV_STARTUP_CHECK_DIR", env)
            self.assertNotEqual(str(original_state), env["GDEV_STATE_DIR"])
            self.assertEqual(str(Path(env["GDEV_STATE_DIR"]) / "tree-sitter"), env["GDEV_TEST_GRAMMARS"])
            self.assertEqual(b"grammatica", (Path(env["GDEV_TEST_GRAMMARS"]) / "core.so").read_bytes())
            return SimpleNamespace(returncode=0)

        environment = dict(GDEV_STATE_DIR=str(original_state), GDEV_PROFILE="laboratorio",
                           GDEV_STARTUP_CHECK_DIR=str(self.directory / "unrelated-receipts"))
        with patch.object(runner, "snapshot", side_effect=self.fake_snapshot), \
                patch.object(runner, "execute_command", side_effect=execute), \
                patch.object(sys, "platform", "linux"), patch.dict(os.environ, environment):
            # Non usare un eventuale override reale ereditato dalla macchina.
            os.environ.pop("GDEV_TEST_GRAMMARS", None)
            status, report = self.invoke()
        self.assertEqual(0, status)
        self.assertTrue(report["ok"])
        self.assertEqual(["./bin/gdev", "sync", "--no-docs"], calls[0][0])
        coverage = [command for command, _, _ in calls if "test/gdev-coverage.el" in command]
        self.assertEqual(2, len(coverage))
        self.assertEqual(["first", "second"], report["coverage_functions"])
        self.assertTrue(all(command[:2] == ["./bin/gdev", "emacs"] for command in coverage))
        self.assertEqual(1, len({root for _, root, _ in calls}))
        self.assertFalse(calls[0][1].exists(), "La copia isolata va rimossa dopo le prove")
        self.assertEqual(b"grammatica", grammar.read_bytes())

    def test_timeout_records_the_failed_attempt_and_stops_the_campaign(self):
        with patch.object(runner, "snapshot", side_effect=self.fake_snapshot), \
                patch.object(runner, "execute_command", side_effect=subprocess.TimeoutExpired("sync", 900)) as execute:
            status, report = self.invoke()
        self.assertEqual(1, status)
        self.assertFalse(report["ok"])
        self.assertEqual("TIMED_OUT", report["checks"][0]["status"])
        self.assertIsNone(report["checks"][0]["exit"])
        self.assertEqual(1, execute.call_count)

    def invoke_gui_campaign(self, *, mode=None, performance_ok=False, functional_ok=True,
                            missing=False, policy_override=None, exit_override=None, malformed=None,
                            interrupted=False):
        calls = []
        def execute(command, **options):
            calls.append(command)
            if 'test/gdev-gui-startup-test.py' in command:
                policy = command[command.index('--timing-policy') + 1]
                target = Path(command[command.index('--output') + 1]) / 'run-fixture'
                target.mkdir(parents=True)
                gui = {'timing_policy': policy_override or policy,
                       'functional_ok': functional_ok, 'performance_ok': performance_ok,
                       'performance_qualified': policy == 'strict' and performance_ok and functional_ok,
                       'limits_seconds': {'init': 3, 'ready': 5, 'warm': 3},
                       'runs': [{'entry': entry, 'functional_ok': functional_ok,
                                 'warm': {'functional_ok': functional_ok},
                                 'budget_failures': [{'measurement': 'init', 'seconds': 4, 'limit': 3}]}
                                for entry in ('explicit', 'standard')]}
                if not missing:
                    (target / 'report.json').write_text(json.dumps(gui if malformed is None else malformed))
                if interrupted:
                    raise KeyboardInterrupt
                status = 0 if functional_ok and (policy == 'report' or performance_ok) else 1
                return SimpleNamespace(returncode=status if exit_override is None else exit_override)
            return SimpleNamespace(returncode=0)
        with patch.object(runner, 'snapshot', side_effect=self.fake_snapshot), \
                patch.object(runner, 'execute_command', side_effect=execute), \
                patch.object(sys, 'platform', 'darwin'):
            status, report = self.invoke(*(['--mode', mode] if mode else []))
        return status, report, calls

    def test_default_qualification_keeps_timing_failures_and_functional_success_separate(self):
        with patch.dict(os.environ, {'CI': 'true'}):
            status, report, calls = self.invoke_gui_campaign()
        self.assertEqual(1, status)
        self.assertEqual('qualification', report['mode'])
        self.assertEqual('strict', report['timing_policy'])
        self.assertTrue(report['functional_ok'])
        self.assertFalse(report['performance_ok'])
        self.assertFalse(report['performance_qualified'])
        self.assertFalse(report['ok'])
        self.assertEqual('FAILED', report['status'])
        self.assertTrue(report['gui']['runs'][0]['budget_failures'])

    def test_ci_functional_retains_violations_without_claiming_qualification(self):
        status, report, calls = self.invoke_gui_campaign(mode='ci-functional')
        self.assertEqual(0, status)
        self.assertEqual('FUNCTIONAL_PASSED', report['status'])
        self.assertTrue(report['functional_ok'])
        self.assertFalse(report['performance_ok'])
        self.assertFalse(report['performance_qualified'])
        self.assertTrue(report['gui']['runs'][0]['budget_failures'])
        self.assertEqual(['sync', 'environment', 'native', 'native-integrations',
                          'coverage-first', 'coverage-second', 'workbench', 'gui'],
                         [row['name'] for row in report['checks']])

    def test_only_full_strict_success_qualifies_gui_performance(self):
        for mode in ('qualification', 'ci-functional'):
            with self.subTest(mode=mode):
                status, report, _ = self.invoke_gui_campaign(mode=mode, performance_ok=True)
                self.assertEqual(0, status)
                self.assertTrue(report['performance_ok'])
                self.assertEqual(mode == 'qualification', report['performance_qualified'])

    def test_ci_functional_rejects_missing_invalid_or_failed_gui_receipts(self):
        for options in ({'missing': True}, {'functional_ok': False}, {'policy_override': 'strict'},
                        {'exit_override': 7}, {'malformed': []}, {'malformed': {'runs': None}},
                        {'malformed': {'runs': [False]}}, {'malformed': {'runs': [{'warm': []}]}},
                        {'malformed': {'runs': [{'entry': None, 'warm': {}},
                                               {'entry': 'standard', 'warm': {}}]}}):
            with self.subTest(options=options):
                status, report, _ = self.invoke_gui_campaign(mode='ci-functional', **options)
                self.assertEqual(1, status)
                self.assertFalse(report['ok'])
                self.assertFalse(report['performance_qualified'])

    def test_non_macos_cannot_attest_gui_performance(self):
        with patch.object(runner, 'snapshot', side_effect=self.fake_snapshot), \
                patch.object(runner, 'execute_command', return_value=SimpleNamespace(returncode=0)), \
                patch.object(sys, 'platform', 'linux'):
            status, report = self.invoke()
        self.assertEqual(0, status)
        self.assertIsNone(report['performance_ok'])
        self.assertFalse(report['performance_qualified'])
        self.assertEqual('NOT_APPLICABLE', report['gui']['status'])

    def test_interruption_with_a_partial_gui_report_preserves_cancellation(self):
        with self.assertRaises(KeyboardInterrupt):
            self.invoke_gui_campaign(mode='ci-functional', malformed=[], interrupted=True)
        report = json.loads((self.output / 'result.json').read_text())
        self.assertEqual('CANCELLED', report['status'])
        self.assertFalse(report['ok'])
        self.assertFalse(report['performance_qualified'])
        self.assertTrue(any(row['path'].endswith('/report.json') for row in report['artifacts']))

    def test_nonzero_exit_is_not_relabelled_as_a_completed_qualification(self):
        with patch.object(runner, "snapshot", side_effect=self.fake_snapshot), \
                patch.object(runner, "execute_command", side_effect=[SimpleNamespace(returncode=0),
                                                                    SimpleNamespace(returncode=0),
                                                                    SimpleNamespace(returncode=7)]) as execute:
            status, report = self.invoke()
        self.assertEqual(1, status)
        self.assertEqual(["PASSED", "PASSED", "FAILED"], [row["status"] for row in report["checks"]])
        self.assertEqual(7, report["checks"][-1]["exit"])
        self.assertEqual(3, execute.call_count)

    @unittest.skipUnless(os.name == "posix", "Gruppi e sessioni POSIX")
    def test_real_timeout_stops_workers_after_the_leader_exits_on_interrupt(self):
        command, leader, worker = self.worker_command("timeout", resist=True)
        sibling = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(60)"])
        try:
            with self.assertRaises(subprocess.TimeoutExpired):
                runner.execute_command(command, cwd=self.directory, env=dict(os.environ),
                                       stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT, timeout=.5)
            self.assert_fixture_stopped(leader, worker)
            self.assertIsNone(sibling.poll(), "La chiusura non deve toccare altre istanze")
        finally:
            self.cleanup_fixture(leader, worker)
            sibling.terminate()
            sibling.wait(timeout=5)

    @unittest.skipUnless(os.name == "posix", "Gruppi e sessioni POSIX")
    def test_normal_exit_preserves_returncode_and_reports_stopped_residual_workers(self):
        command, leader, worker = self.worker_command("residual", normal_exit=True, new_session=False)
        try:
            result = runner.execute_command(command, cwd=self.directory, env=dict(os.environ),
                                            stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT, timeout=5)
            self.assertEqual(0, result.returncode)
            self.assertIn(int(worker.read_text()), result.terminated_descendants)
            self.assert_fixture_stopped(leader, worker)
        finally:
            self.cleanup_fixture(leader, worker)

    @unittest.skipUnless(os.name == "posix", "Gruppi e sessioni POSIX")
    def test_keyboard_interrupt_is_preserved_after_real_worker_cleanup(self):
        command, leader, worker = self.worker_command("interrupted")
        wait = subprocess.Popen.wait
        interrupted = False

        def interrupt_once(process, *args, **kwargs):
            nonlocal interrupted
            if process.args == command and not interrupted:
                deadline = time.monotonic() + 5
                while not worker.exists() and time.monotonic() < deadline:
                    time.sleep(.01)
                interrupted = True
                raise KeyboardInterrupt
            return wait(process, *args, **kwargs)

        try:
            with patch.object(subprocess.Popen, "wait", interrupt_once), self.assertRaises(KeyboardInterrupt):
                runner.execute_command(command, cwd=self.directory, env=dict(os.environ),
                                       stdout=subprocess.DEVNULL, stderr=subprocess.STDOUT, timeout=10)
            self.assert_fixture_stopped(leader, worker)
        finally:
            self.cleanup_fixture(leader, worker)

    def test_a_stopped_residual_worker_cannot_be_reported_as_a_pass(self):
        completed = subprocess.CompletedProcess(["sync"], 0)
        completed.terminated_descendants = [123]
        with patch.object(runner, "snapshot", side_effect=self.fake_snapshot), \
                patch.object(runner, "execute_command", return_value=completed):
            status, report = self.invoke()
        self.assertEqual(1, status)
        self.assertFalse(report["ok"])
        self.assertEqual(0, report["checks"][0]["exit"])
        self.assertEqual("FAILED", report["checks"][0]["status"])
        self.assertEqual([123], report["checks"][0]["terminated_descendants"])

    def test_keyboard_interrupt_records_cancellation_without_a_success(self):
        with patch.object(runner, "snapshot", side_effect=self.fake_snapshot), \
                patch.object(runner, "execute_command", side_effect=KeyboardInterrupt):
            with self.assertRaises(KeyboardInterrupt):
                self.invoke()
        report = json.loads((self.output / "result.json").read_text())
        self.assertFalse(report["ok"])
        self.assertEqual("CANCELLED", report["status"])
        self.assertEqual("CANCELLED", report["checks"][0]["status"])


if __name__ == "__main__":
    unittest.main()
