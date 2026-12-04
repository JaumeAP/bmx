# Vendored code

This file records the third-party code copied into `deps/`.

## libMXF

- Path: `deps/libMXF`
- Upstream: libMXF, developed in the Ingex Project (http://ingex.sourceforge.net/) per `deps/libMXF/README.md`. Upstream git URL: **pending, not recorded in the repository**.
- Upstream commit: **pending, not recorded in the repository**. The in-tree copy was added by commit `ebbc70fc` ("Move libMXF and libMXF projects into bmx", Philip de Nier, 2023-08-24).
- Licence: `deps/libMXF/COPYING`, SHA256 `2df685fb22b125f467a2b3de987efdb412b15a6abd873e3d0f82cc79bb0b189b`.

## libMXFpp

- Path: `deps/libMXFpp`
- Upstream: libMXF++, developed in the Ingex Project per `deps/libMXFpp/README.md`. Upstream git URL: **pending, not recorded in the repository**.
- Upstream commit: **pending, not recorded in the repository**. Same import commit as libMXF (`ebbc70fc`).
- Licence: `deps/libMXFpp/COPYING`, SHA256 `2df685fb22b125f467a2b3de987efdb412b15a6abd873e3d0f82cc79bb0b189b`.

## Integrity of the copied files

The record covers the 512 files tracked under `deps/libMXF` and `deps/libMXFpp`. The aggregate SHA256 is the SHA256 of the sorted-by-`git ls-files` list of `<sha256>  <path>` lines:

```
git ls-files -z deps/libMXF deps/libMXFpp | xargs -0 shasum -a 256 | shasum -a 256
```

Expected: `4cd26489da480b6260f328c85dd14085f3fa5c8cb952686d80a4de5172828136`

The copies include the whole upstream trees (tests, examples, docs, MSVC projects), not only the parts the bmx build uses. Trimming them is a separate change and is not part of this record.

## Update procedure

1. Pick an upstream commit at least two weeks old.
2. Replace the files under `deps/libMXF` and `deps/libMXFpp` with that commit's tree.
3. Update the commit and licence hashes in this file, and recompute the aggregate SHA256 with the command above.
4. Build and test the affected targets, then open a pull request.

## Submodules

None. `.gitmodules` is absent.
