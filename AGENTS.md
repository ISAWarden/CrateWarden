# Repository Guidelines

## Project Structure

RustBuilder packages Rust and musl cross-compilers into a Docker image. The root-level `CrateWarden.Dockerfile` builds GCC toolchains for `aarch64-unknown-linux-musl` and `x86_64-unknown-linux-musl`, then copies them into the final image under `/opt/x-tools`. The final stage installs the Rust targets and configures Cargo's target-specific linkers. The root-level `build_musl.sh` builds one target at a time from a pinned `musl-cross` revision. The smoke test uses a standalone Hello World Cargo project in `test_data`.

## Build and Development

- `docker build -f CrateWarden.Dockerfile -t rustbuilder .` builds the image locally. Use a BuildKit-enabled Docker installation for the cache mounts. The build downloads packages, toolchains, and upstream sources.
- Add `--build-arg RUST_TOOLCHAIN=<version>` to the build command to select a Rust toolchain. The default is `stable`.
- `docker run --rm rustbuilder rustc --version` checks the compiler version in the finished image.

## Coding Style

Use Bash for the build script and preserve its four-space indentation inside Dockerfile continuations. Quote shell expansions that represent a single argument, and use the full target triple in linker and installation paths. Keep the two target configurations aligned when changing shared build behavior.

In Markdown, keep each paragraph on one source line. Use a single blank line between paragraphs and add other line breaks only where Markdown structure requires them.

## Testing

Run `bash -n build_musl.sh` to check shell syntax, then rebuild the image. Run `./test.sh <image_name>` against the built image. The test compiles and links the Hello World project inside the container for both `aarch64-unknown-linux-musl` and `x86_64-unknown-linux-musl`. No automated coverage threshold is defined.

## Commits and Pull Requests

Git history contains only an initial commit, so use a short, descriptive commit subject. In pull requests, explain what changed and why, identify affected targets and toolchain versions, and list the validation commands and results. Link a related issue when available.
