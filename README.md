# ztarball

A simple tar file viewer and extractor.

## Usage

List the content of a tar file. The format is similar to `tar --list` and `tar --list --verbose`.

```bash
ztarball list archive.tar

ztarball list -v archive.tar
```

Extract the a tar file.

```bash
# Extract to current directory
ztarball extract archive.tar

# Extract to specific directory
ztarball extract archive.tar /path/to/output
```

## Build

- Zig compiler (master version)
- libc (uses for time functions)

```bash
zig build
```
