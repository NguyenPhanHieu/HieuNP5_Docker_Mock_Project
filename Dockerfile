# Dockerfile
#
# Môi trường build cho check_python utility.
# Bao gồm: Python 3.9, build tools, và OpenWRT SDK cho Raspberry Pi 4B.
#
# Máy host chỉ cần Docker — không cần cài gcc, python, hay SDK.

FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

# ---- Bước 1: Thêm PPA deadsnakes để lấy Python 3.9 ----
# Ubuntu 22.04 chỉ có Python 3.10 mặc định.
# PPA deadsnakes cung cấp nhiều version Python ngoài repo chính thức.
RUN apt-get update && apt-get install -y \
    software-properties-common \
    gnupg2 \
    curl \
    && add-apt-repository ppa:deadsnakes/ppa -y

# ---- Bước 2: Cài Python 3.9 và build tools ----
RUN apt-get update && apt-get install -y \
    python3.9 \
    python3.9-dev \
    python3.9-distutils \
    python3-distutils \
    build-essential \
    gcc \
    g++ \
    make \
    gawk \
    git \
    wget \
    rsync \
    unzip \
    file \
    libncurses5-dev \
    libncursesw5-dev \
    libssl-dev \
    libelf-dev \
    zlib1g-dev \
    subversion \
    ccache \
    fastjar \
    ecj \
    sudo \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# ---- Bước 3: Tải OpenWRT SDK cho Raspberry Pi 4B ----
# Target: bcm27xx/bcm2711 = Raspberry Pi 4B (aarch64_cortex-a72)
# Dùng archive.openwrt.org vì bản 23.05.2 đã được chuyển khỏi
# downloads.openwrt.org (chỉ giữ bản mới nhất).
WORKDIR /opt

RUN wget -q \
    https://archive.openwrt.org/releases/23.05.2/targets/bcm27xx/bcm2711/openwrt-sdk-23.05.2-bcm27xx-bcm2711_gcc-12.3.0_musl.Linux-x86_64.tar.xz \
    && tar -xf openwrt-sdk-*.tar.xz \
    && mv openwrt-sdk-*/ openwrt-sdk \
    && rm -f openwrt-sdk-*.tar.xz

# ---- Bước 4: Copy project và compile thử ----
WORKDIR /workspace/HieuNP5_Docker_Mock_Project

COPY . .

# Compile binary x86 để kiểm tra môi trường hoạt động đúng
RUN make -C src/

# Mặc định vào bash shell để tiện debug và test
CMD ["/bin/bash"]
