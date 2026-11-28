"""Contratti di isolamento e degli esiti negativi del runner GUI."""

# SPDX-License-Identifier: GPL-3.0-or-later

import importlib.util
from contextlib import redirect_stdout
import io
import json
import os
from pathlib import Path
import plistlib
import shutil
import subprocess
import sys
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch


spec = importlib.util.spec_from_file_location("gdev_gui_startup", Path(__file__).with_name("gdev-gui-startup-test.py"))
runner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(runner)


class GuiRunnerContracts(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory(prefix="gdev-gui-runner-contract-")
        self.addCleanup(temporary.cleanup)
        self.directory = Path(temporary.name).resolve()

    def test_cache_copy_does_not_follow_recursive_directory_links(self):
        build = self.directory / "build"
        native = build / "eln-cache/version/core.eln"
        native.parent.mkdir(parents=True)
        native.write_bytes(b"cache di prova")
        (build / "package-quickstart-origin.el").write_text("riferimento privato da non copiare")
        private_package = build / "elpa/personal-1.0/personal-autoloads.el"
        private_package.parent.mkdir(parents=True)
        private_package.write_text("(error \"Autoload privato da non copiare\")")
        (build / "eln-cache/loop").symlink_to(build / "eln-cache", target_is_directory=True)
        grammar = build / "tree-sitter/libtree-sitter-json.dylib"
        grammar.parent.mkdir(parents=True)
        grammar.write_bytes(b"grammatica di prova")
        (grammar.parent / "loop").symlink_to(grammar.parent, target_is_directory=True)
        query = grammar.parent / "queries/json/highlights.scm"
        query.parent.mkdir(parents=True)
        query.write_text("(string) @font-lock-string-face\n")
        (query.parent / "ignored.txt").write_text("Non è una query")
        (query.parent / "loop").symlink_to(query.parent.parent, target_is_directory=True)
        state = self.directory / "state"
        self.assertEqual(runner.copy_build_cache(build, state), 1)
        self.assertEqual((state / "eln-cache/version/core.eln").read_bytes(), native.read_bytes())
        self.assertEqual((state / "tree-sitter" / grammar.name).read_bytes(), grammar.read_bytes())
        self.assertEqual((state / "tree-sitter/queries/json/highlights.scm").read_text(), query.read_text())
        self.assertFalse((state / "tree-sitter/queries/json/ignored.txt").exists())
        self.assertFalse((state / "tree-sitter/queries/json/loop").exists())
        self.assertFalse((state / "tree-sitter/loop").exists())
        self.assertFalse((state / "package-quickstart-origin.el").exists())
        self.assertFalse((state / "elpa").exists())

    def test_receipts_reject_other_processes_profiles_and_non_native_windows(self):
        output = self.directory / "receipts"
        output.mkdir()
        state, private = self.directory / "state", self.directory / "private"
        startup = dict(ok=True, pid=1234, root=str(runner.ROOT), private=str(private), graphical=True, workbench=True)
        gui = dict(ok=True, pid=1234, token="prova", state=str(state), private=str(private),
                   graphical=True, visible=True, native=True, window_system="ns", redisplay_performed=True, inhibit_redisplay=False,
                   keyboard_macro_active=False, auto_receipt_status="ready", observer_seconds=1.8,
                   init_seconds=1.0, ready_seconds=1.7)
        (output / "status").write_text("ready\n")
        for change in (dict(pid=999), dict(token="altra istanza"), dict(native=False),
                       dict(window_system="tty"), dict(redisplay_performed=False), dict(inhibit_redisplay=True),
                       dict(keyboard_macro_active=True), dict(auto_receipt_status="failed"), dict(state=str(self.directory / "altro"))):
            with self.subTest(change=change):
                (output / "result.json").write_text(json.dumps(startup))
                (output / "gui-result.json").write_text(json.dumps(dict(gui, **change)))
                with self.assertRaises(RuntimeError):
                    runner.validate_receipts(output, SimpleNamespace(pid=1234), "prova", state, private)

    def test_public_activation_cache_is_fresh_complete_and_ignores_external_packages(self):
        executable = shutil.which("emacs")
        if not executable:
            self.skipTest("Emacs assente; il contratto del quickstart richiede Emacs30.1 o successivo")
        repository = next(parent for parent in Path(__file__).resolve().parents if (parent / "AGENTS.md").is_file())
        original_popen = subprocess.Popen
        bootstrap = r'''(progn
          (require 'package) (require 'gdev-native-check)
          (setq package-directory-list (list (getenv "GDEV_CONTRACT_SYSTEM_ELPA")
                                             (getenv "GDEV_CONTRACT_PRIVATE_ELPA")))
          (when (equal (getenv "GDEV_CONTRACT_ACTIVATION_MODE") "outside")
            (setq package-user-dir (getenv "GDEV_CONTRACT_OUTSIDE_ELPA")))
          (when (equal (getenv "GDEV_CONTRACT_ACTIVATION_MODE") "incomplete")
            (advice-add 'package-activate :around
                        (lambda (function name &rest args)
                          (unless (eq name 'orderless) (apply function name args)))))
          ;; La cache pubblica usa Emacs reale. Solo il delegato nativo è
          ;; sostituito: qui si provano ordine e rifiuto, non il caricamento ELN.
          (fset 'gdev-native-check-run
                (lambda (_runner)
                  (unless (string= (substring-no-properties
                                    (car (orderless-all-completions "alpha" '("alpha" "beta") nil 5))) "alpha")
                    (error "Autoload pubblico non eseguito"))
                  (with-temp-file (getenv "GDEV_CONTRACT_NATIVE_CALLED") (insert "native-check\n"))
                  (list :ok (not (equal (getenv "GDEV_CONTRACT_ACTIVATION_MODE") "native-failed"))
                        :native t :scope "public-distribution" :reason "fixture")))))'''

        def launch(command, **kwargs):
            # Mantieni early-init e la forma del runner, aggiungendo soltanto
            # il delegato della fixture prima della forma reale di preparazione.
            delegated = [executable] + command[2:-2] + ["--eval", bootstrap] + command[-2:]
            return original_popen(delegated, **kwargs)

        for mode in ("complete", "contaminated", "outside", "incomplete", "native-failed"):
            with self.subTest(mode=mode):
                directory = self.directory / mode
                output = directory / "output"
                output.mkdir(parents=True)
                state_base, user_base = directory / "stato con è", directory / "private"
                state, private = state_base / "profiles/contract", user_base / "profiles/contract"
                private.mkdir(parents=True)
                for name in ("packages.el", "config.el"):
                    (private / name).write_text('(error "Configurazione privata non ammessa")\n')
                system, personal = directory / "system-elpa", private / "elpa"
                for base in (system, personal):
                    package = base / "foreign-1.0"
                    package.mkdir(parents=True)
                    (package / "foreign-pkg.el").write_text('(define-package "foreign" "1.0" "Estraneo" nil)\n')
                    (package / "foreign-autoloads.el").write_text('(error "ELPA estraneo non ammesso")\n')
                if mode == "contaminated":
                    (state / "elpa").mkdir(parents=True)
                    (state / "elpa/personal.el").write_text("Non deve essere attivato")
                called = directory / "native-called"
                outside = directory / "outside-elpa"
                env = dict(os.environ, GDEV_PROFILE="contract", GDEV_STATE_DIR=str(state_base),
                           GDEV_USER_DIR=str(user_base), GDEV_TOOLS_DIR=str(directory / "tools"),
                           GDEV_CONTRACT_SYSTEM_ELPA=str(system), GDEV_CONTRACT_PRIVATE_ELPA=str(personal),
                           GDEV_CONTRACT_ACTIVATION_MODE=mode, GDEV_CONTRACT_NATIVE_CALLED=str(called),
                           GDEV_CONTRACT_OUTSIDE_ELPA=str(outside))
                with patch.object(runner, "ROOT", repository), patch.object(runner.subprocess, "Popen", side_effect=launch):
                    if mode != "complete":
                        with self.assertRaises(RuntimeError):
                            runner.prepare_verified_cache(env, output, 30)
                        self.assertEqual(called.exists(), mode == "native-failed")
                        self.assertFalse(outside.exists(), "Il confine deve precedere ogni creazione")
                        continue
                    result = runner.prepare_verified_cache(env, output, 30)
                activation = result["receipt"]["activation_cache"]
                self.assertTrue(called.is_file())
                self.assertEqual(len(activation["configured_forks"]), 101)
                self.assertEqual(set(activation["configured_forks"]), set(activation["activated_packages"]))
                self.assertNotIn("foreign", activation["activated_packages"])
                self.assertGreater(activation["seconds"], 0)
                self.assertEqual([Path(item["path"]).suffix for item in activation["files"]], [".el", ".elc"])
                self.assertEqual(result["receipt"]["scope"], "public-distribution")

    def test_receipts_require_finite_consistent_times_within_explicit_budgets(self):
        output = self.directory / "timed-receipts"
        output.mkdir()
        state, private = self.directory / "state", self.directory / "private"
        startup = dict(ok=True, pid=1234, root=str(runner.ROOT), private=str(private),
                       graphical=True, workbench=True)
        gui = dict(ok=True, pid=1234, token="prova", state=str(state), private=str(private),
                   graphical=True, visible=True, native=True, window_system="ns", redisplay_performed=True, inhibit_redisplay=False,
                   keyboard_macro_active=False, auto_receipt_status="ready", observer_seconds=1.8,
                   init_seconds=1.0, ready_seconds=1.7)
        (output / "status").write_text("ready\n")
        (output / "result.json").write_text(json.dumps(startup))

        def validate(change, **budgets):
            (output / "gui-result.json").write_text(json.dumps(dict(gui, **change)))
            return runner.validate_receipts(output, SimpleNamespace(pid=1234), "prova", state, private, **budgets)

        self.assertEqual(validate({}, max_init_seconds=1.0, max_ready_seconds=1.7)[1], gui)
        for change in (dict(init_seconds=None), dict(init_seconds=True), dict(init_seconds="1"),
                       dict(init_seconds=float("nan")), dict(init_seconds=float("inf")),
                       dict(init_seconds=-1), dict(ready_seconds=0.9), dict(observer_seconds=1.6),
                       dict(observer_seconds=float("nan")), dict(observer_seconds=True)):
            with self.subTest(change=change), self.assertRaises(RuntimeError):
                validate(change)
        for budget in (dict(max_init_seconds=0.9), dict(max_ready_seconds=1.6)):
            with self.subTest(budget=budget), self.assertRaisesRegex(RuntimeError, "Soglia di avvio superata"):
                validate({}, **budget)

    def test_timeout_reaps_only_the_started_process(self):
        root = self.directory / "checkout"
        script = root / "bin/gdev"
        script.parent.mkdir(parents=True)
        script.write_text("#!" + sys.executable + "\nimport os,pathlib,time\n"
                          "pathlib.Path(os.environ['GDEV_STARTUP_CHECK_DIR'],'pid').write_text(str(os.getpid()))\n"
                          "time.sleep(60)\n")
        script.chmod(0o700)
        build = self.directory / "build/eln-cache/version"
        build.mkdir(parents=True)
        (build / "core.eln").write_bytes(b"cache di prova")
        output = self.directory / "output"
        output.mkdir()
        args = SimpleNamespace(require=True, timeout=0.5, build_state=self.directory / "build")
        sibling = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(60)"])
        try:
            with (patch.object(runner, "ROOT", root),
                  patch.object(runner, "aqua_session", return_value=(True, None)),
                  patch.object(runner, "prepare_verified_cache", return_value={"status": "PASSED"})):
                result = runner.run(args, output)
            self.assertFalse(result["functional_ok"])
            self.assertIn("Timeout", result["reason"])
            self.assertFalse(result["warm"]["functional_ok"])
            for directory in (output, output / "warm"):
                with self.assertRaises(ProcessLookupError):
                    os.kill(int((directory / "pid").read_text()), 0)
            self.assertIsNone(sibling.poll(), "La pulizia non deve terminare altre istanze")
        finally:
            sibling.terminate()
            sibling.wait(timeout=5)

    def test_warm_startup_reuses_cache_with_new_receipts_and_enforces_its_budget(self):
        root = self.directory / "checkout"
        script = root / "bin/gdev"
        script.parent.mkdir(parents=True)
        script.write_text("#!" + sys.executable + "\n" + r'''
import hashlib, json, os, sys
from pathlib import Path
if "--batch" in sys.argv:
    if os.environ.get("GDEV_GUI_RUNNER_TRACE"):
        with Path(os.environ["GDEV_GUI_RUNNER_TRACE"]).open("a") as trace: trace.write("batch\n")
    receipt = dict(ok=True, native=os.environ.get("GDEV_GUI_RUNNER_FAKE_NON_NATIVE") != "1",
                   scope="public-distribution", private_modules=[])
    state = Path(os.environ["GDEV_STATE_DIR"]) / "profiles" / os.environ["GDEV_PROFILE"]
    files = []
    for name in ("package-quickstart-fake.el", "package-quickstart-fake.elc"):
        path = state / name
        path.write_bytes(b"cache pubblica della fixture")
        files.append(dict(path=str(path), bytes=path.stat().st_size,
                          sha256=hashlib.sha256(path.read_bytes()).hexdigest()))
    receipt["activation_cache"] = dict(complete=True, scope="public-vendor", state=str(state), files=files)
    Path(os.environ["GDEV_GUI_CACHE_CHECK_RESULT"]).write_text(json.dumps(receipt))
    raise SystemExit(0)
output = Path(os.environ["GDEV_STARTUP_CHECK_DIR"])
if os.environ.get("GDEV_GUI_RUNNER_TRACE"):
    with Path(os.environ["GDEV_GUI_RUNNER_TRACE"]).open("a") as trace: trace.write("warm\n" if output.name == "warm" else "cold\n")
profile = Path("profiles") / os.environ["GDEV_PROFILE"]
state = str(Path(os.environ["GDEV_STATE_DIR"]) / profile)
private = str(Path(os.environ["GDEV_USER_DIR"]) / profile)
startup = dict(ok=True, pid=os.getpid(), root=str(Path(__file__).resolve().parents[1]),
               private=private, graphical=True, workbench=True)
ready = float(os.environ.get("GDEV_GUI_RUNNER_FAKE_WARM_READY", "2")) if output.name == "warm" else float(os.environ.get("GDEV_GUI_RUNNER_FAKE_COLD_READY", "2"))
init = 1.0 if output.name == "warm" else float(os.environ.get("GDEV_GUI_RUNNER_FAKE_COLD_INIT", "1"))
gui = dict(ok=True, pid=os.getpid(), token=os.environ["GDEV_GUI_TEST_TOKEN"],
           state=state, private=private, graphical=True, visible=True, native=True,
           window_system="ns", redisplay_performed=True, inhibit_redisplay=False,
           keyboard_macro_active=False, auto_receipt_status="ready", observer_seconds=ready+0.1, init_seconds=init, ready_seconds=ready,
           diagnostics=dict(module_loads=[dict(id="tools/build", seconds=0.1)]))
(output / "result.json").write_text(json.dumps(startup))
(output / "gui-result.json").write_text(json.dumps(gui))
(output / "status").write_text("ready\n")
''')
        script.chmod(0o700)
        build = self.directory / "build/eln-cache/version"
        build.mkdir(parents=True)
        (build / "core.eln").write_bytes(b"cache di prova")
        args = SimpleNamespace(require=True, timeout=5, build_state=self.directory / "build")
        output = self.directory / "output"
        output.mkdir()
        with patch.object(runner, "ROOT", root), patch.object(runner, "aqua_session", return_value=(True, None)):
            result = runner.run(args, output)
            cold, warm = result["gui"], result["warm"]["gui"]
            self.assertEqual(cold["state"], warm["state"])
            self.assertEqual(cold["private"], warm["private"])
            self.assertNotEqual(cold["pid"], warm["pid"])
            self.assertNotEqual(cold["token"], warm["token"])
            self.assertFalse(Path(cold["state"]).exists(), "Lo stato temporaneo deve essere rimosso")
            failed_output = self.directory / "slow-warm"
            failed_output.mkdir()
            with patch.dict(os.environ, GDEV_GUI_RUNNER_FAKE_WARM_READY="4"):
                failed = runner.run(args, failed_output)
            self.assertEqual(failed["status"], "FAILED")
            self.assertEqual(failed["cold_status"], "PASSED")
            self.assertEqual(failed["warm"]["status"], "FAILED")
            self.assertIn("ready_seconds=4.000s, limite=3s", failed["reason"])
            self.assertIn("launch_to_exit_seconds", failed["warm"])
            self.assertIn("cache_preparation", failed)
            cold_output = self.directory / "slow-cold"
            cold_output.mkdir()
            trace = self.directory / "launch-order"
            with patch.dict(os.environ, GDEV_GUI_RUNNER_FAKE_COLD_INIT="4", GDEV_GUI_RUNNER_FAKE_COLD_READY="6",
                            GDEV_GUI_RUNNER_TRACE=str(trace)):
                failed = runner.run(args, cold_output)
            self.assertEqual(trace.read_text().splitlines(), ["batch", "cold", "warm"],
                             "Una verifica e due lanci previsti, senza warmup aggiuntivo")
            self.assertEqual(failed["status"], "FAILED")
            self.assertEqual(failed["cold_status"], "FAILED")
            self.assertEqual(failed["warm"]["status"], "PASSED")
            self.assertEqual([x["metric"] for x in failed["budget_failures"]], ["init_seconds", "ready_seconds"])
            self.assertEqual(failed["gui"]["diagnostics"]["module_loads"][0]["id"], "tools/build")
            self.assertEqual(failed["copied_native_files"], 1)
            self.assertEqual(failed["cache_preparation"]["status"], "PASSED")
            self.assertIn("launch_to_exit_seconds", failed)
            self.assertEqual(json.loads((cold_output / "preparation.json").read_text())["profile"], failed["profile"])
            rejected_output = self.directory / "non-native"
            rejected_output.mkdir()
            with patch.dict(os.environ, GDEV_GUI_RUNNER_FAKE_NON_NATIVE="1"):
                with self.assertRaisesRegex(RuntimeError, "Verifica della cache nativa non riuscita"):
                    runner.run(args, rejected_output)
            self.assertFalse((rejected_output / "launch.json").exists(), "Nessuna GUI prima della verifica nativa")

    def test_main_keeps_failed_receipts_and_order_and_returns_failure(self):
        entries = []
        def observed(args, output, entry):
            entries.append(entry)
            result = runner.outcome(True, entry != "explicit", args.timing_policy)
            result.update(cold_status=result["status"],
                          gui=dict(init_seconds=4 if entry == "explicit" else 1,
                                   ready_seconds=6 if entry == "explicit" else 2, diagnostics=dict(gcs_done=1)),
                          warm=dict(runner.outcome(True, True, args.timing_policy),
                                    gui=dict(init_seconds=1, ready_seconds=2)),
                          cache_preparation=dict(status="PASSED", seconds=0.2))
            return result
        output = self.directory / "main"
        with (patch.object(runner, "run", side_effect=observed),
              patch.object(sys, "argv", ["runner", "--build-state", str(self.directory / "build"), "--output", str(output)])):
            self.assertEqual(runner.main(), 1)
        report = json.loads(next(output.glob("run-*/report.json")).read_text())
        self.assertEqual(entries, ["explicit", "standard"])
        self.assertEqual(report["status"], "FAILED")
        self.assertEqual(report["timing_policy"], "strict")
        self.assertTrue(report["functional_ok"])
        self.assertFalse(report["performance_ok"])
        self.assertFalse(report["performance_qualified"])
        self.assertEqual(report["limits_seconds"], dict(init=3.0, ready=5.0, warm=3.0))
        self.assertEqual(report["runs"][0]["gui"]["init_seconds"], 4)
        self.assertEqual(report["runs"][0]["warm"]["status"], "PASSED")
        self.assertEqual(report["runs"][0]["cache_preparation"]["seconds"], 0.2)

    def test_timing_policy_keeps_four_receipts_and_never_waives_functional_failures(self):
        root = self.directory / "policy-checkout"
        script = root / "bin/gdev"
        script.parent.mkdir(parents=True)
        script.write_text("#!" + sys.executable + "\n" + r'''
import json, os, sys
from pathlib import Path
output = Path(os.environ["GDEV_STARTUP_CHECK_DIR"])
with Path(os.environ["GDEV_POLICY_TRACE"]).open("a") as trace:
    trace.write(str(output) + "\n")
case = os.environ["GDEV_POLICY_CASE"]
if case == "missing": raise SystemExit(0)
profile = Path("profiles") / os.environ["GDEV_PROFILE"]
state = str(Path(os.environ["GDEV_STATE_DIR"]) / profile)
private = str(Path(os.environ["GDEV_USER_DIR"]) / profile)
startup = dict(ok=True, pid=os.getpid(), root=str(Path(__file__).resolve().parents[1]),
               private=private, graphical=True, workbench=True)
slow = case == "slow"
if case == "null-path": startup["root"] = None
if case == "object-type": startup = []
init = 4.0 if slow and output.name != "warm" else 1.0
ready = (4.0 if output.name == "warm" else 6.0) if slow else 2.0
gui = dict(ok=True, pid=os.getpid(), token=os.environ["GDEV_GUI_TEST_TOKEN"],
           state=state, private=private, graphical=True, visible=True,
           native=case != "native", window_system="ns", redisplay_performed=True,
           inhibit_redisplay=False, keyboard_macro_active=False,
           auto_receipt_status="failed" if case == "auto" else "ready",
           init_seconds=init, ready_seconds=ready, observer_seconds=ready+0.1)
(output / "result.json").write_text(json.dumps(startup))
(output / "gui-result.json").write_text("{" if case == "malformed" else json.dumps(gui))
(output / "status").write_text("ready\n")
raise SystemExit(5 if case == "process-exit" else 0)
''')
        script.chmod(0o700)
        build = self.directory / "policy-build/eln-cache/version/core.eln"
        build.parent.mkdir(parents=True)
        build.write_bytes(b"fixture")
        cases = [(None, "slow", "both"), ("report", "slow", "both"),
                 ("strict", "within", "both"), ("report", "within", "both"),
                 ("strict", "within", "explicit")]
        cases += [(policy, case, "both") for policy in ("strict", "report")
                  for case in ("native", "auto", "malformed", "null-path", "object-type", "missing", "process-exit", "preparation")]
        for index, (policy, case, entry) in enumerate(cases):
            with self.subTest(policy=policy, case=case, entry=entry):
                output = self.directory / ("policy-" + str(index))
                trace = self.directory / ("policy-trace-" + str(index))
                arguments = ["runner", "--require", "--entry", entry, "--build-state", str(build.parents[2]),
                             "--output", str(output)]
                if policy is not None:
                    arguments += ["--timing-policy", policy]
                preparation = (dict(side_effect=RuntimeError("Preparazione della fixture fallita"))
                               if case == "preparation" else dict(return_value={"status": "PASSED"}))
                with (patch.object(runner, "ROOT", root), patch.object(runner, "aqua_session", return_value=(True, None)),
                      patch.object(runner, "prepare_verified_cache", **preparation),
                      patch.object(runner, "prepare_standard_entry", return_value=(str(script), None)),
                      patch.object(sys, "argv", arguments),
                      patch.dict(os.environ, CI="true", GDEV_POLICY_CASE=case, GDEV_POLICY_TRACE=str(trace)),
                      redirect_stdout(io.StringIO()) as printed):
                    code = runner.main()
                report = json.loads(next(output.glob("run-*/report.json")).read_text())
                self.assertEqual(json.loads(printed.getvalue()), report)
                effective = policy or "strict"
                functional = case in ("slow", "within")
                performance = case == "within"
                passed = functional and (performance or effective == "report")
                self.assertEqual(code, 0 if passed else 1)
                self.assertEqual(report["timing_policy"], effective)
                self.assertEqual(report["functional_ok"], functional)
                self.assertEqual(report["performance_ok"], performance)
                self.assertEqual(report["performance_qualified"], effective == "strict" and entry == "both" and performance)
                self.assertEqual(report["status"], ("FUNCTIONAL_PASSED" if effective == "report" else "PASSED") if passed else "FAILED")
                self.assertEqual(report["limits_seconds"], dict(init=3.0, ready=5.0, warm=3.0))
                self.assertEqual(len(report["runs"]), 2 if entry == "both" else 1)
                self.assertEqual(report["timing_status"], "NOT_VERIFIED" if not functional else (
                    "WITHIN_LIMITS" if performance else "EXCEEDED"))
                if case == "preparation":
                    self.assertFalse(trace.exists(), "Preparazione fallita: nessuna GUI")
                    self.assertTrue(all(row["warm"]["status"] == "NOT_RUN" for row in report["runs"]))
                    continue
                self.assertEqual(len(trace.read_text().splitlines()), report["requested_launches"])
                for row in report["runs"]:
                    self.assertEqual(row["timing_policy"], effective)
                    self.assertEqual(row["warm"]["timing_policy"], effective)
                    self.assertFalse(row["performance_qualified"])
                    self.assertFalse(row["warm"]["performance_qualified"])
                    if not functional:
                        self.assertIn("reason", row)
                if case == "slow":
                    self.assertEqual(report["recorded_launches"], 4)
                    self.assertEqual(len(report["budget_failures"]), 6)
                    self.assertTrue(all(row["gui"]["init_seconds"] == 4.0 and row["warm"]["gui"]["ready_seconds"] == 4.0
                                        for row in report["runs"]))

    def test_checker_diagnostics_are_json_safe_without_a_gui(self):
        executable = shutil.which("emacs")
        if not executable:
            self.skipTest("Emacs assente; il contratto del checker richiede Emacs30.1 o successivo")
        checker = Path(__file__).with_name("gdev-gui-startup-check.el")
        form = """(progn
          (setq gdev-module-load-times '(((:tools build) . 0.125)))
          (gdev-test-gui-startup--stage "fixture-conditions")
          (princ (json-serialize (gdev-test-gui-startup--diagnostics) :null-object :null :false-object :false)))"""
        process = subprocess.run([executable, "--batch", "-Q", "-l", str(checker), "--eval", form],
                                 env=dict(os.environ, GDEV_GUI_TEST_TOKEN="contract",
                                          GDEV_STARTUP_CHECK_DIR=str(self.directory)),
                                 text=True, capture_output=True, timeout=15, check=True)
        data = json.loads(process.stdout)
        self.assertEqual(data["module_loads"], [dict(id="tools/build", seconds=0.125)])
        self.assertGreaterEqual(data["gc"]["collections"], 0)
        self.assertGreaterEqual(data["gc"]["elapsed_seconds"], 0)
        self.assertEqual([x["face"] for x in data["faces"]], ["default", "fixed-pitch", "variable-pitch"])
        self.assertEqual(data["stages"][0]["name"], "fixture-conditions")
        self.assertIn("non attestano il primo paint", data["stage_scope"])
        self.assertEqual(data["startup_checkpoints"], [])
        self.assertGreater(data["before_init_time_unix"], 0)

    def test_checker_startup_checkpoints_keep_clock_order_and_optional_fields(self):
        executable = shutil.which("emacs")
        if not executable:
            self.skipTest("Emacs assente; il contratto dei checkpoint richiede Emacs30.1 o successivo")
        checker = Path(__file__).with_name("gdev-gui-startup-check.el")
        form = r'''(let* ((before-init-time (seconds-to-time 1234.5))
                         (after-init-time (seconds-to-time 1235.5))
                         (points '(((phase . "init-complete") (seconds . 1.0)
                                    (gcs_done . 2) (gc_elapsed . 0.01)
                                    (frame . ((columns . 123) (pixel_height . 653))))
                                   ((phase . "early-init-enter") (seconds . 0.25))))
                         (snapshot (copy-tree points)))
          (set 'gdev-startup-checkpoints points)
          (let ((data (gdev-test-gui-startup--diagnostics)))
            (unless (equal points snapshot) (error "Checkpoint originali modificati"))
            (unless (= (alist-get 'init_seconds (gdev-test-gui-startup--identity)) 1.0)
              (error "Raw init alterato"))
            (set 'gdev-startup-checkpoints nil)
            (unless (equal (alist-get 'startup_checkpoints (gdev-test-gui-startup--diagnostics)) [])
              (error "Elenco checkpoint vuoto non conservato"))
            (princ (json-serialize data :null-object :null :false-object :false))))'''
        process = subprocess.run([executable, "--batch", "-Q", "-l", str(checker), "--eval", form],
                                 env=dict(os.environ, GDEV_GUI_TEST_TOKEN="contract",
                                          GDEV_STARTUP_CHECK_DIR=str(self.directory)),
                                 text=True, capture_output=True, timeout=15, check=True)
        data = json.loads(process.stdout)
        self.assertEqual(data["before_init_time_unix"], 1234.5)
        self.assertEqual(data["startup_checkpoints"], [
            dict(phase="early-init-enter", seconds=0.25),
            dict(phase="init-complete", seconds=1.0, gcs_done=2, gc_elapsed=0.01,
                 frame=dict(columns=123, pixel_height=653))])
        self.assertIn("before-init-time", data["startup_checkpoints_scope"])

    def test_runner_startup_telemetry_defaults_on_and_preserves_explicit_off(self):
        args = SimpleNamespace(require=True, timeout=5, build_state=self.directory / "build")
        for configured, expected in ((None, "1"), ("0", "0")):
            with self.subTest(configured=configured), patch.dict(os.environ):
                if configured is None:
                    os.environ.pop("GDEV_STARTUP_TELEMETRY", None)
                else:
                    os.environ["GDEV_STARTUP_TELEMETRY"] = configured
                captured = {}

                def prepared(env, _output, _timeout):
                    captured.update(env)
                    raise RuntimeError("Stop della fixture prima del lancio")

                with (patch.object(runner, "aqua_session", return_value=(True, None)),
                      patch.object(runner, "copy_build_cache", return_value=0),
                      patch.object(runner, "prepare_verified_cache", side_effect=prepared)):
                    with self.assertRaisesRegex(RuntimeError, "Stop della fixture"):
                        runner.run(args, self.directory)
                self.assertEqual(captured["GDEV_STARTUP_TELEMETRY"], expected)
                self.assertTrue(captured["GDEV_GUI_TEST_TOKEN"])

    def test_auto_receipt_wait_uses_parent_monotonic_deadline(self):
        root = self.directory / "waiting-checkout"
        script = root / "bin/gdev"
        script.parent.mkdir(parents=True)
        script.write_text("#!" + sys.executable + "\nimport os,pathlib,time\n"
                          "output=pathlib.Path(os.environ['GDEV_STARTUP_CHECK_DIR'])\n"
                          "(output/'pid').write_text(str(os.getpid()))\n"
                          "(output/'ready-observation.json').write_text('{}')\n"
                          "time.sleep(60)\n")
        script.chmod(0o700)
        cache = self.directory / "waiting-build/eln-cache/version/core.eln"
        cache.parent.mkdir(parents=True)
        cache.write_bytes(b"fixture")
        output = self.directory / "waiting-output"
        output.mkdir()
        args = SimpleNamespace(require=True, timeout=5, build_state=cache.parents[2])
        with (patch.object(runner, "ROOT", root), patch.object(runner, "AUTO_RECEIPT_TIMEOUT_SECONDS", 0.1),
              patch.object(runner, "aqua_session", return_value=(True, None)),
              patch.object(runner, "prepare_verified_cache", return_value={"status": "PASSED"})):
            result = runner.run(args, output)
        self.assertFalse(result["functional_ok"])
        self.assertIn("Deadline monotona del riscontro AUTO", result["reason"])
        self.assertFalse(result["warm"]["functional_ok"])
        for directory in (output, output / "warm"):
            with self.assertRaises(ProcessLookupError):
                os.kill(int((directory / "pid").read_text()), 0)
        self.assertTrue((output / "preparation.json").is_file())
        self.assertTrue((output / "ready-observation.json").is_file())

    def test_checker_waits_for_original_auto_and_rejects_invalid_rendering_or_receipts(self):
        executable = shutil.which("emacs")
        if not executable:
            self.skipTest("Emacs assente")
        checker = Path(__file__).with_name("gdev-gui-startup-check.el")
        bootstrap = checker.parents[1] / "bin/gdev-startup-check.el"
        form = r'''(progn
          (require 'cl-lib)
          (setq native-comp-jit-compilation nil native-comp-enable-subr-trampolines nil)
          (defvar gdev-config-directory) (defvar gdev-user-directory) (defvar gdev-state-directory)
          (defvar gdev-layout-mode) (defvar gdev-module-load-times)
          (setq gdev-gui-contract-cache-initially-bound (boundp 'native-comp-eln-load-path)
                gdev-gui-contract-cache-redirected nil)
          (when (equal (getenv "GDEV_GUI_CONTRACT_CACHE_UNBOUND") "1")
            ;; Le variabili C non ammettono makunbound nel build nativo:
            ;; maschera soltanto questo boundp nel processo della fixture.
            (when (boundp 'native-comp-eln-load-path) (setq native-comp-eln-load-path nil))
            (let ((original-boundp (symbol-function 'boundp)))
              (fset 'boundp (lambda (symbol)
                             (and (not (eq symbol 'native-comp-eln-load-path))
                                  (funcall original-boundp symbol))))))
          ;; I build senza native non hanno questa variabile; i casi del
          ;; protocollo restano applicabili e non devono chiamare il redirect.
          (let ((original (symbol-function 'startup-redirect-eln-cache)))
            (cl-letf (((symbol-function 'startup-redirect-eln-cache)
                       (lambda (directory)
                         (unless (boundp 'native-comp-eln-load-path)
                           (error "Redirect vietato senza cache nativa"))
                         (setq gdev-gui-contract-cache-redirected t)
                         (funcall original directory))))
              (when (boundp 'native-comp-eln-load-path)
                (startup-redirect-eln-cache (expand-file-name "contract-eln/" (getenv "GDEV_STARTUP_CHECK_DIR"))))))
          (let ((base (getenv "GDEV_STARTUP_CHECK_DIR")) results)
            (dolist (kind '(good missing failed malformed pid root private graphical workbench inhibited macro no-redisplay redisplay-error quit nonnative))
              (let* ((noninteractive nil) (window-system 'ns)
                     (emacs-startup-hook nil) (window-setup-hook nil) (kill-emacs-hook nil)
                     (directory (expand-file-name (symbol-name kind) base))
                     (gdev-config-directory %s)
                     (gdev-user-directory (expand-file-name "private/" directory))
                     (gdev-state-directory (expand-file-name "state/" directory))
                     (gdev-layout-mode t) (gdev-module-load-times '(((:tools build) . 0.125)))
                     (before-init-time (time-subtract (current-time) 2))
                     (after-init-time (time-add before-init-time 1))
                     (inhibit-redisplay (eq kind 'inhibited)) (executing-kbd-macro (eq kind 'macro))
                     (process-environment (copy-sequence process-environment)) timers exits redraws)
                (make-directory directory t) (make-directory gdev-user-directory t) (make-directory gdev-state-directory t)
                (setenv "GDEV_STARTUP_CHECK_DIR" directory) (setenv "GDEV_GUI_AUTO_RECEIPT_TIMEOUT" "5")
                (load %s nil t t) (load %s nil t t)
                (setq gdev-test-gui-startup--phase 'pending gdev-test-gui-startup--poll-timer nil
                      gdev-test-gui-startup--deadline-timer nil gdev-test-gui-startup--ready nil
                      gdev-test-gui-startup--auto-status nil gdev-test-gui-startup--stages nil)
                (when (eq kind 'missing) (setq emacs-startup-hook nil))
                (cl-labels ((fire (function)
                              (let ((row (cl-find function timers :key #'cadr)))
                                (unless row (error "Timer assente: %%s" function))
                                (setq timers (delq row timers)) (apply (cadr row) (cddr row)))))
                  (cl-letf (((symbol-function 'run-with-timer)
                             (lambda (_delay _repeat function &rest args)
                               (let ((timer (timer-create))) (push (cons timer (cons function args)) timers) timer)))
                            ((symbol-function 'cancel-timer)
                             (lambda (timer) (setq timers (cl-delete timer timers :key #'car :test #'eq))))
                            ((symbol-function 'kill-emacs) (lambda (code &rest _) (push code exits)))
                            ((symbol-function 'gdev-startup-check-inspect)
                             (lambda (&rest _) `((ok . t) (pid . ,(emacs-pid)) (root . ,gdev-config-directory)
                                                (private . ,gdev-user-directory) (graphical . t) (workbench . t))))
                            ((symbol-function 'gdev-test-gui-startup--native-p) (lambda () (not (eq kind 'nonnative))))
                            ((symbol-function 'display-graphic-p) (lambda (&rest _) t))
                            ((symbol-function 'frame-visible-p) (lambda (&rest _) t))
                            ((symbol-function 'redisplay)
                             (lambda (&rest _)
                               (push t redraws)
                               (pcase kind ('redisplay-error (error "fixture redisplay"))
                                 ('quit (signal 'quit nil)) ('no-redisplay nil) (_ t)))))
                    (run-hooks 'emacs-startup-hook)
                    (unless (or (eq kind 'missing)
                                (cl-find #'gdev-startup-check-run timers :key #'cadr))
                      (error "AUTO ordinario non schedulato"))
                    (run-hooks 'window-setup-hook) (fire #'gdev-test-gui-startup--observe)
                    (when (eq gdev-test-gui-startup--phase 'waiting-auto)
                      (unless (and (file-regular-p (expand-file-name "ready-observation.json" directory))
                                   (not (file-exists-p (expand-file-name "gui-result.json" directory))))
                        (error "Il ridisegno non è separato dall'attesa AUTO"))
                      (if (eq kind 'missing)
                          (fire #'gdev-test-gui-startup--auto-timeout)
                        ;; Solo il callback del timer AUTO originale scrive il riscontro.
                        (fire #'gdev-startup-check-run)
                        (let ((file (expand-file-name "result.json" directory)))
                          (if (eq kind 'malformed) (write-region "{" nil file nil 'silent)
                            (let ((data (with-temp-buffer (insert-file-contents file)
                                                          (json-parse-buffer :object-type 'alist))))
                              (pcase kind
                                ('failed (setf (alist-get 'ok data) :false)
                                         (write-region "failed\n" nil (expand-file-name "status" directory) nil 'silent))
                                ('pid (setf (alist-get 'pid data) -1))
                                ('root (setf (alist-get 'root data) directory))
                                ('private (setf (alist-get 'private data) directory))
                                ('graphical (setf (alist-get 'graphical data) :false))
                                ('workbench (setf (alist-get 'workbench data) :false)))
                              (with-temp-file file (insert (json-serialize data :false-object :false))))))
                        (sleep-for 0.01) (fire #'gdev-test-gui-startup--await-auto)))
                    (unless (and (eq gdev-test-gui-startup--phase 'finished)
                                 (null gdev-test-gui-startup--poll-timer)
                                 (null gdev-test-gui-startup--deadline-timer)
                                 (equal exits (list (if (eq kind 'good) 0 1))))
                      (error "Stato/timer/esito non valido per %%s: %%S" kind exits))
                    (gdev-test-gui-startup--finish "tardivo")
                    (unless (= (length exits) 1) (error "Finalizzazione ripetuta"))
                    (let ((data (with-temp-buffer (insert-file-contents (expand-file-name "gui-result.json" directory))
                                                 (json-parse-buffer :object-type 'alist :false-object :false))))
                      (unless (= (alist-get 'init_seconds data) 1) (error "Raw init alterato"))
                      (when (eq kind 'good)
                        (unless (and (eq t (alist-get 'ok data)) (eq t (alist-get 'redisplay_performed data))
                                     (> (alist-get 'observer_seconds data) (alist-get 'ready_seconds data))
                                     (equal (alist-get 'auto_receipt_status data) "ready"))
                          (error "Istanti o riscontro AUTO non separati")))
                      (push `((kind . ,(symbol-name kind)) (exit . ,(car exits))) results))))))
            (princ (json-serialize
                    `((cache_initially_bound . ,(if gdev-gui-contract-cache-initially-bound t :false))
                      (cache_redirected . ,(if gdev-gui-contract-cache-redirected t :false))
                      (cases . ,(vconcat (nreverse results)))) :false-object :false))))''' % (
                json.dumps(str(checker.parents[1])), json.dumps(str(bootstrap)), json.dumps(str(checker)))
        for unbound in (False, True):
            with self.subTest(cache_unbound=unbound):
                process = subprocess.run([executable, "--batch", "-Q", "--eval", form],
                                         env=dict(os.environ, GDEV_GUI_TEST_TOKEN="contract",
                                                  GDEV_GUI_CONTRACT_CACHE_UNBOUND="1" if unbound else "0",
                                                  GDEV_STARTUP_CHECK_DIR=str(self.directory / ("unbound" if unbound else "normal"))),
                                         text=True, capture_output=True, timeout=20)
                self.assertEqual(process.returncode, 0, process.stdout + process.stderr)
                data = json.loads(process.stdout)
                self.assertEqual(data["cache_redirected"], data["cache_initially_bound"] and not unbound)
                outcomes = data["cases"]
                self.assertEqual(len(outcomes), 15)
                self.assertEqual(outcomes[0], dict(kind="good", exit=0))
                self.assertTrue(all(item["exit"] == 1 for item in outcomes[1:]))

    def test_standard_entry_is_prepared_without_inheriting_shell_options(self):
        output = self.directory / "output"
        output.mkdir()
        env = dict(os.environ, GDEV_PROFILE="gui-contract",
                   GDEV_STATE_DIR=str(self.directory / "state"),
                   GDEV_USER_DIR=str(self.directory / "private"),
                   GDEV_TOOLS_DIR=str(self.directory / "tools"),
                   GDEV_STARTUP_CHECK_DIR=str(output), GDEV_GUI_TEST_TOKEN="contratto")
        executable, entry = runner.prepare_standard_entry(self.directory, env, output, 30)
        installed = json.loads((output / "installation.json").read_text())
        self.assertTrue(Path(executable).is_file())
        for name in installed["environment"]:
            self.assertNotIn(name, env, "Il lancio deve ricostruire questa opzione dal wrapper")
        self.assertEqual(env["HOME"], str(entry.parent))
        self.assertEqual(env["GDEV_STARTUP_CHECK_DIR"], str(output))
        self.assertEqual(env["GDEV_GUI_TEST_TOKEN"], "contratto")
        self.assertIn('"GDEV_PROFILE" "gui-contract"', (entry / "early-init.el").read_text())

    def test_standard_entry_uses_the_app_declared_launcher(self):
        app = self.directory / "Emacs.app"
        launcher = app / "Contents/MacOS/Emacs"
        launcher.parent.mkdir(parents=True)
        launcher.write_bytes(b"ingresso app")
        internal = launcher.with_name("Emacs-arm64")
        internal.write_bytes(b"binario interno")
        with (app / "Contents/Info.plist").open("wb") as metadata:
            plistlib.dump(dict(CFBundleExecutable="Emacs"), metadata)
        self.assertEqual(runner.macos_app_executable(str(internal)), str(launcher))


if __name__ == "__main__":
    unittest.main()
