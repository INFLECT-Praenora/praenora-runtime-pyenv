# Checks of the upstream submodules against their pins (cmake/PraenoraPyenvVersions.cmake). Works
# in a configuration and in script mode.
#
# Defines:
#   praenora_pyenv_check_upstream(<name> <out_modified>)
#       Stops the configuration when the submodule of upstream <name> is missing or checked out at
#       another commit than PRAENORA_PYENV_<UP>_COMMIT (<UP>: <name> in upper case, '-' as '_').
#       PRAENORA_PYENV_<UP>_PATH is absolute or relative to PROJECT_SOURCE_DIR (the current
#       directory in script mode). Sets <out_modified> to true when tracked files of the
#       submodule differ from its commit, else to false; the manifest records it.

include_guard(GLOBAL)

find_package(Git QUIET)

function(praenora_pyenv_check_upstream name out_modified)
    if(NOT GIT_FOUND)
        message(FATAL_ERROR "Git is needed to check the upstream submodules.")
    endif()
    string(TOUPPER "${name}" _up)
    string(REPLACE "-" "_" _up "${_up}")
    set(_path "${PRAENORA_PYENV_${_up}_PATH}")
    set(_commit "${PRAENORA_PYENV_${_up}_COMMIT}")
    set(_ref "${PRAENORA_PYENV_${_up}_REF}")
    if(PROJECT_SOURCE_DIR)
        set(_base "${PROJECT_SOURCE_DIR}")
    else()
        set(_base "${CMAKE_CURRENT_SOURCE_DIR}")
    endif()
    cmake_path(ABSOLUTE_PATH _path BASE_DIRECTORY "${_base}" NORMALIZE OUTPUT_VARIABLE _dir)

    # A checked-out submodule has a .git file (or directory) at its top.
    if(NOT EXISTS "${_dir}/.git")
        message(FATAL_ERROR "${name}: ${_path} is missing; run git submodule update --init "
            "--recursive --depth 1")
    endif()
    execute_process(COMMAND "${GIT_EXECUTABLE}" -C "${_dir}" rev-parse HEAD
        RESULT_VARIABLE _result OUTPUT_VARIABLE _head ERROR_VARIABLE _error
        OUTPUT_STRIP_TRAILING_WHITESPACE ENCODING UTF-8)
    if(NOT _result EQUAL 0)
        message(FATAL_ERROR "${name}: ${_path} is not a git checkout: ${_error}")
    endif()
    if(NOT _head STREQUAL _commit)
        message(FATAL_ERROR "${name}: ${_path} is at ${_head}, expected ${_commit} (${_ref}). "
            "Check out the pinned commit, or update the pin as docs/building.md"
            "#updating-an-upstream says.")
    endif()

    execute_process(COMMAND "${GIT_EXECUTABLE}" -C "${_dir}" status --porcelain
        --untracked-files=no
        RESULT_VARIABLE _result OUTPUT_VARIABLE _status ERROR_VARIABLE _error
        OUTPUT_STRIP_TRAILING_WHITESPACE ENCODING UTF-8)
    if(NOT _result EQUAL 0)
        message(FATAL_ERROR "${name}: git status failed in ${_path}: ${_error}")
    endif()
    if(_status STREQUAL "")
        set(${out_modified} false PARENT_SCOPE)
    else()
        message(WARNING "${name}: ${_path} has changes to tracked files; the manifest records "
            "the upstream as modified.")
        set(${out_modified} true PARENT_SCOPE)
    endif()
endfunction()

# praenora_pyenv_check_sources(<pyproject.toml> <what>)
#   Stops the configuration when a git source of PRAENORA_PYENV_VIVA_SOURCES (name=revision) is
#   missing from the [tool.uv.sources] table of <pyproject.toml>, or pinned there at another
#   revision. <what> names the file in the message.
function(praenora_pyenv_check_sources pyproject what)
    file(STRINGS "${pyproject}" _lines ENCODING UTF-8)
    foreach(_source IN LISTS PRAENORA_PYENV_VIVA_SOURCES)
        string(REPLACE "=" ";" _source "${_source}")
        list(GET _source 0 _name)
        list(GET _source 1 _revision)
        set(_found "")
        foreach(_line IN LISTS _lines)
            if(_line MATCHES "^${_name} *= *{.*rev *= *\"([0-9a-f]+)\"")
                set(_found "${CMAKE_MATCH_1}")
            endif()
        endforeach()
        if(_found STREQUAL "")
            message(FATAL_ERROR "${what} pins no revision of ${_name} in [tool.uv.sources]; "
                "PRAENORA_PYENV_VIVA_SOURCES expects ${_revision} (docs/upstreams.md).")
        elseif(NOT _found STREQUAL _revision)
            message(FATAL_ERROR "${what} pins ${_name} at ${_found}; "
                "PRAENORA_PYENV_VIVA_SOURCES expects ${_revision}. Use inflect-sim-core's "
                "revision in cmake/PraenoraPyenvVersions.cmake and pyproject.toml, then re-lock "
                "(docs/building.md#updating-an-upstream).")
        endif()
    endforeach()
