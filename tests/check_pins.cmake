# Test config.pins: praenora_pyenv_check_overrides() and praenora_pyenv_check_biogears_pair()
# (cmake/PraenoraPyenvUpstreams.cmake), on the repository's files and on copies changed as an
# upstream change would change them. Each case runs a child cmake -P, because the functions stop a
# configuration with message(FATAL_ERROR).
#
#   cmake -DSOURCE_DIR=<repository> -DWORK_DIR=<directory> -P tests/check_pins.cmake

cmake_minimum_required(VERSION 3.24)

foreach(_variable IN ITEMS SOURCE_DIR WORK_DIR)
    if(NOT DEFINED ${_variable})
        message(FATAL_ERROR "${_variable} is not set")
    endif()
endforeach()
file(REMOVE_RECURSE "${WORK_DIR}")
file(MAKE_DIRECTORY "${WORK_DIR}")

include("${SOURCE_DIR}/cmake/PraenoraPyenvVersions.cmake")
set(_upstream "${SOURCE_DIR}/external/inflect-sim-core/pyproject.toml")
set(_pyproject "${SOURCE_DIR}/pyproject.toml")
set(_lock "${SOURCE_DIR}/uv.lock")

# A copy of <file> named <name> in WORK_DIR with <from> replaced by <to>; stops when <from> is not
# in <file>, so that a case cannot pass because the file changed.
function(_changed_copy out file name from to)
    file(READ "${file}" _text)
    string(FIND "${_text}" "${from}" _found)
    if(_found EQUAL -1)
        message(FATAL_ERROR "${file} holds no '${from}'; update the case")
    endif()
    string(REPLACE "${from}" "${to}" _text "${_text}")
    file(WRITE "${WORK_DIR}/${name}" "${_text}")
    set(${out} "${WORK_DIR}/${name}" PARENT_SCOPE)
endfunction()

set(_failures 0)
function(_case name call expected_result expected_output)
    set(_probe "${WORK_DIR}/probe-${name}.cmake")
    file(WRITE "${_probe}" "
cmake_minimum_required(VERSION 3.24)
include(\"${SOURCE_DIR}/cmake/PraenoraPyenvVersions.cmake\")
include(\"${SOURCE_DIR}/cmake/PraenoraPyenvUpstreams.cmake\")
${call}
message(\"passed\")
")
    execute_process(COMMAND "${CMAKE_COMMAND}" -P "${_probe}"
        RESULT_VARIABLE _result OUTPUT_VARIABLE _output ERROR_VARIABLE _output
        ENCODING UTF-8)
    # CMake wraps long messages over lines; compare with whitespace collapsed.
    string(REGEX REPLACE "[ \t\r\n]+" " " _flat "${_output}")
    string(FIND "${_flat}" "${expected_output}" _found)
    set(_exit_ok FALSE)
    if(_result EQUAL 0 AND expected_result EQUAL 0)
        set(_exit_ok TRUE)
    elseif(NOT _result EQUAL 0 AND NOT expected_result EQUAL 0)
        set(_exit_ok TRUE)
    endif()
    if(_exit_ok AND _found GREATER -1)
        message(STATUS "ok: ${name}")
    else()
        message(STATUS "FAILED: ${name} (exit ${_result}, expected ${expected_result}, "
            "expected output containing '${expected_output}'):\n${_output}")
        math(EXPR _count "${_failures} + 1")
        set(_failures ${_count} PARENT_SCOPE)
    endif()
endfunction()

# The repository's files agree.
_case(overrides "praenora_pyenv_check_overrides(\"${_upstream}\" \"${_pyproject}\")" 0 "passed")
_case(biogears_pair "praenora_pyenv_check_biogears_pair(\"${_upstream}\" \"${_lock}\")" 0
    "passed")

# inflect-sim-core changes an override, drops one, or changes one that pyproject.toml does not
# repeat.
_changed_copy(_moved "${_upstream}" moved.toml "\"libroadrunner>=2.12.0\"" "\"libroadrunner>=9\"")
_case(override_changed "praenora_pyenv_check_overrides(\"${_moved}\" \"${_pyproject}\")" 1
    "pyproject.toml does not repeat \"libroadrunner>=9\"")
_changed_copy(_dropped "${_upstream}" dropped.toml "\"libroadrunner>=2.12.0\"," "")
_case(override_dropped "praenora_pyenv_check_overrides(\"${_dropped}\" \"${_pyproject}\")" 1
    "pyproject.toml overrides \"libroadrunner>=2.12.0\", which inflect-sim-core's")
_changed_copy(_skipped "${_upstream}" skipped.toml "\"viva-basic-processes @"
    "\"viva-basic-processes>=0 @")
_case(override_not_repeated
    "praenora_pyenv_check_overrides(\"${_skipped}\" \"${_pyproject}\")" 0 "passed")

# inflect-sim-core pairs viva-biogears with another pybiogears commit, or moves viva-biogears
# without a re-lock, or drops the table.
_changed_copy(_paired "${_upstream}" paired.toml
    "pybiogears_commit = \"${PRAENORA_PYENV_PYBIOGEARS_COMMIT}\""
    "pybiogears_commit = \"0000000000000000000000000000000000000000\"")
_case(pybiogears_moved "praenora_pyenv_check_biogears_pair(\"${_paired}\" \"${_lock}\")" 1
    "Move external/pybiogears and its pin to 0000000000000000000000000000000000000000")
_changed_copy(_relocked "${_upstream}" relocked.toml "viva_biogears_commit = \""
    "viva_biogears_commit = \"0")
_case(viva_biogears_moved "praenora_pyenv_check_biogears_pair(\"${_relocked}\" \"${_lock}\")" 1
    "Re-lock")
_changed_copy(_untabled "${_upstream}" untabled.toml "[tool.simulation-core.biogears]"
    "[tool.simulation-core.other]")
_case(no_pair_table "praenora_pyenv_check_biogears_pair(\"${_untabled}\" \"${_lock}\")" 1
    "has no [tool.simulation-core.biogears] table")

file(REMOVE_RECURSE "${WORK_DIR}")
if(_failures GREATER 0)
    message(FATAL_ERROR "${_failures} case(s) failed")
endif()
