#!/usr/bin/env python3
"""Offline contracts for installed toolchain locks and macOS bootstrap.

Copyright (C) 2026 Giacomo Picchiarelli
SPDX-License-Identifier: GPL-3.0-or-later
"""

import importlib.util
import io
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parent.parent
SPEC = importlib.util.spec_from_file_location("gdev_toolchain_lock", ROOT / "bin/gdev-toolchain-lock.py")
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class ToolchainLock(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory(prefix="gdev-toolchain-test-")
        self.addCleanup(temporary.cleanup)
        self.directory = Path(temporary.name)
        self.root = self.directory / "checkout con spazi"
        self.home = self.directory / "home"
        self.prefix = self.directory / "brew"
        self.commands = self.directory / "commands"
        self.lock = self.directory / "profile.json"
        self.log = self.directory / "effects"
        for directory in (self.root / "bin", self.home, self.commands):
            directory.mkdir(parents=True)
        for name in ("gdev-toolchain-lock.py", "gdev-bootstrap-macos"):
            shutil.copy2(ROOT / "bin" / name, self.root / "bin" / name)
        (self.root / "Brewfile").write_text('brew "alpha"\ncask "editor"\n')
        (self.root / "cpanfile").write_text("requires 'Example::Checker', '== 1.0';\n")
        self.binary = self.prefix / "Cellar/alpha/1.0/bin/alpha"
        self.binary.parent.mkdir(parents=True)
        self.binary.write_text("installed executable\n")
        app = self.directory / "Editor.app"
        app.mkdir()
        self.app_binary = app / "editor"
        self.app_binary.write_bytes(b"application bytes")
        cask = self.prefix / "Caskroom/editor/1.0"
        cask.mkdir(parents=True)
        (cask / "Editor.app").symlink_to(app, target_is_directory=True)
        self.module = self.directory / "perl/Example/Checker.pm"
        self.module.parent.mkdir(parents=True)
        self.module.write_text("package Example::Checker; our $VERSION = '1.0'; 1;\n")
        self.library = self.directory / "perl/checker.bundle"
        self.library.write_bytes(b"XS library")
        self.packlist = self.directory / "perl/.packlist"
        self.packlist.write_text(str(self.module) + "\n" + str(self.library) + "\n")
        self.perl_metadata = self.directory / "perl-metadata.json"
        self.perl_metadata.write_text(json.dumps({"version": "v5.44.0", "arch": "fixture",
            "modules": {"Example::Checker": {"version": "1.0", "path": str(self.module)}},
            "missing": [], "files": [str(self.module)], "packlists": [str(self.packlist)]}))
        ql = self.home / "quicklisp"
        (ql / "dists/quicklisp/software/clhs-1").mkdir(parents=True)
        (ql / "setup.lisp").write_text(";; setup\n")
        (ql / "client-info.sexp").write_text('(:version "2021-02-13")\n')
        self.ql_source = ql / "dists/quicklisp/software/clhs-1/clhs.lisp"
        self.ql_source.write_text(";; fixed source\n")
        self.dist = ql / "dists/quicklisp/distinfo.txt"
        self.dist.write_text("name: quicklisp\nversion: 2026-01-01\n")
        installer = self.directory / "quicklisp.lisp"
        installer.write_text(";; fixture installer\n")
        pins = {"schema_version": 1, "quicklisp": {"client_version": "2021-02-13", "dist_version": "2026-01-01",
            "installer": {"url": installer.as_uri(), "sha256": MODULE.digest(installer)},
            "dist": {"url": self.dist.as_uri(), "sha256": MODULE.digest(self.dist)}}}
        (self.root / "bin/gdev-bootstrap-pins.json").write_text(json.dumps(pins))
        self.env = dict(os.environ, HOME=str(self.home), TMPDIR=str(self.directory),
                        PATH=str(self.commands) + os.pathsep + os.environ["PATH"],
                        GDEV_TOOLCHAIN_TEST_PREFIX=str(self.prefix), GDEV_TOOLCHAIN_TEST_LOG=str(self.log),
                        GDEV_TOOLCHAIN_TEST_PERL=str(self.perl_metadata))
        for name in ("XDG_CONFIG_HOME", "GDEV_USER_DIR", "GDEV_STATE_DIR", "GDEV_PROFILE"):
            self.env.pop(name, None)
        # Use the same interpreter as tool(). The /usr/bin/python3 launcher
        # can otherwise leave xcrun_db in the installer's temporary directory.
        (self.commands / "python3").symlink_to(sys.executable)
        self.script("brew", """case "$1" in
--prefix) echo "$GDEV_TOOLCHAIN_TEST_PREFIX" ;;
--cellar) echo "$GDEV_TOOLCHAIN_TEST_PREFIX/Cellar" ;;
--caskroom) echo "$GDEV_TOOLCHAIN_TEST_PREFIX/Caskroom" ;;
--version) echo 'Homebrew fixture' ;;
*) echo "unexpected brew $*" >> "$GDEV_TOOLCHAIN_TEST_LOG"; exit 99 ;;
esac\n""")
        self.script("perl", 'cat "$GDEV_TOOLCHAIN_TEST_PERL"\n')
        self.script("uname", 'echo Darwin\n')
        self.script("xcode-select", 'echo /fixture/developer\n')
        self.script("sbcl", 'echo "sbcl $*" >> "$GDEV_TOOLCHAIN_TEST_LOG"\nexit 1\n')
        self.script("gdev", 'echo "$*" >> "$GDEV_TOOLCHAIN_TEST_LOG"\n', self.root / "bin/gdev")

    def script(self, name, body, target=None):
        path = target or self.commands / name
        path.write_text("#!/bin/sh\nset -eu\n" + body)
        path.chmod(0o700)

    def tool(self, action, *arguments):
        path = (self.root / "cpanfile" if action == "check-perl" else
                self.home / "quicklisp" if action == "check-quicklisp" else self.lock)
        return subprocess.run([sys.executable, str(self.root / "bin/gdev-toolchain-lock.py"),
                               action, str(path), "--root", str(self.root), *arguments],
                              env=self.env, text=True, capture_output=True, timeout=20)

    def bootstrap(self, *arguments):
        return subprocess.run([str(self.root / "bin/gdev-bootstrap-macos"), *arguments, "--no-launch"],
                              env=self.env, text=True, capture_output=True, timeout=20)

    def assert_ok(self, result):
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_capture_and_verify_are_read_only_and_complete(self):
        self.assert_ok(self.tool("capture"))
        self.assert_ok(self.tool("verify", "--require-complete"))
        profile = json.loads(self.lock.read_text())
        self.assertEqual(profile["missing"], {"homebrew": [], "cpan": [], "quicklisp": []})
        self.assertIn(str(self.library.resolve()), profile["cpan"]["files"])
        self.assertTrue(profile["homebrew"]["casks"]["editor"]["applications"])
        self.assertFalse(self.log.exists())
        self.assertFalse((self.home / ".config").exists())

    def test_unchanged_versions_do_not_hide_changed_contents(self):
        for path in (self.binary, self.app_binary, self.module, self.library, self.ql_source):
            with self.subTest(path=path):
                self.assert_ok(self.tool("capture"))
                original = path.read_bytes()
                path.write_bytes(original + b"changed")
                result = self.tool("verify")
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("Profilo diverso", result.stderr)
                path.write_bytes(original)

    def test_version_manifest_and_platform_drift_are_rejected(self):
        self.assert_ok(self.tool("capture"))
        for location in ("platform", "manifests", "cpan"):
            profile = json.loads(self.lock.read_text())
            modified = json.loads(self.lock.read_text())
            if location == "platform":
                modified[location]["machine"] = "different-architecture"
            elif location == "manifests":
                modified[location]["cpanfile"] = "different-manifest"
            else:
                modified[location]["modules"]["Example::Checker"]["version"] = "2.0"
            self.lock.write_text(json.dumps(modified))
            self.assertNotEqual(self.tool("verify").returncode, 0)
            self.lock.write_text(json.dumps(profile))
        version = self.binary.parents[1]
        version.rename(version.with_name("2.0"))
        self.assertNotEqual(self.tool("verify").returncode, 0)

    def test_locked_bootstrap_rejects_divergence_before_effects(self):
        self.assert_ok(self.tool("capture"))
        self.library.write_bytes(b"changed XS code")
        result = self.bootstrap("--locked", str(self.lock), "--skip-brew", "--skip-perl", "--skip-lisp")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("nessuna installazione o collegamento", result.stderr)
        self.assertFalse(self.log.exists())
        self.assertFalse((self.home / ".config").exists())
        self.assertFalse((self.home / ".local").exists())

    def test_verifying_null_lock_preserves_it_and_blocks_locked_bootstrap(self):
        self.lock.write_text("null\n")
        self.perl_metadata.unlink()
        result = self.tool("verify", "--require-complete")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Formato del lock non supportato", result.stderr)
        self.assertEqual("null\n", self.lock.read_text())
        result = self.bootstrap("--locked", str(self.lock))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("nessuna installazione o collegamento", result.stderr)
        self.assertEqual("null\n", self.lock.read_text())
        self.assertFalse(self.log.exists())
        self.assertFalse((self.home / ".config").exists())
        self.assertFalse((self.home / ".local").exists())

    def test_locked_bootstrap_requires_a_complete_profile(self):
        (self.root / "Brewfile").write_text('brew "missing"\n')
        self.assert_ok(self.tool("capture"))
        self.assert_ok(self.tool("verify"))
        result = self.bootstrap("--locked", str(self.lock))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("incompleta", result.stderr)
        self.assertFalse(self.log.exists())
        self.assertFalse((self.home / ".config").exists())

    def test_partial_packlists_are_recorded_without_forcing_perl_reinstallation(self):
        with self.packlist.open("a") as output:
            output.write(str(self.directory / "missing-manpage") + "\n")
        self.assert_ok(self.tool("check-perl"))
        self.assert_ok(self.tool("capture"))
        self.assert_ok(self.tool("verify"))
        self.assertNotEqual(self.tool("verify", "--require-complete").returncode, 0)
        self.assertIn("missing-manpage", self.lock.read_text())

    def test_matching_locked_bootstrap_skips_package_resolvers(self):
        self.assert_ok(self.tool("capture"))
        self.assert_ok(self.bootstrap("--locked", str(self.lock)))
        self.assertEqual(self.log.read_text().splitlines(), ["install"])

    def test_pinned_download_rejects_changed_bytes(self):
        directory = self.directory / "downloads"
        with patch.object(MODULE.urllib.request, "urlopen", return_value=io.BytesIO(b"tampered")):
            with self.assertRaisesRegex(ValueError, "SHA256"):
                MODULE.fetch_quicklisp(self.root, directory)
        self.assertFalse((directory / "quicklisp.lisp").exists())
        MODULE.fetch_quicklisp(self.root, directory)
        self.assertEqual((directory / "distinfo.txt").read_bytes(), self.dist.read_bytes())

    def test_perl_constraints_and_quicklisp_release_are_checked(self):
        self.assert_ok(self.tool("check-perl"))
        self.assert_ok(self.tool("check-quicklisp"))
        metadata = json.loads(self.perl_metadata.read_text())
        metadata["modules"]["Example::Checker"]["version"] = "2.0"
        self.perl_metadata.write_text(json.dumps(metadata))
        self.assertNotEqual(self.tool("check-perl").returncode, 0)
        self.dist.write_text("different release")
        self.assertNotEqual(self.tool("check-quicklisp").returncode, 0)

    def test_quicklisp_failure_cleans_the_installer_directory(self):
        shutil.rmtree(self.home / "quicklisp")
        # Keep the pinned descriptor outside the installation being simulated.
        descriptor = self.directory / "distinfo.txt"
        descriptor.write_text("name: quicklisp\nversion: 2026-01-01\n")
        pins_path = self.root / "bin/gdev-bootstrap-pins.json"
        pins = json.loads(pins_path.read_text())
        pins["quicklisp"]["dist"]["url"] = descriptor.as_uri()
        pins_path.write_text(json.dumps(pins))
        before = set(self.directory.iterdir())
        result = self.bootstrap("--skip-brew", "--skip-perl")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("sbcl", self.log.read_text())
        new = set(self.directory.iterdir()) - before
        self.assertEqual(new, {self.log})
        self.assertFalse((self.home / ".config").exists())


if __name__ == "__main__":
    unittest.main()
