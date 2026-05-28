# src/Makefile
# Compile check_python.c thành binary.
# Hoạt động trong 2 ngữ cảnh:
#   1. Local build  : CC=gcc        (dùng khi test trong Docker)
#   2. Cross-compile: CC=aarch64-*  (dùng khi OpenWRT SDK gọi)

TARGET  := check_python
SRC     := check_python.c
OBJ     := check_python.o

# Giá trị mặc định nếu không được truyền từ ngoài vào
CC      ?= gcc
CFLAGS  ?= -Wall -Wextra -O2
LDFLAGS ?=

.PHONY: all clean

all: $(TARGET)

$(TARGET): $(OBJ)
	$(CC) $(LDFLAGS) -o $@ $^

$(OBJ): $(SRC)
	$(CC) $(CFLAGS) -c -o $@ $<

clean:
	rm -f $(TARGET) $(OBJ)
