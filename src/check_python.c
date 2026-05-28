/*
 * check_python.c
 *
 * Mục đích : Kiểm tra Python 3.9 có được cài trên hệ thống không,
 *            in version ra terminal và ghi vào file log.
 *
 * Môi trường đích : OpenWRT 23.05 / Raspberry Pi 4B (aarch64_cortex-a72)
 * Tác giả         : HieuNP5 - Mock Project
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* ---- Hằng số cấu hình ---- */
#define PY_CMD_CHECK    "which python3.9 > /dev/null 2>&1"
#define PY_CMD_VERSION  "python3.9 --version 2>&1"
#define LOG_PATH        "/tmp/python_ver.log"
#define VER_BUF_SIZE    128
#define LOG_BUF_SIZE    160   /* "Detected Python Version: " (26) + version (128) + margin */

/* ------------------------------------------------------------------ */
/* Ghi nội dung msg vào file log LOG_PATH.                            */
/* ------------------------------------------------------------------ */
static int log_result(const char *msg)
{
    FILE *fp = fopen(LOG_PATH, "w");
    if (!fp) {
        fprintf(stderr, "Warning: cannot open %s for writing\n", LOG_PATH);
        return -1;
    }
    fprintf(fp, "%s\n", msg);
    fclose(fp);
    return 0;
}

/* ------------------------------------------------------------------ */
/* Kiểm tra python3.9 có trong PATH không.                            */
/* Trả về 1 nếu có, 0 nếu không.                                      */
/* ------------------------------------------------------------------ */
static int python39_exists(void)
{
    return system(PY_CMD_CHECK) == 0;
}

/* ------------------------------------------------------------------ */
/* Lấy chuỗi version từ python3.9 --version.                          */
/* Trả về 1 nếu thành công, 0 nếu thất bại.                           */
/* ------------------------------------------------------------------ */
static int read_version(char *buf, int buf_size)
{
    FILE *pipe = popen(PY_CMD_VERSION, "r");
    if (!pipe) {
        fprintf(stderr, "Error: popen failed\n");
        return 0;
    }

    int ok = (fgets(buf, buf_size, pipe) != NULL);
    pclose(pipe);

    if (!ok) {
        fprintf(stderr, "Error: could not read version string\n");
        return 0;
    }

    /* Cắt ký tự newline ở cuối nếu có */
    buf[strcspn(buf, "\n")] = '\0';
    return 1;
}

/* ------------------------------------------------------------------ */
/* main                                                                */
/* ------------------------------------------------------------------ */
int main(void)
{
    char ver_buf[VER_BUF_SIZE];
    char log_msg[LOG_BUF_SIZE];

    /* Bước 1: kiểm tra sự tồn tại của python3.9 */
    if (!python39_exists()) {
        const char *err = "Error: Python 3.9 not found";
        fprintf(stderr, "%s\n", err);
        log_result(err);
        return EXIT_FAILURE;
    }

    /* Bước 2: đọc chuỗi version */
    if (!read_version(ver_buf, sizeof(ver_buf))) {
        log_result("Error: failed to retrieve Python 3.9 version");
        return EXIT_FAILURE;
    }

    /* Bước 3: in ra terminal theo format yêu cầu */
    snprintf(log_msg, sizeof(log_msg), "Detected Python Version: %s", ver_buf);
    printf("%s\n", log_msg);

    /* Bước 4: ghi log */
    log_result(log_msg);
    printf("Log saved  : %s\n", LOG_PATH);

    return EXIT_SUCCESS;
}