endfunction()

# praenora_pyenv_check_overrides(<inflect-sim-core's pyproject.toml> <pyproject.toml>)
#   Stops the configuration when the entries of the [tool.uv] override-dependencies of the two
#   files differ. Entries for the distributions of PRAENORA_PYENV_EXCLUDED_DISTRIBUTIONS and
#   PRAENORA_PYENV_OVERRIDES_NOT_REPEATED are left out of the comparison.
function(praenora_pyenv_check_overrides upstream_pyproject pyproject)
    set(_skip ${PRAENORA_PYENV_EXCLUDED_DISTRIBUTIONS} ${PRAENORA_PYENV_OVERRIDES_NOT_REPEATED})
    foreach(_which IN ITEMS upstream ours)
        if(_which STREQUAL "upstream")
            _praenora_pyenv_read_overrides("${upstream_pyproject}" _entries)
        else()
            _praenora_pyenv_read_overrides("${pyproject}" _entries)
        endif()
        set(_${_which} "")
        foreach(_entry IN LISTS _entries)
            string(REGEX MATCH "^[A-Za-z0-9._-]+" _name "${_entry}")
            if(NOT _name IN_LIST _skip)
                list(APPEND _${_which} "${_entry}")
            endif()
        endforeach()
    endforeach()
    foreach(_entry IN LISTS _upstream)
        if(NOT _entry IN_LIST _ours)
            string(REPLACE "<semicolon>" ";" _entry "${_entry}")
            message(FATAL_ERROR "pyproject.toml does not repeat \"${_entry}\" of "
                "inflect-sim-core's override-dependencies. Repeat it, or name its distribution in "
                "PRAENORA_PYENV_OVERRIDES_NOT_REPEATED with the reason; then re-lock "
                "(docs/building.md#updating-an-upstream).")
        endif()
    endforeach()
    foreach(_entry IN LISTS _ours)
        if(NOT _entry IN_LIST _upstream)
            string(REPLACE "<semicolon>" ";" _entry "${_entry}")
            message(FATAL_ERROR "pyproject.toml overrides \"${_entry}\", which inflect-sim-core's "
                "override-dependencies do not hold. Use inflect-sim-core's entry, or remove it; "
                "then re-lock (docs/building.md#updating-an-upstream).")
        endif()
    endforeach()
endfunction()

# The entries of the [tool.uv] override-dependencies of <pyproject>, without their quotes, with
# each ';' of an entry as <semicolon>. Reads the text, not TOML: one entry per line, comments on
# lines of their own, and the array closed by a ']' at the start of a line.
function(_praenora_pyenv_read_overrides pyproject out)
    file(READ "${pyproject}" _text)
    string(REPLACE ";" "<semicolon>" _text "${_text}")
    set(_entries "")
    string(FIND "${_text}" "\noverride-dependencies = [" _start)
    if(NOT _start EQUAL -1)
        string(SUBSTRING "${_text}" ${_start} -1 _text)
        string(FIND "${_text}" "\n]" _end)
        string(SUBSTRING "${_text}" 0 ${_end} _text)
        string(REGEX REPLACE "\n[ \t]*#[^\n]*" "" _text "${_text}")
        string(REGEX MATCHALL "\"[^\"\n]+\"" _entries "${_text}")
        string(REPLACE "\"" "" _entries "${_entries}")
    endif()
    set(${out} "${_entries}" PARENT_SCOPE)
endfunction()

