// Writes the zarr v3 store that tests/python/test_tensorstore.py reads:
//
//   write_store <new directory>
//
// Its three arrays use every codec of the zarr3 driver of praenora-runtime-deps
// (docs/outputs.md#zarr-stores-shared-with-c-modules). Their chunks are large enough to be
// compressed: blosc and zstd store small ones as they are.
#include <cstdint>
#include <cstdio>
#include <exception>
#include <filesystem>
#include <string>

#include <absl/status/status.h>
#include <nlohmann/json.hpp>
#include <tensorstore/array.h>
#include <tensorstore/index_space/dim_expression.h>
#include <tensorstore/open.h>
#include <tensorstore/open_mode.h>
#include <tensorstore/tensorstore.h>
#include <tensorstore/util/status.h>

namespace {

namespace fs = std::filesystem;
namespace ts = tensorstore;
using json = nlohmann::json;

const json kBytes = {{"name", "bytes"}, {"configuration", {{"endian", "little"}}}};
const json kCrc32c = {{"name", "crc32c"}};

json spec(const fs::path& path, const json& metadata) {
    return {{"driver", "zarr3"},
            {"kvstore", {{"driver", "file"}, {"path", path.generic_string() + "/"}}},
            {"metadata", metadata}};
}

json regular_grid(const json& chunk_shape) {
    return {{"name", "regular"}, {"configuration", {{"chunk_shape", chunk_shape}}}};
}

// blosc: float64, 32x32 in chunks of 32x16; the element (i, j) is (32i + j) / 4.
absl::Status write_blosc(const fs::path& path) {
    const json blosc = {{"name", "blosc"},
                        {"configuration",
                         {{"cname", "lz4"},
                          {"clevel", 5},
                          {"shuffle", "shuffle"},
                          {"typesize", 8},
                          {"blocksize", 0}}}};
    auto store = ts::Open<double, 2>(spec(path, {{"shape", {32, 32}},
                                                 {"data_type", "float64"},
                                                 {"chunk_grid", regular_grid({32, 16})},
                                                 {"codecs", json::array({kBytes, blosc})}}),
                                     ts::OpenMode::create, ts::ReadWriteMode::read_write)
                     .result();
    if (!store.ok()) {
        return store.status();
    }
    auto values = ts::AllocateArray<double>({32, 32});
    for (ts::Index i = 0; i < 32; ++i) {
        for (ts::Index j = 0; j < 32; ++j) {
            values(i, j) = static_cast<double>(32 * i + j) / 4;
        }
    }
    return ts::Write(values, *store).status();
}

// gzip: uint16 in big-endian order, 512 in chunks of 256; the element i is 100i.
absl::Status write_gzip(const fs::path& path) {
    const json big_endian = {{"name", "bytes"}, {"configuration", {{"endian", "big"}}}};
    const json gzip = {{"name", "gzip"}, {"configuration", {{"level", 5}}}};
    auto store =
        ts::Open<std::uint16_t, 1>(spec(path, {{"shape", json::array({512})},
                                               {"data_type", "uint16"},
                                               {"chunk_grid", regular_grid(json::array({256}))},
                                               {"codecs", json::array({big_endian, gzip})}}),
                                   ts::OpenMode::create, ts::ReadWriteMode::read_write)
            .result();
    if (!store.ok()) {
        return store.status();
    }
    auto values = ts::AllocateArray<std::uint16_t>({512});
    for (ts::Index i = 0; i < 512; ++i) {
        values(i) = static_cast<std::uint16_t>(100 * i);
    }
    return ts::Write(values, *store).status();
}

// sharded: int32, 64x32 in shards of 32x32 with chunks of 16x16. The element (i, j) of the first
// shard is 32i + j; the second shard is not written, so its elements have the fill value -1.
absl::Status write_sharded(const fs::path& path) {
    const json transpose = {{"name", "transpose"}, {"configuration", {{"order", {1, 0}}}}};
    const json zstd = {{"name", "zstd"}, {"configuration", {{"level", 3}}}};
    const json sharding = {{"name", "sharding_indexed"},
                           {"configuration",
                            {{"chunk_shape", {16, 16}},
                             {"codecs", json::array({transpose, kBytes, zstd, kCrc32c})},
                             {"index_codecs", json::array({kBytes, kCrc32c})}}}};
    auto store = ts::Open<std::int32_t, 2>(spec(path, {{"shape", {64, 32}},
                                                       {"data_type", "int32"},
                                                       {"fill_value", -1},
                                                       {"chunk_grid", regular_grid({32, 32})},
                                                       {"codecs", json::array({sharding})}}),
                                           ts::OpenMode::create, ts::ReadWriteMode::read_write)
                     .result();
    if (!store.ok()) {
        return store.status();
    }
    auto values = ts::AllocateArray<std::int32_t>({32, 32});
    for (ts::Index i = 0; i < 32; ++i) {
        for (ts::Index j = 0; j < 32; ++j) {
            values(i, j) = static_cast<std::int32_t>(32 * i + j);
        }
    }
    return ts::Write(values, *store | ts::Dims(0).SizedInterval(0, 32)).status();
}

}  // namespace

int main(int argc, char** argv) {
    if (argc != 2) {
        std::fprintf(stderr, "usage: write_store <new directory>\n");
        return 2;
    }
    try {
        const fs::path root = fs::absolute(argv[1]);
        absl::Status status = write_blosc(root / "blosc");
        if (status.ok()) {
            status = write_gzip(root / "gzip");
        }
        if (status.ok()) {
            status = write_sharded(root / "sharded");
        }
        if (!status.ok()) {
            std::fprintf(stderr, "%s\n", status.ToString().c_str());
            return 1;
        }
    } catch (const std::exception& error) {
        std::fprintf(stderr, "%s\n", error.what());
        return 1;
    }
    return 0;
}
