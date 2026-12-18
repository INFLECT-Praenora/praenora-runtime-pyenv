# Check of the Linux bundle on a minimal system: runs tests/minimal/check_minimal.py with the
# bundle's interpreter in a container of PRAENORA_PYENV_LINUX_CHECK_IMAGE, a Debian image without
# libexpat, with the bundle mounted read-only and without network access. It checks that ldd
# finds every library that the bundle's ELF files need, other than those of
# PRAENORA_PYENV_LINUX_SYSTEM_LIBRARIES, and that the modules that need libexpat.so.1 import
# (docs/building.md#on-a-minimal-linux-system). Needs Docker. The GitHub Actions workflow runs it
# on the Linux archive.
#
#   cmake (-DARCHIVE=<file.tar.xz> | -DBUNDLE=<dir>) -DWORK_DIR=<dir> [-DDOCKER=<docker>]
#         -P tests/run_minimal.cmake
#
# ARCHIVE is unpacked into WORK_DIR; BUNDLE is used where it is.

cmake_minimum_required(VERSION 3.24)

include("${CMAKE_CURRENT_LIST_DIR}/../cmake/PraenoraPyenvVersions.cmake")

if(DEFINED ARCHIVE AND NOT ARCHIVE STREQUAL "")
    if(NOT DEFINED WORK_DIR OR WORK_DIR STREQUAL "")
        message(FATAL_ERROR "WORK_DIR is not set")
    endif()
    file(REMOVE_RECURSE "${WORK_DIR}")
    file(MAKE_DIRECTORY "${WORK_DIR}")
    file(ARCHIVE_EXTRACT INPUT "${ARCHIVE}" DESTINATION "${WORK_DIR}")
    file(GLOB BUNDLE LIST_DIRECTORIES true "${WORK_DIR}/praenora-runtime-pyenv-*")
    list(LENGTH BUNDLE _count)
    if(NOT _count EQUAL 1)
        message(FATAL_ERROR "${ARCHIVE} does not unpack into one praenora-runtime-pyenv-* "
            "directory")
    endif()
    message(STATUS "unpacked ${ARCHIVE}")
elseif(NOT DEFINED BUNDLE OR BUNDLE STREQUAL "")
    message(FATAL_ERROR "Set ARCHIVE or BUNDLE")
endif()
file(REAL_PATH "${BUNDLE}" BUNDLE)
if(NOT EXISTS "${BUNDLE}/python/bin/python3.12")
    message(FATAL_ERROR "${BUNDLE} holds no python/bin/python3.12")
endif()

if(NOT DEFINED DOCKER OR DOCKER STREQUAL "")
    find_program(DOCKER docker)
    if(NOT DOCKER)
        message(FATAL_ERROR "Docker is needed for this check")
    endif()
endif()

# The libraries that the build puts into the bundle and that the image must lack.
set(_absent libexpat.so.1)

message(STATUS "image ${PRAENORA_PYENV_LINUX_CHECK_IMAGE}")
execute_process(
    COMMAND "${DOCKER}" run --rm --platform linux/amd64 --network none
        --volume "${BUNDLE}:/bundle:ro"
        --volume "${CMAKE_CURRENT_LIST_DIR}/minimal:/check:ro"
        --env HOME=/tmp --env MPLCONFIGDIR=/tmp/matplotlib
        "${PRAENORA_PYENV_LINUX_CHECK_IMAGE}"
        /bundle/python/bin/python3.12 -I -B /check/check_minimal.py /bundle
        --system ${PRAENORA_PYENV_LINUX_SYSTEM_LIBRARIES} --absent ${_absent}
    RESULT_VARIABLE _result
    ENCODING UTF-8)
if(NOT _result EQUAL 0)
    message(FATAL_ERROR "The bundle fails on a minimal system (${_result})")
endif()
