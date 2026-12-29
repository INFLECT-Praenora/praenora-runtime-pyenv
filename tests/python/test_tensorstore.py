"""tensorstore, in every bundle: the zarr v3 stores that it, zarr and C++ TensorStore share."""

import json
import pathlib
import tempfile
import unittest

import numpy
import tensorstore
import zarr

# The codecs of praenora-runtime-deps' TensorStore, which a store shared with C++ modules may use
# (docs/outputs.md#zarr-stores-shared-with-c-modules).
BYTES = {"name": "bytes", "configuration": {"endian": "little"}}
CRC32C = {"name": "crc32c"}
GZIP = {"name": "gzip", "configuration": {"level": 5}}
ZSTD = {"name": "zstd", "configuration": {"level": 3, "checksum": False}}
TRANSPOSE = {"name": "transpose", "configuration": {"order": [1, 0]}}
BLOSC = {"name": "blosc", "configuration": {"cname": "lz4", "clevel": 5, "shuffle": "shuffle",
                                            "typesize": 8, "blocksize": 0}}
SHARDING = {"name": "sharding_indexed", "configuration": {
    "chunk_shape": [8, 16], "codecs": [BYTES, BLOSC], "index_codecs": [BYTES, CRC32C]}}

# For each codec, the codecs of an array that tensorstore creates, and the arguments with which
# zarr.create_array() creates an array of the same codecs.
CODECS = {
    "blosc": ([BYTES, BLOSC], {"compressors": [BLOSC]}),
    "bytes": ([BYTES], {"compressors": None}),
    "crc32c": ([BYTES, CRC32C], {"compressors": [CRC32C]}),
    "gzip": ([BYTES, GZIP], {"compressors": [GZIP]}),
    "sharding_indexed": ([SHARDING], {"chunks": (8, 16), "shards": (16, 32),
                                      "compressors": [BLOSC]}),
    "transpose": ([TRANSPOSE, BYTES], {"filters": [TRANSPOSE], "compressors": None}),
    "zstd": ([BYTES, ZSTD], {"compressors": [ZSTD]}),
}

# An array of 32x32 in chunks (for sharding_indexed, shards) of 16x32. blosc and zstd store small
# chunks without compressing them; these are large enough.
VALUES = numpy.arange(1024, dtype="float64").reshape(32, 32) / 4


def names(codecs):
    """The names of `codecs`, each sharding_indexed followed by those inside it."""
    result = []
    for codec in codecs:
        result.append(codec["name"])
        if codec["name"] == "sharding_indexed":
            result.extend(names(codec["configuration"][key]) for key in ("codecs", "index_codecs"))
    return result


def spec(path):
    """The spec of the zarr v3 array in the directory `path`, on the local file system."""
    return {"driver": "zarr3", "kvstore": {"driver": "file", "path": path.as_posix() + "/"}}


def read_with_tensorstore(path):
    return tensorstore.open(spec(path), open=True, read=True).result().read().result()


def read_with_zarr(path):
    return zarr.open_array(path, mode="r")[...]


class TensorstoreTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.directory = pathlib.Path(directory.name)

    def assert_codecs(self, path, codecs):
        """The array in `path` is zarr v3 and has the codecs `codecs`, by name."""
        metadata = json.loads((path / "zarr.json").read_text("utf-8"))
        self.assertEqual(metadata["zarr_format"], 3)
        self.assertEqual(names(metadata["codecs"]), names(codecs))

    def assert_array(self, read, expected):
        self.assertEqual(read.dtype.newbyteorder("="), expected.dtype)
        numpy.testing.assert_array_equal(read, expected)

    def test_zarr_reads_what_tensorstore_writes(self):
        for name, (codecs, _) in CODECS.items():
            with self.subTest(codec=name):
                path = self.directory / name
                metadata = {"shape": [32, 32], "data_type": "float64", "codecs": codecs,
                            "chunk_grid": {"name": "regular",
                                           "configuration": {"chunk_shape": [16, 32]}}}
                store = tensorstore.open({**spec(path), "metadata": metadata},
                                         create=True).result()
                store.write(VALUES).result()
                self.assert_codecs(path, codecs)
                self.assert_array(read_with_zarr(path), VALUES)

    def test_tensorstore_reads_what_zarr_writes(self):
        cases = {**CODECS, "default": ([BYTES, ZSTD], {})}  # what zarr uses when not told
        for name, (codecs, arguments) in cases.items():
            with self.subTest(codec=name):
                path = self.directory / name
                array = zarr.create_array(path, shape=(32, 32), dtype="float64",
                                          **{"chunks": (16, 32), **arguments})
                array[...] = VALUES
                self.assert_codecs(path, codecs)
                self.assert_array(read_with_tensorstore(path), VALUES)

    def test_both_read_a_store_written_in_cpp(self):
        # tests/cpp_store/write_store.cpp states the arrays.
        root = pathlib.Path(__file__).resolve().parent.parent / "cpp_store" / "store"
        sharded = numpy.full((64, 32), -1, dtype="int32")
        sharded[:32] = numpy.arange(1024).reshape(32, 32)
        arrays = {"blosc": numpy.arange(1024, dtype="float64").reshape(32, 32) / 4,
                  "gzip": numpy.arange(512, dtype="uint16") * 100,
                  "sharded": sharded}
        self.assertEqual(sorted(path.name for path in root.iterdir()), sorted(arrays))
        for name, expected in arrays.items():
            for read in (read_with_tensorstore, read_with_zarr):
                with self.subTest(array=name, read=read.__name__):
                    self.assert_array(read(root / name), expected)


if __name__ == "__main__":
    unittest.main()
