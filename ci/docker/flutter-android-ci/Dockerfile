# App-Flutter: dedicated Android build & release image for the Woodpecker linux/amd64 agent.
# Keeps the PR quality-only image (ci/docker/flutter-quality/Dockerfile) isolated from Android SDK/NDK.
FROM ubuntu:24.04

ARG FLUTTER_VERSION=3.47.6
ARG FLUTTER_REVISION=5fc346839b5d0eef006ed8404392afb4dfae428d
ARG ANDROID_CMDLINE_TOOLS_VERSION=13114758
ARG ANDROID_CMDLINE_TOOLS_SHA256=7ec965280a073311c339e571cd5de778b9975026cfcbe79f2b1cdcb1e15317ee
ARG ANDROID_COMPILE_SDK=36
ARG ANDROID_BUILD_TOOLS=36.0.0
ARG ANDROID_NDK_VERSION=28.2.13676358
ARG ANDROID_CMAKE_VERSION=3.22.1

ENV DEBIAN_FRONTEND=noninteractive \
    CI=true \
    JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64 \
    ANDROID_HOME=/opt/android-sdk-linux \
    ANDROID_SDK_ROOT=/opt/android-sdk-linux \
    PUB_CACHE=/opt/pub-cache \
    PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:/opt/android-sdk-linux/cmdline-tools/latest/bin:/opt/android-sdk-linux/platform-tools:${PATH}"

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        git \
        jq \
        openjdk-21-jdk-headless \
        unzip \
        xz-utils \
        zip \
        libglu1-mesa \
        libgl1 \
        fontconfig \
    && rm -rf /var/lib/apt/lists/*

# Fetch a fixed Flutter release and verify its exact git commit before installing tools.
RUN git clone --depth 1 --branch "${FLUTTER_VERSION}" \
        https://github.com/flutter/flutter.git /opt/flutter \
    && actual="$(git -C /opt/flutter rev-parse HEAD)" \
    && echo "Flutter revision: ${actual}" \
    && test "${actual}" = "${FLUTTER_REVISION}"

# Install Android command-line tools (verified by SHA-256) and required SDK/NDK packages.
RUN mkdir -p "${ANDROID_HOME}/cmdline-tools" \
    && curl -fsSL --retry 2 --connect-timeout 15 --max-time 300 \
        "https://dl.google.com/android/repository/commandlinetools-linux-${ANDROID_CMDLINE_TOOLS_VERSION}_latest.zip" \
        -o /tmp/cmdline-tools.zip \
    && printf '%s  %s\n' "${ANDROID_CMDLINE_TOOLS_SHA256}" '/tmp/cmdline-tools.zip' | sha256sum -c - \
    && unzip -q /tmp/cmdline-tools.zip -d "${ANDROID_HOME}/cmdline-tools" \
    && mv "${ANDROID_HOME}/cmdline-tools/cmdline-tools" "${ANDROID_HOME}/cmdline-tools/latest" \
    && rm -f /tmp/cmdline-tools.zip \
    && yes | sdkmanager --licenses >/dev/null \
    && sdkmanager \
        "platform-tools" \
        "platforms;android-${ANDROID_COMPILE_SDK}" \
        "build-tools;${ANDROID_BUILD_TOOLS}" \
        "ndk;${ANDROID_NDK_VERSION}" \
        "cmake;${ANDROID_CMAKE_VERSION}" \
    && flutter config --no-analytics --android-sdk "${ANDROID_HOME}" \
    && dart --disable-analytics \
    && flutter precache --android --linux \
    && flutter --version \
    && dart --version

WORKDIR /workspace
