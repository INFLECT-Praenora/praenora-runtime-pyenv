# The program that wrote the zarr v3 store in store/, which tests/python/test_tensorstore.py reads.
# It links the TensorStore of a praenora-runtime-deps bundle, <deps>, so neither this repository's
# build nor its workflow compiles it (docs/building.md#updating-an-upstream):
#
#   cmake -S tests/cpp_store -B build/cpp_store -G Ninja -DCMAKE_BUILD_TYPE=Release
#         "-DCMAKE_PREFIX_PATH=<deps>/tensorstore;<deps>/json-schema-validator"
#   cmake --build build/cpp_store
#   build/cpp_store/write_store <new directory>
#
# The committed store was written on Linux x86-64 with TensorStore 0.1.87, built from the sources
# and with the options of praenora-runtime-deps' commit dab238dbb610.

cmake_minimum_required(VERSION 3.24)
project(praenora_pyenv_cpp_store LANGUAGES C CXX)

find_package(tensorstore CONFIG REQUIRED)
message(STATUS "TensorStore ${tensorstore_VERSION} at ${tensorstore_DIR}")

add_executable(write_store write_store.cpp)
target_link_libraries(write_store PRIVATE tensorstore::all_drivers)
