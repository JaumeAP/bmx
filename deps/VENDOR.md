# Vendored code

This file records the third-party code copied into `deps/`.

## libMXF

- Path: `deps/libMXF`
- Upstream: libMXF, developed in the Ingex Project (http://ingex.sourceforge.net/) per `deps/libMXF/README.md`. Upstream git URL: `https://github.com/bbc/libMXF.git` (the relative URL `../libMXF.git` in `.gitmodules` before commit `ebbc70fc`, resolved against `bbc/bmx`).
- Last pinned upstream commit before vendoring: `8df9ccca93256476386064154fe4f4d4df9f4b0d` (2023-08-16, "Add mxfVideoLineMap type and item getter/setter"), recorded as the gitlink in `ebbc70fc^`.
- Upstream HEAD checked on 2026-12-04: `03b2dd7af273b6112837b1cbd3c7c6663499131a` (2023-11-22, "Add Archived message").
- The vendored tree matches neither pin. Against `8df9ccca` it differs in 31 files (+757/-132 lines); against `03b2dd7a` it differs in 31 files (+757/-136 lines). The copy therefore is not an exact upstream snapshot and needs its origin confirmed before the next update.
- Import commit: `ebbc70fc` ("Move libMXF and libMXF projects into bmx", Philip de Nier, 2023-08-24).
- Licence: `deps/libMXF/COPYING`, SHA256 `2df685fb22b125f467a2b3de987efdb412b15a6abd873e3d0f82cc79bb0b189b`.

## libMXFpp

- Path: `deps/libMXFpp`
- Upstream: libMXF++, developed in the Ingex Project per `deps/libMXFpp/README.md`. Upstream git URL: `https://github.com/bbc/libMXFpp.git` (the relative URL `../libMXFpp.git` in `.gitmodules` before commit `ebbc70fc`).
- Last pinned upstream commit before vendoring: `382fa9dfca22eea5ea0a012640f4d13eebe77500` (2023-08-22, "Update libMXF dep commit"), recorded as the gitlink in `ebbc70fc^`.
- Upstream HEAD checked on 2026-12-04: `a32e2dbfeb7b515c37b59d0fda217089a81c2804` (2023-11-22, "Add Archived message").
- The vendored tree matches neither pin. Against `382fa9df` it differs in 72 files (+3481/-72 lines); against `a32e2dbf` it differs in 72 files (+3481/-76 lines). Same caveat as libMXF: origin to be confirmed before the next update.
- Import commit: `ebbc70fc`, same as libMXF.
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
