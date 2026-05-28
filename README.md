# HieuNP5 — Docker Mock Project

Tiện ích C kiểm tra Python 3.9 trên nền OpenWRT, build và test hoàn toàn trong Docker.  
Không cần cài bất cứ thứ gì trên máy host ngoài **Git** và **Docker**.

---

## Mục lục

1. [Bối cảnh và mục tiêu](#1-bối-cảnh-và-mục-tiêu)
2. [Kiến trúc hệ thống](#2-kiến-trúc-hệ-thống)
3. [Cấu trúc thư mục](#3-cấu-trúc-thư-mục)
4. [Yêu cầu](#4-yêu-cầu)
5. [Các bước thực hiện trên terminal](#5-các-bước-thực-hiện-trên-terminal)
6. [Giải thích kỹ thuật](#6-giải-thích-kỹ-thuật)
7. [Luồng hoạt động](#7-luồng-hoạt-động)
8. [Output mẫu](#8-output-mẫu)
9. [Git workflow](#9-git-workflow)
10. [Thông tin build](#10-thông-tin-build)

---

## 1. Bối cảnh và mục tiêu

### Tại sao có project này?

Trong phát triển phần mềm nhúng, developer viết code trên máy x86 (laptop/PC) nhưng phần mềm phải chạy trên thiết bị ARM (router, Raspberry Pi, BeagleBone...). Đây gọi là **cross-compilation** — compile trên một kiến trúc CPU, chạy trên kiến trúc khác.

Project này mô phỏng quy trình đó:

```
Viết code C  →  Cross-compile cho ARM  →  Đóng gói .ipk  →  Deploy lên OpenWRT
(trên x86)       (trong Docker)           (OpenWRT SDK)      (Raspberry Pi 4B)
```

### Mục tiêu cụ thể

- Viết tiện ích C kiểm tra Python 3.9 có trên hệ thống không
- Containerize toàn bộ môi trường build bằng Docker
- Dùng OpenWRT SDK để cross-compile ra binary ARM thật
- Đóng gói thành `.ipk` — định dạng package chuẩn của OpenWRT
- Quản lý code bằng Git với branch và tag đúng quy trình

---

## 2. Kiến trúc hệ thống

### Docker không chạy kernel riêng

Một hiểu lầm phổ biến là Docker chạy hệ điều hành riêng. Thực tế:

```
Laptop Ubuntu (kernel x86_64)
│
└── Docker Container
    ├── Dùng chung kernel với host  ← kernel không thay đổi
    └── Có userspace riêng          ← đây là thứ Docker cô lập
        ├── filesystem
        ├── thư viện (musl/glibc)
        ├── package manager (apt/opkg)
        └── process tree
```

Khi dùng `ubuntu:22.04` làm base image, container có **userspace Ubuntu** nhưng vẫn dùng kernel của host.

### Tại sao cần OpenWRT SDK trong Docker?

```
Vấn đề                          Giải pháp
──────────────────────────────  ─────────────────────────────────
gcc thường chỉ build cho x86  → SDK có aarch64-openwrt-linux-musl-gcc
Ubuntu 22.04 không có Py 3.9  → Thêm PPA deadsnakes vào Docker
.ipk cần đúng cấu trúc chuẩn  → SDK tự xử lý qua BuildPackage macro
Không có Pi để test            → Docker simulate môi trường đích
```

---

## 3. Cấu trúc thư mục

```
HieuNP5_Docker_Mock_Project/
│
├── Dockerfile            ← Công thức tạo môi trường build
├── Makefile              ← Giao diện duy nhất cho người dùng
├── README.md
│
├── src/
│   ├── check_python.c    ← Ứng dụng C — logic chính
│   └── Makefile          ← Compile file C (hỗ trợ cả gcc và cross-compile)
│
└── openwrt/
    └── Makefile          ← OpenWRT package definition — tạo file .ipk
```

### Vai trò từng file

| File | Ai dùng | Làm gì |
|------|---------|--------|
| `Makefile` (gốc) | Người dùng gõ lệnh | Wrap docker run, điểm vào duy nhất |
| `Dockerfile` | `docker build` | Dựng môi trường: Ubuntu + Py3.9 + SDK |
| `src/check_python.c` | gcc / cross-compiler | Code ứng dụng thật |
| `src/Makefile` | Được gọi bởi Docker / SDK | Compile file C |
| `openwrt/Makefile` | OpenWRT SDK | Cross-compile + đóng gói .ipk |

---

## 4. Yêu cầu

| Công cụ | Phiên bản | Ghi chú |
|---------|-----------|---------|
| Docker | 20.10+ | Cài qua `curl -fsSL https://get.docker.com \| sudo sh` |
| Git | bất kỳ | `sudo apt install git` |
| Make | bất kỳ | `sudo apt install make` |

> **Không cần** cài gcc, python3.9, hay OpenWRT SDK trực tiếp trên máy host.  
> Tất cả đã được đóng gói trong Docker image.

---

## 5. Các bước thực hiện trên terminal

### Bước 0 — Kiểm tra môi trường (chỉ cần 2 thứ)

```bash
docker --version
git --version
```

![Step 0](Photo/Screenshot-0.png)

---

### Bước 1 — Clone repo về máy

```bash
git clone https://github.com/NguyenPhanHieu/HieuNP5_Docker_Mock_Project.git
cd HieuNP5_Docker_Mock_Project
```

Hoặc nếu tạo mới từ đầu:

```bash
mkdir HieuNP5_Docker_Mock_Project
cd HieuNP5_Docker_Mock_Project
mkdir -p src openwrt
```
![Step 1](Photo/Screenshot-1.png)
---

### Bước 2 — Xem cấu trúc project

```bash
find . -not -path './.git/*' | sort
```

Kết quả mong đợi:
```
.
├── Dockerfile
├── Makefile
├── README.md
├── openwrt/
│   └── Makefile
└── src/
    ├── check_python.c
    └── Makefile
```
![Step 2](Photo/Screenshot-2.png)
---

### Bước 3 — Khởi tạo Git và tạo branch

```bash
git init
git config user.name  "Nguyen Phan Hieu"
git config user.email "hieunp5@example.com"

# Tạo .gitignore
cat > .gitignore << 'EOF'
src/check_python
src/*.o
*.ipk
.config
EOF

# Commit ban đầu trên main
git checkout -b main
git add .
git commit -m "chore: scaffold project structure with Dockerfile and Makefiles"

# Tạo feature branch — làm việc trên này
git checkout -b feature/python-version-check
git add src/check_python.c
git commit -m "feat: implement python3.9 detection utility in C

- Dùng system() để kiểm tra python3.9 có trong PATH
- Dùng popen() để đọc chuỗi version
- In ra stdout theo format: Detected Python Version: x.x.x
- Ghi log vào /tmp/python_ver.log
- Thoát exit code 1 nếu không tìm thấy Python 3.9"

# Đánh tag release
git tag -a v1.0-python-check -m "v1.0 — initial release for evaluation"
```

Kiểm tra:
```bash
git log --oneline --graph --all --decorate
git tag -l
git branch -a
```

![Step 3](Photo/Screenshot-3.png)

---

### Bước 4 — Build Docker image

```bash
make build-image
```

Quá trình này mất **5–15 phút** lần đầu vì:
- Tải Ubuntu 22.04
- Cài Python 3.9 từ PPA deadsnakes
- Cài build tools (~30 packages)
- Tải OpenWRT SDK (~500MB)

Khi thấy dòng này là xong:
```
Successfully tagged hieunp5-openwrt:v1
```

Kiểm tra image vừa tạo:
```bash
docker images | grep hieunp5-openwrt
```

![Step 4](Photo/Screenshot-4.png)

---

### Bước 5 — Compile binary

```bash
make
```

Docker sẽ chạy container, vào thư mục `src/`, gọi `make` để compile `check_python.c` bằng `gcc`.

Kết quả mong đợi:
```
gcc -Wall -Wextra -O2 -c -o check_python.o check_python.c
gcc  -o check_python check_python.o
```

![Step 5](Photo/Screenshot-5.png)

---

### Bước 6 — Chạy app trong container

```bash
make run
```

Kết quả mong đợi:
```
Detected Python Version: Python 3.9.x
Log saved  : /tmp/python_ver.log
```

![Step 6](Photo/Screenshot-6.png)

---

### Bước 7 — Vào shell container để kiểm tra log

```bash
docker run --rm -it \
  -v $(PWD):/workspace/HieuNP5_Docker_Mock_Project \
  hieunp5-openwrt:v1 /bin/bash
```

Bên trong container:
```bash
# Xác nhận môi trường
uname -a
python3.9 --version

# Chạy app thủ công
cd /workspace/HieuNP5_Docker_Mock_Project/src
./check_python

# Xem log
cat /tmp/python_ver.log

# Thoát
exit
```

![Step 7](Photo/Screenshot-7.png)

---

### Bước 8 — Cross-compile và đóng gói .ipk

```bash
make package
```

Quá trình này:
1. Copy `src/` và `openwrt/Makefile` vào đúng vị trí trong OpenWRT SDK
2. Chạy `make defconfig` để SDK generate cấu hình mặc định
3. Chạy `make package/check_python/compile V=s` — SDK dùng `aarch64-openwrt-linux-musl-gcc` để cross-compile
4. Copy file `.ipk` ra thư mục project

Kết quả:
```bash
ls -lh *.ipk
# check_python_1.0-1_aarch64_cortex-a72.ipk
```

![Step 8](Photo/Screenshot-8.png)

---

### Bước 9 — Push lên GitHub

```bash
# Kết nối remote
git remote add origin https://github.com/NguyenPhanHieu/HieuNP5_Docker_Mock_Project.git

# Push tất cả
git push -u origin main
git push -u origin feature/python-version-check
git push --tags
```

---

### Bước 10 — Dọn dẹp

```bash
make clean
```

---

## 6. Giải thích kỹ thuật

### `src/check_python.c`

#### Tại sao dùng `system()` để kiểm tra, `popen()` để đọc version?

Hai hàm này có mục đích khác nhau:

```c
// system() — chỉ quan tâm đến exit code, không cần output
int ret = system("which python3.9 > /dev/null 2>&1");
// ret == 0 → có python3.9
// ret != 0 → không có

// popen() — cần đọc text output
FILE *pipe = popen("python3.9 --version 2>&1", "r");
fgets(buf, sizeof(buf), pipe);
// buf = "Python 3.9.19"
```

`2>&1` redirect stderr về stdout. Cần thiết vì `python3.9 --version` in ra **stderr** trên một số phiên bản CPython cũ — quirk lịch sử của Python.

#### Tại sao `fprintf(stderr, ...)` thay vì `printf(...)`?

```
stdout  →  output bình thường  →  có thể pipe sang lệnh khác
stderr  →  thông báo lỗi       →  không bị lẫn vào output

Ví dụ: ./check_python | grep "Python"
  → nếu lỗi in ra stdout: grep sẽ đọc được thông báo lỗi (sai)
  → nếu lỗi in ra stderr: grep chỉ đọc output thật (đúng)
```

#### Tại sao phải `pclose()` sau `popen()`?

`popen()` tạo ra một **process con** (shell chạy lệnh). Nếu không `pclose()`:
- Process con biến thành zombie
- File descriptor bị leak
- Chạy nhiều lần sẽ cạn kiệt tài nguyên

---

### `src/Makefile`

```makefile
CC ?= gcc
```

Dấu `?=` nghĩa là "gán mặc định nếu chưa có giá trị". Nếu OpenWRT SDK gọi và truyền `CC=aarch64-openwrt-linux-musl-gcc` thì giá trị đó được dùng, không phải `gcc`.

---

### `openwrt/Makefile`

File này dùng macro của OpenWRT Build System, không phải Makefile thông thường.

```makefile
$(eval $(call BuildPackage,check_python))
```

Dòng này là **bắt buộc** — không có nó SDK không biết package tồn tại. `BuildPackage` là macro đăng ký tất cả các `define Package/...` ở trên với hệ thống build.

```makefile
DEPENDS := +python3-light
```

Dấu `+` nghĩa là **runtime dependency**: khi người dùng chạy `opkg install check_python.ipk` trên thiết bị, `opkg` sẽ tự động cài `python3-light` nếu chưa có.

---

### `Dockerfile`

```dockerfile
RUN wget -q \
    https://archive.openwrt.org/releases/23.05.2/...
```

Dùng `archive.openwrt.org` thay vì `downloads.openwrt.org` vì bản 23.05.2 đã được chuyển vào kho lưu trữ dài hạn — `downloads.openwrt.org` chỉ giữ bản mới nhất. Dùng `downloads.openwrt.org` sẽ báo lỗi 404.

---

### `Makefile` gốc

```makefile
docker run --rm \
    -v $(PWD):$(WORKSPACE) \
    ...
```

- `--rm`: xóa container ngay sau khi chạy xong, không để lại rác
- `-v $(PWD):$(WORKSPACE)`: mount thư mục hiện tại vào container — file được compile/tạo ra bên trong container xuất hiện ngay trên máy host, không bị mất khi container xóa

---

## 7. Luồng hoạt động

```
HOST (Ubuntu laptop)
│
├── make build-image
│     └── docker build
│           ├── Ubuntu 22.04
│           ├── + Python 3.9 (PPA deadsnakes)
│           ├── + build-essential, gcc, make...
│           └── + OpenWRT SDK 23.05.2 (bcm27xx/bcm2711)
│                 └── image: hieunp5-openwrt:v1
│
├── make  ←─────────────────────────────────────────────────────────┐
│     └── docker run hieunp5-openwrt:v1                             │
│           └── cd src/ && make                                      │
│                 └── gcc → check_python (x86 binary, để test)      │
│                                                                    │
├── make run                                                         │
│     └── docker run hieunp5-openwrt:v1                             │
│           └── ./src/check_python                                   │
│                 ├── "Detected Python Version: Python 3.9.x"       │
│                 └── /tmp/python_ver.log                            │
│                                                                    │
└── make package                                                     │
      └── docker run hieunp5-openwrt:v1                             │
            ├── cp src/ + openwrt/Makefile → SDK/package/           │
            ├── make defconfig                                       │
            ├── make package/check_python/compile                   │
            │     └── aarch64-openwrt-linux-musl-gcc                │
            │           └── check_python (ARM binary)               │
            └── check_python_1.0-1_aarch64_cortex-a72.ipk ─────────┘
                  (copy về thư mục host qua volume mount)

DEPLOY (khi có Raspberry Pi 4B thật):
  scp check_python_1.0-1_aarch64_cortex-a72.ipk root@<pi-ip>:/tmp/
  ssh root@<pi-ip> 'opkg install /tmp/check_python_1.0-1_aarch64_cortex-a72.ipk'
  ssh root@<pi-ip> 'check_python'
```

---

## 8. Output mẫu

### Khi Python 3.9 có sẵn

```
Detected Python Version: Python 3.9.19
Log saved  : /tmp/python_ver.log
```

```bash
$ cat /tmp/python_ver.log
Detected Python Version: Python 3.9.19
```

Exit code: `0`

### Khi Python 3.9 không có

```
Error: Python 3.9 not found
```

Exit code: `1`

---

## 9. Git workflow

### Cấu trúc branch

```
main                              ← code ổn định
 └── feature/python-version-check ← tính năng đang phát triển
       └── tag: v1.0-python-check  ← milestone release
```

### Conventional Commits

| Prefix | Ý nghĩa | Ví dụ |
|--------|---------|-------|
| `feat:` | Tính năng mới | `feat: implement python3.9 detection` |
| `fix:` | Sửa bug | `fix: handle popen null return` |
| `chore:` | Setup, config | `chore: scaffold project structure` |
| `docs:` | Tài liệu | `docs: add terminal screenshots` |

### Thêm ảnh chụp màn hình vào README

```bash
mkdir screenshots
cp ~/Pictures/step*.png screenshots/
git add screenshots/
git commit -m "docs: add terminal screenshots for each build step"
git push origin feature/python-version-check
```

---

## 10. Thông tin build

| Mục | Giá trị |
|-----|---------|
| Git branch | `feature/python-version-check` |
| Git tag | `v1.0-python-check` |
| Docker image | `hieunp5-openwrt:v1` |
| Base OS | Ubuntu 22.04 LTS |
| OpenWRT SDK | `23.05.2 — bcm27xx/bcm2711` |
| Target | Raspberry Pi 4B (`aarch64_cortex-a72`) |
| Cross-compiler | `aarch64-openwrt-linux-musl-gcc 12.3.0` |
| Python | 3.9.x (PPA deadsnakes) |


## Link GitHub : https://github.com/NguyenPhanHieu/HieuNP5_Docker_Mock_Project.git
