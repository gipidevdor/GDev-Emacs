#!/usr/bin/env python3
"""Capture and verify an installed toolchain profile without resolving packages.

Copyright (C) 2026 Giacomo Picchiarelli
SPDX-License-Identifier: GPL-3.0-or-later
"""

import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import shutil
import stat
import subprocess
import sys
import tempfile
import urllib.request

ROOT = Path(__file__).resolve().parent.parent


def digest(path):
    result = hashlib.sha256()
    before = path.stat()
    with path.open("rb") as source:
        for block in iter(lambda: source.read(1024 * 1024), b""):
            result.update(block)
    after = path.stat()
    if (before.st_ino, before.st_size, before.st_mtime_ns) != (after.st_ino, after.st_size, after.st_mtime_ns):
        raise ValueError(f"File cambiato durante la cattura: {path}")
    return result.hexdigest()


def tree(path, excluded=()):
    """Hash names, permissions, symlink targets and all regular file contents."""
    result = hashlib.sha256()
    count = size = 0
    for directory, dirs, files in os.walk(path, followlinks=False):
        dirs[:] = sorted(name for name in dirs
                         if (Path(directory).relative_to(path) / name).as_posix() not in excluded)
        for name in sorted(dirs + files):
            item = Path(directory) / name
            relative = item.relative_to(path).as_posix()
            info = item.lstat()
            if item.is_symlink():
                value = [relative, "link", os.readlink(item)]
            elif item.is_file():
                value = [relative, "file", stat.S_IMODE(info.st_mode), digest(item)]
                size += info.st_size
            elif item.is_dir():
                value = [relative, "directory", stat.S_IMODE(info.st_mode)]
            else:
                raise ValueError(f"File non supportato: {item}")
            result.update(json.dumps(value, ensure_ascii=True).encode() + b"\n")
            count += 1
    return {"sha256": result.hexdigest(), "entries": count, "bytes": size}


def run(*command):
    env = dict(os.environ, HOMEBREW_NO_AUTO_UPDATE="1", HOMEBREW_NO_ANALYTICS="1",
               HOMEBREW_NO_INSTALL_FROM_API="1", NYTPROF="start=no:file=/dev/null")
    # Some Perl profilers write on require even without calling import.
    with tempfile.TemporaryDirectory(prefix="gdev-toolchain-probe-") as directory:
        return subprocess.run(command, check=True, text=True, stdout=subprocess.PIPE,
                              stderr=subprocess.PIPE, env=env, cwd=directory).stdout.strip()


def homebrew(brew, root):
    prefix = Path(run(brew, "--prefix"))
    cellar = Path(run(brew, "--cellar"))
    caskroom = Path(run(brew, "--caskroom"))
    formulae = {}
    for package in sorted(cellar.iterdir()):
        if package.is_dir() and not package.name.startswith("."):
            formulae[package.name] = {version.name: tree(version) for version in sorted(package.iterdir())
                                     if version.is_dir() and not version.name.startswith(".")}
    casks = {}
    if caskroom.is_dir():
        for package in sorted(caskroom.iterdir()):
            if package.is_dir() and not package.name.startswith("."):
                # Caskroom keeps app symlinks; hash the installed app as well.
                apps = {str(item.resolve()): tree(item.resolve()) for item in package.rglob("*.app")
                        if item.is_symlink() and item.resolve().is_dir()}
                casks[package.name] = {"contents": tree(package), "applications": apps}
    required = re.findall(r'^(brew|cask)\s+"([^"]+)"', (root / "Brewfile").read_text(), re.M)
    missing = [name for kind, name in required
               if name not in (formulae if kind == "brew" else casks)]
    return {"version": run(brew, "--version"), "prefix": str(prefix), "cellar": str(cellar),
            "caskroom": str(caskroom), "formulae": formulae, "casks": casks}, missing


PERL_PROBE = r'''
use Config; use JSON::PP; use DynaLoader;
my (%modules, @missing, @packlists);
for my $module (@ARGV) {
    (my $file = "$module.pm") =~ s{::}{/}g;
    if (eval { require $file; 1 }) {
        no strict 'refs';
        $modules{$module} = {version => "${\($module->VERSION // '')}", path => $INC{$file}};
        (my $auto = "auto/$module/.packlist") =~ s{::}{/}g;
        push @packlists, grep { -f $_ } map { "$_/$auto" } grep { !ref $_ } @INC;
    } else { push @missing, $module; }
}
print JSON::PP->new->canonical->encode({version => "$^V", arch => $Config{archname},
    modules => \%modules, missing => \@missing, packlists => \@packlists,
    files => [values %INC, @DynaLoader::dl_shared_objects]});
'''


def perl_profile(perl, manifest, contents=True):
    declarations = re.findall(r"^(requires|recommends)\s+'([^']+)'(?:\s*,\s*'([^']+)')?",
                              manifest.read_text(), re.M)
    result = json.loads(run(perl, "-e", PERL_PROBE, *(name for _, name, _ in declarations)))
    files = {Path(name).resolve() for name in result.pop("files") if Path(name).is_file()}
    missing_files = []
    for packlist in result.pop("packlists") if contents else ():
        files.add(Path(packlist).resolve())
        for name in Path(packlist).read_text().splitlines():
            if not Path(name).is_file():
                missing_files.append(name)
            else:
                files.add(Path(name).resolve())
    result["files"] = {str(path): digest(path) for path in sorted(files)} if contents else {}
    result["missing_files"] = sorted(set(missing_files))
    executable = Path(shutil.which(perl) or perl).resolve()
    result["executable"] = {"path": str(executable), "sha256": digest(executable)}
    missing = []
    for kind, name, constraint in declarations:
        if kind == "requires":
            if name not in result["modules"]:
                missing.append(name)
            elif constraint.startswith("==") and result["modules"][name]["version"] != constraint[2:].strip():
                missing.append(f"{name} {constraint}")
    return result, missing + [f"file: {name}" for name in result["missing_files"]]


