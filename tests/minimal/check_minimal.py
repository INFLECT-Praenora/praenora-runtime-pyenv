"""The Linux bundle on a minimal system (docs/building.md#on-a-minimal-linux-system).

tests/run_minimal.cmake runs this script with the bundle's interpreter in isolated mode, in a
container of a Debian image without libexpat, with the bundle mounted read-only:

    python3.12 -I -B check_minimal.py <bundle> --system <library>... --absent <library>...

1. The image lacks the libraries that --absent names, the libraries that the build puts into the
   bundle; `ldconfig -p` does not list them. Otherwise the image, not the bundle, could provide
   them.
2. ldd finds every library that each ELF file of the bundle needs. A library that it does not
   find fails the check, unless --system names it: the bundle may take that library from the
   system, and the image lacks it. A symbol version that ldd does not find fails the check.
3. The bundle's interpreter, run without LD_LIBRARY_PATH, imports the modules that need
   libexpat.so.1, and tellurium, which imports them; each process maps libexpat.so.1 from the
   bundle only.
"""

import argparse
import os
import re
import subprocess
import sys

MODULES = ["libsbml", "libsedml", "libnuml", "libcombine", "tellurium"]

# Prints the module's version, if it states one, and the files of libexpat.so.1 that the process
# maps, separated by "|", as its last line.
PROBE = """
import importlib, sys
module = importlib.import_module(sys.argv[1])
version = getattr(module, "__version__", "")
with open("/proc/self/maps") as maps:
    expat = sorted({line.split()[-1] for line in maps if "libexpat.so" in line})
print(version + "|" + " ".join(expat))
"""


def elf_files(bundle):
    for directory, _, files in os.walk(bundle):
        for name in sorted(files):
            path = os.path.join(directory, name)
            if os.path.islink(path):
                continue
            with open(path, "rb") as file:
                if file.read(4) == b"\x7fELF":
                    yield path


def ldd(paths):
    """ldd's lines for each path, in groups of files."""
    lines = {}
    for start in range(0, len(paths), 64):
        group = paths[start:start + 64]
        result = subprocess.run(["ldd", *group], capture_output=True, text=True)
        current = group[0]
        for line in (result.stdout + result.stderr).splitlines():
            if line.endswith(":") and line[:-1] in group:
                current = line[:-1]
                continue
            lines.setdefault(current, []).append(line.strip())
    return lines


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("bundle")
    parser.add_argument("--system", nargs="+", default=[])
    parser.add_argument("--absent", nargs="+", default=[])
    arguments = parser.parse_args()
    bundle = os.path.realpath(arguments.bundle)
    failures = []

    with open("/etc/os-release") as release:
        name = re.search(r'^PRETTY_NAME="?([^"\n]*)', release.read(), re.M)
    glibc = subprocess.run(["ldd", "--version"], capture_output=True, text=True)
    print(f"system: {name.group(1) if name else '?'}; {glibc.stdout.splitlines()[0]}")

    # 1. The image lacks the libraries that the build puts into the bundle.
    cache = subprocess.run(["ldconfig", "-p"], capture_output=True, text=True).stdout
    for library in arguments.absent:
        if re.search(rf"^\s*{re.escape(library)} ", cache, re.M):
            failures.append(f"the image provides {library}; the check needs an image without it")
        else:
            print(f"ok: ldconfig -p lists no {library}")

    # 2. ldd finds every library that the ELF files need.
    paths = list(elf_files(bundle))
    system = set()
    lacking = set()
    for path, lines in ldd(paths).items():
        relative = os.path.relpath(path, bundle)
        for line in lines:
            found = re.match(r"(\S+) => (\S+)", line)
            if "version" in line and "not found" in line:
                failures.append(f"{relative}: {line}")
            elif found and found.group(2) == "not":
                if found.group(1) in arguments.system:
                    lacking.add(found.group(1))
                else:
                    failures.append(f"{relative}: {found.group(1)} => not found")
            elif found and not os.path.realpath(found.group(2)).startswith(bundle + os.sep):
                system.add(found.group(1))
    print(f"ldd: {len(paths)} ELF files; libraries from the system: {' '.join(sorted(system))}")
    for library in sorted(lacking):
        print(f"note: the image lacks {library}, which the bundle may take from the system")
    outside = sorted(system - set(arguments.system) - {"linux-vdso.so.1"})
    if outside:
        print(f"note: ldd loads these libraries of the system indirectly: {' '.join(outside)}")

    # 3. The imports, without LD_LIBRARY_PATH.
    environment = {k: v for k, v in os.environ.items() if k != "LD_LIBRARY_PATH"}
    for module in MODULES:
        result = subprocess.run([sys.executable, "-I", "-B", "-c", PROBE, module],
                                capture_output=True, text=True, env=environment)
        if result.returncode != 0:
            last = (result.stderr.strip().splitlines() or ["(no output)"])[-1]
            failures.append(f"import {module}: {last}")
            continue
        version, _, mapped = result.stdout.strip().splitlines()[-1].partition("|")
        mapped = mapped.split()
        outside_bundle = [path for path in mapped if not path.startswith(bundle + os.sep)]
        if outside_bundle:
            failures.append(f"import {module} maps {' '.join(outside_bundle)}")
            continue
        expat = " ".join(os.path.relpath(path, bundle) for path in mapped) or "not mapped"
        print(f"ok: import {module} {version}; libexpat.so.1: {expat}")

    for failure in failures:
        print(f"FAILED: {failure}")
    if failures:
        return 1
    print("ok: the bundle runs on this system")
    return 0


if __name__ == "__main__":
    sys.exit(main())
