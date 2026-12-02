#include <errno.h>
#include <stdint.h>

#ifdef _WIN32
#include <fcntl.h>
#include <io.h>
#define read_fd _read
#define write_fd _write
#else
#include <unistd.h>
#define read_fd read
#define write_fd write
#endif

void expense_init_stdio(void) {
#ifdef _WIN32
    _setmode(0, _O_BINARY);
    _setmode(1, _O_BINARY);
#endif
}

int32_t expense_read_stdin(uint8_t *buf, int32_t len) {
    int32_t count;
    do {
        count = (int32_t)read_fd(0, buf, len);
    } while (count < 0 && errno == EINTR);
    return count;
}

void expense_write_stdout(const uint8_t *buf, int32_t len) {
    while (len > 0) {
        int32_t count = (int32_t)write_fd(1, buf, len);
        if (count < 0 && errno == EINTR) {
            continue;
        }
        if (count <= 0) {
            return;
        }
        buf += count;
        len -= count;
    }
}
