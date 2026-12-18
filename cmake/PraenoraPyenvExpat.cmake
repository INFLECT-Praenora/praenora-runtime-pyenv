# Linux only: Expat, an external project built from its release archive
# (cmake/PraenoraPyenvVersions.cmake), downloaded during the build and checked against its SHA-256.
# The wheels of python-libsbml, python-libsedml, python-libnuml and python-libcombine need
# libexpat.so.1 from the system, which minimal systems lack; the bundle step copies the library
# into <bundle>/python/lib and gives the extension modules that need it a run path to it
# (docs/upstreams.md#expat).
#
# Defines, on Linux:
#   target pyenv_expat
#   PRAENORA_PYENV_EXPAT_PREFIX      Expat's installation in the build tree
#   PRAENORA_PYENV_EXPAT_SOURCE_DIR  the unpacked archive, which holds the license files

include_guard(GLOBAL)
include(ExternalProject)

set(_praenora_pyenv_expat_work "${PROJECT_BINARY_DIR}/work/expat")
set(PRAENORA_PYENV_EXPAT_PREFIX "${_praenora_pyenv_expat_work}/install")
set(PRAENORA_PYENV_EXPAT_SOURCE_DIR "${_praenora_pyenv_expat_work}/src")

set(_praenora_pyenv_expat_args
    "-DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}"
    "-DCMAKE_BUILD_TYPE=Release"
    "-DCMAKE_INSTALL_PREFIX=${PRAENORA_PYENV_EXPAT_PREFIX}"
    -DCMAKE_INSTALL_LIBDIR=lib
    -DCMAKE_INSTALL_MESSAGE=LAZY
    -DEXPAT_SHARED_LIBS=ON
    -DEXPAT_BUILD_TOOLS=OFF
    -DEXPAT_BUILD_EXAMPLES=OFF
    -DEXPAT_BUILD_TESTS=OFF
    -DEXPAT_BUILD_DOCS=OFF
    -DEXPAT_BUILD_FUZZERS=OFF
    -DEXPAT_BUILD_PKGCONFIG=OFF
    -G Ninja)
if(CMAKE_C_COMPILER_LAUNCHER)
    list(APPEND _praenora_pyenv_expat_args
        "-DCMAKE_C_COMPILER_LAUNCHER=${CMAKE_C_COMPILER_LAUNCHER}")
endif()

ExternalProject_Add(pyenv_expat
    URL "${PRAENORA_PYENV_EXPAT_URL}"
    URL_HASH "SHA256=${PRAENORA_PYENV_EXPAT_SHA256}"
    TLS_VERIFY ON
    DOWNLOAD_DIR "${PROJECT_BINARY_DIR}/downloads"
    SOURCE_DIR "${PRAENORA_PYENV_EXPAT_SOURCE_DIR}"
    BINARY_DIR "${_praenora_pyenv_expat_work}/build"
    INSTALL_DIR "${PRAENORA_PYENV_EXPAT_PREFIX}"
    CMAKE_ARGS ${_praenora_pyenv_expat_args}
    UPDATE_COMMAND ""
    USES_TERMINAL_DOWNLOAD ON
    USES_TERMINAL_CONFIGURE ON
    USES_TERMINAL_BUILD ON
    USES_TERMINAL_INSTALL ON)
