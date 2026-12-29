# What the bundle is built from: the CPython archives, the tools, the upstream submodules, the
# distributions the bundle must not hold, and the format version of the manifest. A change here
# changes the bundle; raise the version in CMakeLists.txt with it (docs/outputs.md#versions).
#
# Defines:
#   PRAENORA_PYENV_MANIFEST_VERSION       format version of praenora-runtime-pyenv.json
#   PRAENORA_PYENV_PYTHON_VERSION, _ABI   the CPython version and its ABI tag
#   PRAENORA_PYENV_PYTHON_RELEASE         the python-build-standalone release
#   PRAENORA_PYENV_PYTHON_BASE_URL        where its archives are
#   PRAENORA_PYENV_PYTHON_<OS>_<ARCH>_ARCHIVE, _SHA256
#                                         the archive of each platform and its SHA-256, with
#                                         <OS>_<ARCH> one of MACOS_ARM64, LINUX_X86_64,
#                                         WINDOWS_X86_64
#   PRAENORA_PYENV_UV_VERSION             the uv version that locks and installs
#   PRAENORA_PYENV_RUST_MIN_VERSION       the oldest Rust that builds the rust engine
#   PRAENORA_PYENV_UPSTREAMS              the submodules, by name
#   PRAENORA_PYENV_<UP>_REPOSITORY, _REF, _COMMIT, _BRANCH, _PATH, _LICENSES
#                                         for each upstream, <UP> being its name in upper case with
#                                         '-' as '_': its repository, the tag or commit it is
#                                         pinned at, the commit, the branch the drift report
#                                         follows (empty for a release tag), its path below the
#                                         source directory and its license files (paths in it)
#   PRAENORA_PYENV_EXPAT_REPOSITORY, _REF, _COMMIT, _VERSION, _URL, _SHA256, _LICENSES
#                                         Expat, built from its release archive on Linux: its
#                                         repository, the release tag and its commit, the version,
#                                         the archive's URL and SHA-256, and its license files
#                                         (paths in the archive)
#   PRAENORA_PYENV_LINUX_SYSTEM_LIBRARIES the libraries that the Linux bundle's binaries may load
#                                         from the system
#   PRAENORA_PYENV_LINUX_CHECK_IMAGE      the container image of the check on a minimal Linux system
#   PRAENORA_PYENV_VIVA_SOURCES           name=revision of the git sources this repository's
#                                         pyproject.toml pins as inflect-sim-core's does
#   PRAENORA_PYENV_OVERRIDES_NOT_REPEATED distributions whose entries of inflect-sim-core's
#                                         override-dependencies pyproject.toml does not repeat
#   PRAENORA_PYENV_EXCLUDED_DISTRIBUTIONS distributions the bundle must not hold
#   PRAENORA_PYENV_EXPECTED_VERSIONS      name=version of the installed distributions the bundle
#                                         step checks
#   PRAENORA_PYENV_LICENSE_ALLOWLIST      name=license of installed distributions that ship no
#                                         license file

include_guard(GLOBAL)

set(PRAENORA_PYENV_MANIFEST_VERSION 1)

# CPython: python-build-standalone's install_only archives (unstripped), with the SHA-256 values of
# the release's SHA256SUMS file.
set(PRAENORA_PYENV_PYTHON_VERSION "3.12.16")
set(PRAENORA_PYENV_PYTHON_ABI "cp312")
set(PRAENORA_PYENV_PYTHON_RELEASE "20261123")
set(PRAENORA_PYENV_PYTHON_BASE_URL
    "https://github.com/astral-sh/python-build-standalone/releases/download/20261123")
set(_praenora_pyenv_python "cpython-3.12.16+20261123")
set(PRAENORA_PYENV_PYTHON_MACOS_ARM64_ARCHIVE
    "${_praenora_pyenv_python}-aarch64-apple-darwin-install_only.tar.gz")
set(PRAENORA_PYENV_PYTHON_MACOS_ARM64_SHA256
    "4068a8a2355083e29f84138c1c6ce70654e5833424bbe79e63289031a11fd8b2")
set(PRAENORA_PYENV_PYTHON_LINUX_X86_64_ARCHIVE
    "${_praenora_pyenv_python}-x86_64-unknown-linux-gnu-install_only.tar.gz")
set(PRAENORA_PYENV_PYTHON_LINUX_X86_64_SHA256
    "386028a53cceb3be3c1ef8d8828f707d7d3aab67631049f9806e0fb3665a40c8")
set(PRAENORA_PYENV_PYTHON_WINDOWS_X86_64_ARCHIVE
    "${_praenora_pyenv_python}-x86_64-pc-windows-msvc-install_only.tar.gz")
