# <img src="assets/cratewarden-lockup.png" alt="CrateWarden" width="320">

CrateWarden helps you ship small, hardened Docker images for Rust applications. It packages Rust and musl cross-compilers for AMD64 (`x86_64-unknown-linux-musl`) and ARM64 (`aarch64-unknown-linux-musl`). A statically linked musl executable can run in a minimal container without a separate C library or dynamic loader.

## Why Crate Warden?

- **More secure.** Static linking with musl lets your app run in a distroless image without a separate C library or dynamic loader. The distroless runtime also omits shells and package managers, reducing the attack surface. [Distroless documentation](https://github.com/GoogleContainerTools/distroless)
- **Faster.** Rust and the cross-linker run at native speed on the build machine while targeting AMD64 or ARM64. This avoids the overhead of emulating the target architecture during compilation.

## Security

The multi-stage build keeps Cargo, compilers, and build dependencies in the CrateWarden builder. The final image receives only the application binary from that stage. Static linking with musl lets the executable run without a separate C library or dynamic loader in the runtime image, reducing the number of components shipped alongside the application.

The distroless image in the example omits shells, package managers, and common system utilities. That reduces the amount of software exposed to vulnerabilities and gives an attacker fewer built-in tools to work with if they compromise the application. The example uses the `nonroot` variant so the application also runs with fewer privileges inside the container. [Distroless documentation](https://github.com/GoogleContainerTools/distroless)

The binary still contains application code and statically linked dependencies. When a bundled dependency such as musl receives a security fix, rebuild the executable with the patched dependency and redeploy the image to pick up the fix.

## Build and test CrateWarden

From the repository root, use a BuildKit-enabled Docker installation:

```sh
bash -n build_musl.sh
docker buildx build --load -f CrateWarden.Dockerfile -t rustbuilder .
docker run --rm rustbuilder rustc --version
./test.sh rustbuilder
```

The build downloads its dependencies and defaults to Rust `stable`. Pass `--build-arg RUST_TOOLCHAIN=<version>` to select another toolchain. The smoke test builds both musl targets with networking disabled, then packages the binary matching the builder architecture into a temporary runtime image. The runtime container prints `Hello, world!`. The script removes the temporary runtime image and both test containers. You can reuse the same builder image for subsequent runs.

## Build a distroless application image

This example uses the bundled Hello World project. Save the following as `Dockerfile` in the repository root. The builder runs on the build machine’s architecture, and `TARGETARCH` selects the musl target for the requested image platform. For example, on an x86-64 machine, Rust and the musl cross-linker run at native speed while producing an ARM64 executable. This avoids emulating an ARM64 build environment and is typically faster for CPU-intensive compilation. [Docker cross-compilation documentation](https://docs.docker.com/build/building/multi-platform/#cross-compilation)

```dockerfile
FROM --platform=$BUILDPLATFORM public.ecr.aws/x1i4i6b9/isa-warden/crate-warden AS rust_builder
WORKDIR /src
COPY test_data/ ./

ARG TARGETARCH
RUN case "$TARGETARCH" in \
        amd64) target=x86_64-unknown-linux-musl ;; \
        arm64) target=aarch64-unknown-linux-musl ;; \
        *) echo "Unsupported architecture: $TARGETARCH" >&2; exit 1 ;; \
    esac && \
    cargo build --locked --release --target "$target" && \
    cp "target/$target/release/hello-world" /usr/local/bin/hello-world

FROM gcr.io/distroless/static-debian12:nonroot
COPY --from=rust_builder /usr/local/bin/hello-world /usr/local/bin/hello-world
ENTRYPOINT ["/usr/local/bin/hello-world"]
```

Build and run the example from the repository root. The container should print `Hello, world!`.

```sh
docker buildx build --platform linux/amd64 --load -t rustbuilder-hello .
docker run --rm --platform linux/amd64 rustbuilder-hello
```

Use `linux/arm64` in both commands to build and run the ARM64 variant. Running the image requires a host that supports the target architecture natively or through emulation. To use your own application, change the copied source directory and the binary name. The static runtime requires your application and its native dependencies to link without shared libraries.

## Credits

Thanks to the maintainers and contributors of [cross-tools/musl-cross](https://github.com/cross-tools/musl-cross), which this project uses to build its ARM64 and x86-64 musl cross-compilers.