# praenora_pyenv_check_biogears_pair(<inflect-sim-core's pyproject.toml> <uv.lock>)
#   Stops the configuration when the viva-biogears and pybiogears pair that the
#   [tool.simulation-core.biogears] table of inflect-sim-core's pyproject.toml names differs from
#   the bundle's: pybiogears_commit from PRAENORA_PYENV_PYBIOGEARS_COMMIT, or viva_biogears_commit
#   from the commit of viva-biogears in <uv.lock>. A pair that does not match returns NaN.
function(praenora_pyenv_check_biogears_pair upstream_pyproject lock)
    file(READ "${upstream_pyproject}" _text)
    string(FIND "${_text}" "\n[tool.simulation-core.biogears]" _start)
    if(_start EQUAL -1)
        message(FATAL_ERROR "inflect-sim-core's pyproject.toml has no "
            "[tool.simulation-core.biogears] table, which names the pybiogears commit that "
            "matches viva-biogears (docs/upstreams.md#biogears).")
    endif()
    # The table, up to the next one.
    math(EXPR _start "${_start} + 1")
    string(SUBSTRING "${_text}" ${_start} -1 _table)
    string(FIND "${_table}" "\n[" _end)
    string(SUBSTRING "${_table}" 0 ${_end} _table)
    foreach(_key IN ITEMS viva_biogears_commit pybiogears_commit)
        if(NOT _table MATCHES "\n${_key} *= *\"([0-9a-f]+)\"")
            message(FATAL_ERROR "inflect-sim-core's [tool.simulation-core.biogears] names no "
                "${_key} (docs/upstreams.md#biogears).")
        endif()
        set(_${_key} "${CMAKE_MATCH_1}")
    endforeach()

    # The package's source in uv.lock: git = "<url>?rev=<revision>#<commit>".
    file(READ "${lock}" _text)
    set(_source "\nname = \"viva-biogears\"\nversion = \"[^\"\n]*\"\n")
    string(APPEND _source "source = { git = \"[^\"\n#]*#([0-9a-f]+)\" }")
    if(NOT _text MATCHES "${_source}")
        message(FATAL_ERROR "uv.lock holds no git source of viva-biogears.")
    endif()
    set(_locked "${CMAKE_MATCH_1}")

    if(NOT _locked STREQUAL _viva_biogears_commit)
        message(FATAL_ERROR "uv.lock holds viva-biogears ${_locked}; inflect-sim-core's "
            "[tool.simulation-core.biogears] names ${_viva_biogears_commit}. Re-lock "
            "(docs/building.md#updating-an-upstream).")
    endif()
    if(NOT _pybiogears_commit STREQUAL PRAENORA_PYENV_PYBIOGEARS_COMMIT)
        message(FATAL_ERROR "inflect-sim-core pairs viva-biogears ${_viva_biogears_commit} with "
            "pybiogears ${_pybiogears_commit}; PRAENORA_PYENV_PYBIOGEARS_COMMIT is "
            "${PRAENORA_PYENV_PYBIOGEARS_COMMIT}. Move external/pybiogears and its pin to "
            "${_pybiogears_commit} (docs/building.md#updating-an-upstream).")
    endif()
endfunction()

# praenora_pyenv_require_tag(<name>)
#   Makes sure that the submodule of upstream <name> holds its pinned tag PRAENORA_PYENV_<UP>_REF
#   at its pinned commit: a submodule fetched without history has no tags, and BioGears takes its
#   version from `git describe --tags`. Fetches the one tag when it is missing, unless
#   PRAENORA_PYENV_OFFLINE is on; stops the configuration when the tag names another commit.
function(praenora_pyenv_require_tag name)
    string(TOUPPER "${name}" _up)
    string(REPLACE "-" "_" _up "${_up}")
    set(_dir "${PROJECT_SOURCE_DIR}/${PRAENORA_PYENV_${_up}_PATH}")
    set(_tag "${PRAENORA_PYENV_${_up}_REF}")
    set(_commit "${PRAENORA_PYENV_${_up}_COMMIT}")
    execute_process(COMMAND "${GIT_EXECUTABLE}" -C "${_dir}" rev-parse -q --verify
        "refs/tags/${_tag}^{commit}"
        RESULT_VARIABLE _result OUTPUT_VARIABLE _tagged OUTPUT_STRIP_TRAILING_WHITESPACE
        ERROR_QUIET ENCODING UTF-8)
    if(NOT _result EQUAL 0)
        set(_fetch "${GIT_EXECUTABLE}" -C "${_dir}" fetch --depth 1 --no-tags origin
            "refs/tags/${_tag}:refs/tags/${_tag}")
        list(JOIN _fetch " " _shown)
        if(PRAENORA_PYENV_OFFLINE)
            message(FATAL_ERROR "${name}: the submodule has no tag ${_tag}, from which it takes "
                "its version. Run: ${_shown}")
        endif()
        message(STATUS "praenora-runtime-pyenv: fetching the tag ${_tag} of ${name}")
        execute_process(COMMAND ${_fetch} RESULT_VARIABLE _result OUTPUT_VARIABLE _output
            ERROR_VARIABLE _output ENCODING UTF-8)
        if(NOT _result EQUAL 0)
            message(FATAL_ERROR "${name}: fetching the tag ${_tag} failed: ${_output}")
        endif()
        execute_process(COMMAND "${GIT_EXECUTABLE}" -C "${_dir}" rev-parse -q --verify
            "refs/tags/${_tag}^{commit}"
            OUTPUT_VARIABLE _tagged OUTPUT_STRIP_TRAILING_WHITESPACE ENCODING UTF-8)
    endif()
    if(NOT _tagged STREQUAL _commit)
        message(FATAL_ERROR "${name}: the tag ${_tag} names ${_tagged}, not the pinned commit "
            "${_commit}.")
    endif()
endfunction()