set(PRAENORA_PYENV_PYTHON_WINDOWS_X86_64_SHA256
    "93584a7bee14bf6b91a03efdbb128419147279a64934fbc95934c9f53e1191e5")

set(PRAENORA_PYENV_UV_VERSION "0.11.28")

# The oldest Rust that builds viva-rust-core: the rust-version of PyO3 0.29, which it uses.
set(PRAENORA_PYENV_RUST_MIN_VERSION "1.83")

# Upstream submodules (docs/upstreams.md).
set(PRAENORA_PYENV_UPSTREAMS inflect-sim-core biogears pybiogears xerces-c eigen)

set(PRAENORA_PYENV_INFLECT_SIM_CORE_REPOSITORY
    "https://github.com/INFLECT-Praenora/inflect-sim-core")
set(PRAENORA_PYENV_INFLECT_SIM_CORE_REF "9a05cf507ffc135db69393e1bcace5919bd39633")
set(PRAENORA_PYENV_INFLECT_SIM_CORE_COMMIT "9a05cf507ffc135db69393e1bcace5919bd39633")
set(PRAENORA_PYENV_INFLECT_SIM_CORE_BRANCH "main")
set(PRAENORA_PYENV_INFLECT_SIM_CORE_PATH "external/inflect-sim-core")
set(PRAENORA_PYENV_INFLECT_SIM_CORE_LICENSES "LICENSE")

set(PRAENORA_PYENV_BIOGEARS_REPOSITORY "https://github.com/BioGearsEngine/core")
set(PRAENORA_PYENV_BIOGEARS_REF "8.2.0")
set(PRAENORA_PYENV_BIOGEARS_COMMIT "c5227b63888a7b600087f6aeff7c5649d9b7e8f9")
set(PRAENORA_PYENV_BIOGEARS_BRANCH "")
set(PRAENORA_PYENV_BIOGEARS_PATH "external/biogears")
set(PRAENORA_PYENV_BIOGEARS_LICENSES "LICENSE.txt")

set(PRAENORA_PYENV_PYBIOGEARS_REPOSITORY "https://github.com/vivarium-collective/pybiogears")
set(PRAENORA_PYENV_PYBIOGEARS_REF "01db2efc3db1aaae5a01cf8f1ccef725c60d0c30")
set(PRAENORA_PYENV_PYBIOGEARS_COMMIT "01db2efc3db1aaae5a01cf8f1ccef725c60d0c30")
set(PRAENORA_PYENV_PYBIOGEARS_BRANCH "main")
set(PRAENORA_PYENV_PYBIOGEARS_PATH "external/pybiogears")
set(PRAENORA_PYENV_PYBIOGEARS_LICENSES "LICENSE")

set(PRAENORA_PYENV_XERCES_C_REPOSITORY "https://github.com/apache/xerces-c")
set(PRAENORA_PYENV_XERCES_C_REF "v3.3.0")
set(PRAENORA_PYENV_XERCES_C_COMMIT "31b4b3a06105dcd607db9fda9d1883ad7e489bfe")
set(PRAENORA_PYENV_XERCES_C_BRANCH "")
set(PRAENORA_PYENV_XERCES_C_PATH "external/xerces-c")
set(PRAENORA_PYENV_XERCES_C_LICENSES "LICENSE;NOTICE")

set(PRAENORA_PYENV_EIGEN_REPOSITORY "https://gitlab.com/libeigen/eigen")
set(PRAENORA_PYENV_EIGEN_REF "3.4.0")
set(PRAENORA_PYENV_EIGEN_COMMIT "3147391d946bb4b6c68edd901f2add6ac1f31f8c")
set(PRAENORA_PYENV_EIGEN_BRANCH "")
set(PRAENORA_PYENV_EIGEN_PATH "external/eigen")
# Eigen is MPL 2.0; some of its files are under the other licenses that COPYING.README names.
set(PRAENORA_PYENV_EIGEN_LICENSES COPYING.README COPYING.MPL2 COPYING.APACHE COPYING.BSD
    COPYING.GPL COPYING.LGPL COPYING.MINPACK)

# Expat, on Linux only (docs/upstreams.md#expat). python-libsbml, python-libsedml, python-libnuml
# and python-libcombine need libexpat.so.1, which the manylinux policy counts as a library of the
# system and which minimal systems lack. The build compiles Expat from this release archive and
# installs libexpat.so.1 into python/lib.
set(PRAENORA_PYENV_EXPAT_REPOSITORY "https://github.com/libexpat/libexpat")
set(PRAENORA_PYENV_EXPAT_REF "R_2_11_0")
set(PRAENORA_PYENV_EXPAT_COMMIT "bbdb35e85b68284cb20ad8876c56e9b80175babb")
set(PRAENORA_PYENV_EXPAT_VERSION "2.11.0")
set(PRAENORA_PYENV_EXPAT_URL
    "https://github.com/libexpat/libexpat/releases/download/R_2_11_0/expat-2.11.0.tar.xz")
