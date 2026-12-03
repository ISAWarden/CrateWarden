#!/bin/bash
set -x
TARGET=$1
echo "Building musl for $TARGET"
cd musl-cross
mkdir repo
cd repo
git config --global init.defaultBranch main
# We create an empty repo to clone the exact hash known-to-work
git init
git remote add origin https://github.com/cross-tools/musl-cross.git
git -c protocol.version=2 fetch origin ecb2430ef4f578a252a2221f18c1b7f84bc91ef1
git reset --hard FETCH_HEAD
git submodule update --init

./scripts/make $TARGET
sudo tar -xf $TARGET.tar.xz -C /opt/x-tools
cd ..