def check_quicklisp(root, directory):
    pins = json.loads((root / "bin/gdev-bootstrap-pins.json").read_text())["quicklisp"]
    if digest(directory / "dists/quicklisp/distinfo.txt") != pins["dist"]["sha256"]:
        raise ValueError("La distribuzione Quicklisp installata non corrisponde al rilascio fissato")
    info = (directory / "client-info.sexp").read_text()
    if not re.search(r':version\s+"' + re.escape(pins["client_version"]) + r'"', info):
        raise ValueError("Il client Quicklisp installato non corrisponde al rilascio fissato")


def capture(root, home, brew, perl):
    brew_profile, brew_missing = homebrew(brew, root)
    cpan, cpan_missing = perl_profile(perl, root / "cpanfile")
    ql = home / "quicklisp"
    quicklisp = {"root": str(ql), "contents": tree(ql, ("tmp", "local-projects"))} if ql.is_dir() else None
    ql_missing = [] if (ql / "setup.lisp").is_file() and any((ql / "dists/quicklisp/software").glob("clhs-*")) else ["Quicklisp/clhs"]
    if not ql_missing:
        try:
            check_quicklisp(root, ql)
        except (OSError, ValueError) as error:
            ql_missing.append(str(error))
    missing = {"homebrew": brew_missing, "cpan": cpan_missing,
               "quicklisp": ql_missing}
    return {"schema_version": 1, "scope": "installed-profile",
            "platform": {"system": platform.system(), "machine": platform.machine(),
                         "release": platform.release(), "macos": platform.mac_ver()[0]},
            "manifests": {name: digest(root / name) for name in
                          ("Brewfile", "cpanfile", "bin/gdev-bootstrap-pins.json")},
            "homebrew": brew_profile, "cpan": cpan, "quicklisp": quicklisp, "missing": missing}


def differences(wanted, actual, location="profile"):
    if isinstance(wanted, dict) and isinstance(actual, dict):
        for key in sorted(wanted.keys() | actual.keys()):
            if key not in wanted or key not in actual:
                yield f"{location}.{key}"
            else:
                yield from differences(wanted[key], actual[key], f"{location}.{key}")
    elif wanted != actual:
        yield location


def fetch_quicklisp(root, directory):
    """Download only the pinned installer and distribution descriptor, never run them."""
    pins = json.loads((root / "bin/gdev-bootstrap-pins.json").read_text())["quicklisp"]
    directory.mkdir(parents=True, exist_ok=True)
    for name in ("installer", "dist"):
        pin = pins[name]
        with urllib.request.urlopen(pin["url"], timeout=30) as response:
            data = response.read()
        if hashlib.sha256(data).hexdigest() != pin["sha256"]:
            raise ValueError(f"SHA256 Quicklisp diverso: {name}")
        (directory / ("quicklisp.lisp" if name == "installer" else "distinfo.txt")).write_bytes(data)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("capture", "verify", "fetch-quicklisp", "check-perl", "check-quicklisp"))
    parser.add_argument("path", type=Path)
    parser.add_argument("--root", type=Path, default=ROOT)
    parser.add_argument("--home", type=Path, default=Path.home())
    parser.add_argument("--brew", default="brew")
    parser.add_argument("--perl", default="perl")
    parser.add_argument("--require-complete", action="store_true")
    args = parser.parse_args()
    try:
        if args.action == "fetch-quicklisp":
            fetch_quicklisp(args.root, args.path)
            return 0
        if args.action == "check-perl":
            _, missing = perl_profile(args.perl, args.path, contents=False)
            if missing:
                raise ValueError("Moduli Perl mancanti o diversi: " + ", ".join(missing))
            return 0
        if args.action == "check-quicklisp":
            check_quicklisp(args.root, args.path)
            return 0
        wanted = json.loads(args.path.read_text()) if args.action == "verify" else None
        if wanted is not None and (not isinstance(wanted, dict) or wanted.get("schema_version") != 1 or
                                   wanted.get("scope") != "installed-profile" or
                                   not isinstance(wanted.get("missing", {}), dict)):
            raise ValueError("Formato del lock non supportato")
        if wanted is not None and args.require_complete and any(wanted.get("missing", {}).values()):
            raise ValueError("Toolchain incompleta nel lock: " + json.dumps(wanted["missing"], ensure_ascii=False))
        actual = capture(args.root, args.home, args.brew, args.perl)
        if wanted is not None:
            changes = list(differences(wanted, actual))
            if changes:
                raise ValueError("Profilo diverso dal lock: " + ", ".join(changes[:12]))
            if args.require_complete and any(actual["missing"].values()):
                raise ValueError("Toolchain incompleta: " + json.dumps(actual["missing"], ensure_ascii=False))
            print("Toolchain verificata: versioni e contenuti del profilo corrispondono.")
        else:
            args.path.write_text(json.dumps(actual, ensure_ascii=False, sort_keys=True, indent=2) + "\n")
            print(f"Profilo acquisito in {args.path}; assenti: {json.dumps(actual['missing'], ensure_ascii=False)}")
        return 0
    except (OSError, ValueError, subprocess.SubprocessError) as error:
        print(f"Toolchain: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
