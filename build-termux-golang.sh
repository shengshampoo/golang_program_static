
#! /bin/bash

set -e

WORKSPACE=/tmp/workspace
mkdir -p $WORKSPACE
mkdir -p /work/artifact

# https://github.com/HomuHomu833/android-ndk-custom
curl -sL "https://github.com/HomuHomu833/android-ndk-custom/releases/download/r30/android-ndk-r30-$(uname -m)-linux-musl.tar.xz" | tar x --xz

export ANDROID_NDK_HOME="/android-ndk-r30"
export ANDROID_NDK="/android-ndk-r30"
export ANDROID_NDK_ROOT="/android-ndk-r30"
export NDK_TOOLCHAIN=$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin
export TARGET=aarch64-linux-android
export API=24

export HOST_CC=$NDK_TOOLCHAIN/clang
export HOST_CXX=$NDK_TOOLCHAIN/clang++
mv /usr/bin/cc /usr/bin/cc.old
ln -sf $NDK_TOOLCHAIN/clang /usr/bin/cc

export CC_aarch64_linux_android=$NDK_TOOLCHAIN/${TARGET}${API}-clang
export CXX_aarch64_linux_android=$NDK_TOOLCHAIN/${TARGET}${API}-clang++
export AR_aarch64_linux_android=$NDK_TOOLCHAIN/llvm-ar
export AS_aarch64_linux_android=$CC_aarch64_linux_android
export LD_aarch64_linux_android=$NDK_TOOLCHAIN/ld
export RANLIB_aarch64_linux_android=$NDK_TOOLCHAIN//llvm-ranlib
export STRIP_aarch64_linux_android=$NDK_TOOLCHAIN//llvm-strip
export CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER=$NDK_TOOLCHAIN/${TARGET}${API}-clang

# iNetspeed
cd $WORKSPACE
git clone https://github.com/tsosunchia/iNetSpeed-CLI
cd iNetSpeed-CLI
VERSION="${VERSION:-$(git describe --tags --always 2>/dev/null || echo "dev")}" && \
COMMIT="$(git rev-parse --short HEAD 2>/dev/null || echo "unknown")" && \
DATE="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
LDFLAGS="-s -w -X main.version=${VERSION} -X main.commit=${COMMIT} -X main.date=${DATE}"
CGO_ENABLED=1 GOOS=android GOARCH=arm64 go build -pgo=auto -a -ldflags "${LDFLAGS}" -o ./inetspeed ./cmd/speedtest

tar vcJf ./inetspeed.tar.xz inetspeed
cp ./inetspeed.tar.xz /work/artifact

# NTrace-core
cd $WORKSPACE
git clone https://github.com/nxtrace/NTrace-core
cd NTrace-core
sed -i 's/go 1.26.4/go 1.26.3/' go.mod
VERSION="${VERSION:-$(git describe --tags --always 2>/dev/null || echo "dev")}" && \
COMMIT="$(git rev-parse --short HEAD 2>/dev/null || echo "unknown")" && \
DATE="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
LDFLAGS="-s -w -X main.version=${VERSION} -X main.commit=${COMMIT} -X main.date=${DATE}"
CGO_ENABLED=1 GOOS=android GOARCH=arm64 go build -trimpath -pgo=auto -a -ldflags "${LDFLAGS}" -o ./nexttrace .

tar vcJf ./nexttrace.tar.xz nexttrace
cp ./nexttrace.tar.xz /work/artifact

# rclone
cd $WORKSPACE
git clone https://github.com/rclone/rclone
cd rclone
CGO_ENABLED=1 GOOS=android GOARCH=arm64 go build -pgo=auto -a -ldflags '-w -s'

tar vcJf ./rclone.tar.xz rclone
cp ./rclone.tar.xz /work/artifact

# q
cd $WORKSPACE
git clone https://github.com/natesales/q
cd q
CGO_ENABLED=1 GOOS=android GOARCH=arm64 go build -pgo=auto -a -ldflags '-w -s -X main.version=release'

tar vcJf ./q.tar.xz q
cp ./q.tar.xz /work/artifact

# doggo
cd $WORKSPACE
git clone https://github.com/mr-karan/doggo
cd doggo
sed -i 's/go 1.26.4/go 1.26.3/' go.mod
HASH="$(git rev-parse --short HEAD)"
BUILD_DATE="$(date '+%Y-%m-%d %H:%M:%S')"
VERSION=$HASH
CGO_ENABLED=1 GOOS=android GOARCH=arm64 go build -pgo=auto -a -ldflags="-w -s -X 'main.buildVersion=${VERSION}' -X 'main.buildDate=${BUILD_DATE}'" -o ./doggo ./cmd/doggo/

tar vcJf ./doggo.tar.xz doggo
cp ./doggo.tar.xz /work/artifact

# gotify
npm install -g typescript
tsc -v
cd $WORKSPACE
git clone https://github.com/gotify/server
cd ./server/ui
npm install . --force
yarn build && cd ../
export LD_FLAGS="-w -s -X main.Version=$(git describe --tags | cut -c 2-) -X main.BuildDate=$(date "+%F-%T") -X main.Commit=$(git rev-parse --verify HEAD) -X main.Mode=prod"
CGO_ENABLED=1 GOOS=android GOARCH=arm64 go build -pgo=auto -a -ldflags="$LD_FLAGS -w -s" -o gotify-server

tar vcJf ./gotify-server.tar.xz gotify-server
cp ./gotify-server.tar.xz /work/artifact
