# Upstreams

The bundle is built from upstream projects that change often and without announcement. This
document lists each upstream, how it is pinned, the checks that stop a build or a test when it
changes in a way that affects the bundle, and what is known about it. How to update a pin is in
[building.md](building.md#updating-an-upstream).

## Pins

| Upstream | Pinned at | How |
|---|---|---|
| [inflect-sim-core](https://github.com/INFLECT-Praenora/inflect-sim-core) | commit `9a05cf5` (`main`; no tags or releases exist) | submodule `external/inflect-sim-core` |
| [BioGears](https://github.com/BioGearsEngine/core) | tag `8.2.0` (`c5227b6`) | submodule `external/biogears` |
| [pybiogears](https://github.com/vivarium-collective/pybiogears) | commit `01db2ef` (`main`; untagged) | submodule `external/pybiogears` |
| [Xerces-C](https://github.com/apache/xerces-c) | tag `v3.3.0` | submodule `external/xerces-c` |
| [Expat](https://github.com/libexpat/libexpat) (Linux) | release 2.11.0, tag `R_2_11_0` (`bbdb35e`) | release archive URL and SHA-256 |
| [Eigen](https://gitlab.com/libeigen/eigen) | tag `3.4.0` | submodule `external/eigen` |
| CPython 3.12.16 | python-build-standalone release `20261123` | archive URL and SHA-256 per platform |
| Python distributions | exact versions, with hashes; git sources by commit | `uv.lock`, from `pyproject.toml` |
| [tensorstore](https://github.com/google/tensorstore) | 0.1.87, the version of TensorStore in praenora-runtime-deps ([TensorStore](#tensorstore)) | `==` in `pyproject.toml`; wheels from PyPI, with hashes in `uv.lock` |
| Build backends | hatchling, maturin, pybind11, scikit-build-core, setuptools, wheel, and packaging, pathspec, pluggy, trove-classifiers, which they require | `build-constraint-dependencies` in `pyproject.toml` |
| uv | 0.11.28 | `required-version` in `pyproject.toml`, checked at configuration |

`cmake/PraenoraPyenvVersions.cmake` holds the pins; the git sources of inflect-sim-core's engines
(viva-tellurium, viva-copasi, viva-biogears, viva-rust-core) are pinned by commit in
inflect-sim-core's own `pyproject.toml`, the git sources they require by its
[override-dependencies](#overrides), and `uv.lock` records them.

## Guards

Each guard stops the configuration, the build or a test, with a message that names the change:

| Change upstream | Guard |
|---|---|
| A submodule at another commit, or missing | Configuration (`praenora_pyenv_check_upstream`); the new commit installs the environment again and rebuilds what is built from it. |
| inflect-sim-core's code changes | `bundle.manifest` compares the installed `viva_simulation_core` with the submodule. |
| Tracked files of a submodule changed | The manifest records `modified`; the workflow refuses the bundle. |
| inflect-sim-core's dependencies or extras change | `uv lock --check` at configuration: the lock no longer matches. |
| inflect-sim-core pins other revisions of viva-superpowers or viva-workspace | Configuration compares them with `PRAENORA_PYENV_VIVA_SOURCES`. |
| inflect-sim-core's override-dependencies change | Configuration compares them with those of `pyproject.toml` (`praenora_pyenv_check_overrides`). |
| inflect-sim-core pairs viva-biogears with another pybiogears commit | Configuration compares `[tool.simulation-core.biogears]` with the pybiogears pin and the viva-biogears commit of `uv.lock` (`praenora_pyenv_check_biogears_pair`). |
| A distribution's version changes | The bundle step compares it with `PRAENORA_PYENV_EXPECTED_VERSIONS`. |
| An excluded distribution comes back | The bundle step and `python.unittest`. |
| A distribution without license files appears | The bundle step, unless it is on `PRAENORA_PYENV_LICENSE_ALLOWLIST`. |
| A Linux binary starts to need a library of the system other than glibc's, the GCC runtime's and zlib's | `bundle.manifest` compares it with `PRAENORA_PYENV_LINUX_SYSTEM_LIBRARIES`, also when the build machine has the library. |
| The Linux bundle does not run on a minimal system | The workflow runs `tests/run_minimal.cmake` on the Linux archive ([building.md](building.md#on-a-minimal-linux-system)). |
| inflect-sim-core's code starts importing a package the bundle lacks | `python.unittest` imports every module of `viva_simulation_core`. |
| inflect-sim-core adds, removes or renames an engine | `python.unittest` compares `known_engines()` with the engine table. |
| The entry points change | `python.unittest` checks `simulate`, `SimulationRequest`, `SimulationResult`, `VerificationReport`, `catalog`, `call`, `connect`, `run`. |
| An engine stops working, or returns non-finite values | `python.unittest` runs a model with each enabled engine. |
| tensorstore is missing, or tensorstore and zarr no longer read each other's stores or one that C++ TensorStore wrote | `python.unittest` (`tests/python/test_tensorstore.py`). |
| Upstream branches move before a pin does | [The drift report](#the-drift-report). |

## inflect-sim-core

The bundle holds its simulation capability: the package `viva_simulation_core` and the engines
that its extras install. Not included: the workbench, dashboards, reports, investigations and
studies, and the extras `serve`, `dev`, `julia`, `pysces` and `models-db` (inflect-models-db).

### Excluded distributions

inflect-sim-core requires `vivarium-workbench` (a web dashboard with FastAPI, Playwright and other
packages) and `bigraph-viz` for its workbench and reports, and viva-biogears requires `bigraph-viz`
too. `pyproject.toml` removes both from every resolution through `override-dependencies`;
`PRAENORA_PYENV_EXCLUDED_DISTRIBUTIONS` lists them. Other packages that
inflect-sim-core lists for reports (plotly, jinja2, pypdf) stay, because tellurium or
viva-superpowers requires them.

### Overrides

inflect-sim-core pins distributions that it does not require itself, such as engine-core, which
its engine wrappers require, in its `[tool.uv] override-dependencies`. uv applies a project's
overrides only when it locks that project, so `pyproject.toml` repeats each entry as
inflect-sim-core states it. Configuration stops when the two differ. The exceptions are the
excluded distributions and those that `PRAENORA_PYENV_OVERRIDES_NOT_REPEATED` names, with the
reason: viva-superpowers, which the `biogears` extra names at the revision of
`PRAENORA_PYENV_VIVA_SOURCES` (inflect-sim-core asks for its `evaluator` extra, for the workbench),
and viva-basic-processes, which only the workbench requires.

### Engines

| Engine | Extra | Built from source | Default |
|---|---|---|---|
| `tellurium` | none needed: inflect-sim-core's base dependencies (viva-tellurium, tellurium, libroadrunner) | viva-tellurium | always |
| `copasi` | copasi (viva-copasi, python-copasi, copasi-basico) | viva-copasi | yes |
| `biogears` | biogears (viva-biogears, viva-superpowers, pybiogears) | BioGears, Xerces-C, pybiogears | yes, not on Windows |
| `rust` | rust (viva-rust-core) | viva-rust-core (Rust) | yes |
| `surrogate` | surrogate (viva-torch, PyTorch) | viva-torch | no; not verified |
| `impulse` | impulse (viva-impulse) | viva-impulse | no |
| `julia` | none | | not available: juliacall downloads a Julia runtime and its packages when it is first imported |

`cmake/PraenoraPyenvEngines.cmake` holds the table. Adding an engine takes a row there, an extra in
`pyproject.toml`, a re-lock and a check in `tests/python`. The `tellurium` extra remains and adds
nothing, as inflect-sim-core's does.

Unsupported parts of inflect-sim-core: the composites that need an engine the bundle does not hold,
such as `sepsis_hybrid` without the impulse engine, and `capability_cards` without the biogears
engine, which brings viva-superpowers. The model files that the sepsis composites load are part of
the package, so `sepsis_sbml` runs in the bundle.

### Known upstream issues

- **viva-rust-core has no `Cargo.lock`.** cargo resolves its crates when it builds them, so a build
  may download newer crate versions.

## BioGears

The `biogears` engine runs BioGears 8.2.0 through pybiogears, built against it, and viva-biogears.

- BioGears takes its version from `git describe --tags`; configuration fetches the tag `8.2.0` into
  the submodule when it is missing.
- viva-biogears requires viva-superpowers; the `biogears` extra names it, so that uv takes it at
  the revision that inflect-sim-core pins.
- pybiogears and viva-biogears must match: a pair that does not match returns NaN, which
  `python.unittest` detects. inflect-sim-core states the pair in its `pyproject.toml`
  (`[tool.simulation-core.biogears]`), and configuration stops when the pybiogears pin or the
  viva-biogears commit of `uv.lock` differs from it; when inflect-sim-core moves viva-biogears,
  pybiogears moves to the commit that it names.
- The build reproduces what pybiogears' `scripts/install_biogears.sh` does after installing
  BioGears (generated schema headers, the data directory, load paths on macOS), in CMake.
- Not supported on Windows: pybiogears' build script covers macOS and Linux only, and
  CodeSynthesis XSD has no package on the Windows runner.

## Expat

The Linux wheels of python-libsbml 5.21.2, python-libsedml 2.0.34, python-libnuml 1.1.8 and
python-libcombine 0.2.20, which tellurium requires, are built against Expat and need
`libexpat.so.1` from the system; they have no run path. auditwheel 6.4.2 finds each wheel
consistent with its manylinux tag: its manylinux policies count `libexpat.so.1`, like `libz.so.1`,
among the libraries that a system provides. Minimal systems, such as the image
`debian:trixie-slim`, lack it; there, `import libsbml` fails, and `import tellurium` fails with
`No module named 'tesbml'`.

On Linux, the build therefore compiles Expat from its release archive, pinned by URL and SHA-256
in `cmake/PraenoraPyenvVersions.cmake` (`PRAENORA_PYENV_EXPAT_*`), as a shared library only
(no tools, examples, tests or documentation), and the bundle step installs `libexpat.so.1` into
`python/lib` ([building.md](building.md#what-the-build-does)). The extension modules use no
versioned symbols of Expat, and the interpreter, which loads extension modules with `RTLD_NOW`,
resolves all their symbols against Expat 2.11.0 when it imports them. The manifest records the
archive and its SHA-256 (`upstreams.expat`). The macOS and Windows bundles do not hold Expat. Expat
is not a submodule and the drift report does not follow it; a new release is taken by hand
([building.md](building.md#updating-an-upstream)).

## TensorStore

Every bundle holds the Python package `tensorstore`, whatever its engines. The bundles of
[praenora-runtime-deps](https://github.com/INFLECT-Praenora/praenora-runtime-deps) hold TensorStore
for C++ from version 0.3.0 (on its branch `develop`; not released when version 0.4.0 of this
repository was prepared), so Python and C++ modules can read and write the same zarr v3 stores with
the same library ([outputs.md](outputs.md#zarr-stores-shared-with-c-modules)).

- **Equal versions.** The version of `tensorstore` is the version of TensorStore in
  praenora-runtime-deps, so that both sides get the same behavior from the same release. This is a
  policy, not a requirement of linking: the wheel holds its own copy of the C++ library, and the two
  sides share only the store on disk. No check of this repository compares the two versions; a
  change in one repository needs the matching change in the other.
- **What a consumer can compare.** `components.tensorstore.version` in `praenora-runtime-deps.json`,
  and the `version` of the `tensorstore` entry of `distributions` in `praenora-runtime-pyenv.json`.
- **The C++ store of the checks.** `tests/cpp_store/store` holds three small arrays that use every
  codec of praenora-runtime-deps' TensorStore. `tests/cpp_store/write_store.cpp` wrote them with
  TensorStore 0.1.87, built on Linux x86-64 from the sources and with the options of
  praenora-runtime-deps' commit `dab238d`, not with a released bundle. git keeps their bytes as
  they are (`.gitattributes`).
- **ml-dtypes**, which tensorstore requires, is the only other distribution that it adds.

The drift report does not follow tensorstore; a new version is taken by hand, together with
praenora-runtime-deps ([building.md](building.md#updating-an-upstream)).

## The drift report

`tools/upstream_drift.py` compares the head of each upstream that follows a branch (inflect-sim-core
and pybiogears, `PRAENORA_PYENV_<UP>_BRANCH`) with its pin, and reports the new commits and the
changes of inflect-sim-core's dependencies, extras, `[tool.uv.sources]`,
`[tool.uv] override-dependencies`, BioGears pair (`[tool.simulation-core.biogears]`) and engines.
It builds nothing and changes no pin.

```sh
install/macos-arm64-release/python/bin/python3.12 tools/upstream_drift.py
```

It exits with 0 when no upstream moved, 1 when one did, and 2 when one could not be read. The
workflow runs it every Monday ([releasing.md](releasing.md#the-workflow)); a failed run means that
an upstream moved, and a maintainer decides whether to update its pin.