set(PRAENORA_PYENV_EXPAT_SHA256
    "61e7614b602201c28a189dafee78f5bceaee192bbde46a930752ff09cf5542fa")
set(PRAENORA_PYENV_EXPAT_LICENSES "COPYING")

# The libraries that the Linux bundle's binaries may load from the system: glibc's, the GCC
# runtime's and zlib's (docs/outputs.md#system-libraries-on-linux). bundle.manifest stops at any
# other library that a binary needs and the bundle does not hold.
set(PRAENORA_PYENV_LINUX_SYSTEM_LIBRARIES
    ld-linux-x86-64.so.2 libc.so.6 libcrypt.so.1 libdl.so.2 libm.so.6 libpthread.so.0 librt.so.1
    libutil.so.1
    libgcc_s.so.1 libstdc++.so.6
    libz.so.1)

# The image of the check on a minimal Linux system (tests/run_minimal.cmake): Debian 13 without
# libexpat, pinned by the digest of its index.
set(PRAENORA_PYENV_LINUX_CHECK_IMAGE "debian:trixie-slim@sha256:\
8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0")

# The git sources that inflect-sim-core pins in its own [tool.uv.sources] and that this
# repository's pyproject.toml names too; configuration stops when the two differ.
set(PRAENORA_PYENV_VIVA_SOURCES
    "viva-superpowers=18caf52de58197094acb6a031da13cd4b30cf698"
    "viva-workspace=4331ef7cb9078eb675a05621abb815e01262cba9")

# pyproject.toml repeats every entry of inflect-sim-core's override-dependencies, which uv applies
# only when it locks inflect-sim-core, but those for the excluded distributions and for these;
# configuration compares the two (docs/upstreams.md#overrides). viva-superpowers: inflect-sim-core
# asks for its evaluator extra, for the workbench; the biogears extra names it at the revision of
# PRAENORA_PYENV_VIVA_SOURCES. viva-basic-processes: only the workbench requires it.
set(PRAENORA_PYENV_OVERRIDES_NOT_REPEATED viva-superpowers viva-basic-processes)

# Distributions that inflect-sim-core requires for its workbench and reports, which
# pyproject.toml removes (docs/upstreams.md#excluded-distributions).
set(PRAENORA_PYENV_EXCLUDED_DISTRIBUTIONS vivarium-workbench bigraph-viz)

# The versions of the distributions that carry the simulation capability and its engines, and of
# tensorstore, as the lock installs them. A re-lock that changes one changes this list in the same
# change; the bundle step stops when an installed version differs. tensorstore has the version of
# praenora-runtime-deps' TensorStore (docs/upstreams.md#tensorstore).
set(PRAENORA_PYENV_EXPECTED_VERSIONS
    "simulation-core=0.0.0"
    "process-bigraph=1.11.2"
    "bigraph-schema=1.9.1"
    "engine-core=0.1.0"
    "viva-tellurium=0.2.4"
    "tellurium=2.2.13.1"
    "libroadrunner=2.12.0"
    "viva-copasi=0.2.2"
    "python-copasi=4.48.311"
    "copasi-basico=0.92"
    "viva-biogears=0.1.3"
    "pybiogears=0.0.1"
    "viva-superpowers=0.34.0"
    "viva-workspace=0.2.0"
    "viva-rust-core=0.1.0"
    "viva-impulse=0.1.0"
    "tensorstore=0.1.87")

# Binaries that the macOS measurement of the bundle (platform.os_min_version) leaves out, as
# regular expressions of their paths, each with the reason: none of them is loaded to simulate.
# debugpy (which tellurium's ipykernel requires) ships a helper for attaching its debugger to
# another process that targets macOS 15.0.
set(PRAENORA_PYENV_OS_MIN_VERSION_IGNORE
    "/debugpy/_vendored/pydevd/pydevd_attach_to_process/")

# Installed distributions that ship no license file, with their license as checked
# (docs/outputs.md#licenses).
set(PRAENORA_PYENV_LICENSE_ALLOWLIST
    "antimony=BSD-3-Clause (libAntimony's LICENSE.txt; the wheel's metadata says MIT)"
    "phrasedml=BSD-3-Clause (phrasedml's LICENSE.txt at tag 1.3.0; the wheel's metadata says MIT)")
