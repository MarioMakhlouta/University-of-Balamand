# SMBS — Complete Line-by-Line Code Explanation

**Course:** CSIS 221 – Operating Systems  
**Project:** Secure Multi-threaded Banking System

> This document explains **every meaningful line** of all four project files, describes the **limitations** of the current design, and provides **30 defense questions with full answers** you can use to prepare for your presentation.

---

## Table of Contents

1. [bank_common.h — Line by Line](#file-1-bank_commonh)
2. [Makefile — Line by Line](#file-2-makefile)
3. [bank_client.c — Line by Line](#file-3-bank_clientc)
4. [bank_server.c — Line by Line](#file-4-bank_serverc)
   - [Includes and Constants](#41-includes-and-constants)
   - [Data Structures](#42-data-structures)
   - [Utility Functions: Hex Conversion](#43-utility-functions-hex-conversion)
   - [Password Hashing](#44-password-hashing)
   - [AES Encryption / Decryption](#45-aes-encryption--decryption)
   - [Reader/Writer Lock](#46-readerwriter-lock)
   - [Authentication](#47-authentication)
   - [Banking Operations](#48-banking-operations)
   - [Worker Thread](#49-worker-thread)
   - [Setup Commands](#410-setup-commands)
   - [Signal Handler and Main Loop](#411-signal-handler-and-main-loop)
5. [Project Limitations](#project-limitations)
6. [Defense Questions & Answers](#defense-questions--answers)

---

## File 1: `bank_common.h`

This file is the **shared contract** between the client and the server. Both programs include it. If either side changes a struct field without updating this file, their messages will be misaligned and communication will break silently.

---

```c
#ifndef BANK_COMMON_H
#define BANK_COMMON_H
```
**Lines 1–2 — Include guard.**  
`#ifndef` checks if `BANK_COMMON_H` has not been defined yet. If it hasn't, define it and include all the content below. This prevents the header from being processed twice if multiple `.c` files include it — avoids "duplicate definition" compiler errors.

---

```c
#include <stddef.h>
```
**Line 17 — Standard definitions.**  
Brings in `size_t` (the unsigned integer type used for memory sizes), which is needed for buffer size constants and array declarations.

---

```c
#define PUBLIC_FIFO "/tmp/smbs_public_fifo"
```
**Line 20 — The server's public address.**  
This is the **named pipe** (FIFO) that all clients write their requests to. It lives in `/tmp` so it is accessible by all users on the same machine. Both programs must agree on this exact string — if one used a different path, the client could never reach the server.

---

```c
#define MAX_USERNAME  32
#define MAX_PASSWORD  64
#define MAX_FIFO_PATH 128
#define MAX_MESSAGE   256
#define MAX_ACCOUNTS  100
```
**Lines 23–27 — Buffer size limits.**  
These define the maximum number of characters allowed in each field. They serve two purposes:
1. **Safety:** functions like `fgets` and `snprintf` use these as bounds to prevent buffer overflows.
2. **Fixed-size packets:** because the structs below use fixed-size arrays, every `bank_request_t` has the same byte size. The FIFO communication sends and receives the entire struct as one raw `write()`/`read()` call — this only works reliably if both sides agree on the exact size.

---

```c
#define USERS_FILE   "users.auth"
#define ACCOUNTS_DIR "accounts"
```
**Lines 30–31 — Server-side storage paths.**  
`users.auth` is a text file with one line per registered user. `accounts/` is a directory where each account's encrypted balance file is stored. These paths are relative to wherever the server binary is run from.

---

```c
typedef enum {
    OP_BALANCE  = 1,
    OP_DEPOSIT  = 2,
    OP_WITHDRAW = 3,
    OP_TRANSFER = 4,
    OP_QUIT     = 5
} operation_t;
```
**Lines 34–40 — Operation codes.**  
An `enum` is a named set of integer constants. Using an enum instead of raw numbers like `1`, `2`, `3` makes the code self-documenting and prevents typos. The client puts one of these values into `bank_request_t.operation`, and the server reads it to decide which function to call. `OP_QUIT = 5` is handled client-side only — the server never sees it.

---

```c
typedef struct {
    char   username[MAX_USERNAME];
    char   password[MAX_PASSWORD];
    char   private_fifo[MAX_FIFO_PATH];
    int    operation;
    int    src_account;
    int    dst_account;
    double amount;
} bank_request_t;
```
**Lines 48–56 — The request packet.**  
This is the exact block of bytes sent from client to server over the public FIFO.

- `username` and `password` — the user's credentials. The server uses these to authenticate every single request.
- `private_fifo` — the path of the client's own reply pipe (e.g., `/tmp/smbs_client_1234`). The server writes the response here. Without this field, the server would not know where to send the reply.
- `operation` — one of the `OP_*` codes above.
- `src_account` — the account the user wants to operate on. For transfers, this is the source (sending) account.
- `dst_account` — the destination account for transfers only. Unused for other operations.
- `amount` — how much money to move. Unused for balance checks.

---

```c
typedef struct {
    int    success;
    double balance;
    char   message[MAX_MESSAGE];
} bank_response_t;
```
**Lines 64–68 — The response packet.**  
The server sends this back on the client's private FIFO.

- `success` — `1` means the operation completed. `0` means it was denied or failed.
- `balance` — the account balance after the operation. Meaningful for all operations when `success == 1`.
- `message` — a human-readable description (e.g., `"Deposit committed."` or `"Insufficient funds."`).

---

```c
#endif
```
**Line 70 — End of include guard.** Closes the `#ifndef` block that started at line 1.

---

## File 2: `Makefile`

A Makefile automates the build process. Running `make` executes the rules below automatically.

---

```makefile
CC=gcc
```
**Line 7 — Compiler variable.**  
Sets the C compiler to `gcc` (GNU C Compiler). Using a variable here means you could switch to `clang` by changing only this one line.

---

```makefile
CFLAGS=-Wall -Wextra -Wpedantic -std=c11 -D_POSIX_C_SOURCE=200809L -g
```
**Line 8 — Compiler flags.**

| Flag | Meaning |
|---|---|
| `-Wall` | Enable all common warnings (unused variables, missing return, etc.) |
| `-Wextra` | Enable extra warnings not covered by `-Wall` |
| `-Wpedantic` | Enforce strict ISO C compliance |
| `-std=c11` | Compile as C11 (the 2011 C standard) |
| `-D_POSIX_C_SOURCE=200809L` | Expose POSIX.1-2008 functions like `mkfifo`, `getenv`, `sigaction` |
| `-g` | Include debug symbols so `gdb` can show line numbers |

Without `-D_POSIX_C_SOURCE=200809L`, the compiler would hide POSIX functions and produce "implicit declaration" errors.

---

```makefile
LDLIBS=-lssl -lcrypto -lpthread
```
**Line 9 — Linker libraries.**

| Flag | Library |
|---|---|
| `-lssl` | OpenSSL TLS/protocol layer (needed for `EVP_*` functions) |
| `-lcrypto` | OpenSSL cryptographic primitives (SHA-256, AES, RAND_bytes) |
| `-lpthread` | POSIX threads (`pthread_create`, `pthread_mutex_lock`, etc.) |

---

```makefile
all: bank_server bank_client
```
**Line 12 — Default target.**  
When you run `make` with no arguments, `make` builds the `all` target, which depends on both `bank_server` and `bank_client`, triggering both compilation rules.

---

```makefile
bank_server: bank_server.c bank_common.h
	$(CC) $(CFLAGS) bank_server.c -o bank_server $(LDLIBS)
```
**Lines 15–16 — Server build rule.**  
`bank_server` depends on `bank_server.c` and `bank_common.h`. If either file changes, `make` re-runs the compilation. The server binary links against OpenSSL (`-lssl -lcrypto`) and pthreads (`-lpthread`) because all the crypto and threading happens on the server side.

---

```makefile
bank_client: bank_client.c bank_common.h
	$(CC) $(CFLAGS) bank_client.c -o bank_client
```
**Lines 19–20 — Client build rule.**  
Notice there are **no `-lssl -lcrypto -lpthread` flags here**. The client does zero cryptography and spawns no threads, so those libraries are not needed. This keeps the client binary small and dependency-free.

---

```makefile
clean:
	rm -f bank_server bank_client
	rm -f /tmp/smbs_public_fifo /tmp/smbs_client_*
```
**Lines 23–25 — Clean rule.**  
Removes compiled binaries. Also removes any stale FIFO files from `/tmp` that might have been left behind if a previous run crashed before cleanup.

---

```makefile
.PHONY: all clean
```
**Line 27 — Phony targets.**  
Tells `make` that `all` and `clean` are not real files — they are command names. Without this, if a file named `clean` existed in the directory, `make clean` would do nothing (it would see the file as already "built").

---

## File 3: `bank_client.c`

The client is intentionally thin. Its only job is to collect user input, package it into a struct, send it through a FIFO, and display the server's response. All security and business logic lives on the server.

---

```c
#include "bank_common.h"
```
**Line 1 — Include the shared protocol.**  
Brings in `bank_request_t`, `bank_response_t`, `PUBLIC_FIFO`, `MAX_*` constants, and `operation_t`. This is how the client knows the exact struct layout and the server's FIFO address.

---

```c
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>
```
**Lines 15–23 — System headers.**

| Header | Used For |
|---|---|
| `errno.h` | `errno` variable for system call error codes |
| `fcntl.h` | `open()`, `O_RDONLY`, `O_WRONLY` flags |
| `signal.h` | `signal()`, `SIGPIPE` |
| `stdio.h` | `printf`, `fgets`, `puts` |
| `stdlib.h` | `atoi`, `strtod`, `exit` |
| `string.h` | `strlen`, `memset`, `snprintf` |
| `sys/stat.h` | `mkfifo()` |
| `sys/types.h` | `pid_t` and other POSIX types |
| `unistd.h` | `read()`, `write()`, `close()`, `unlink()`, `getpid()` |

---

```c
static char g_private_fifo[MAX_FIFO_PATH];
```
**Line 25 — Global private FIFO path.**  
`static` at file scope means this variable is not visible outside this `.c` file. It is global (not inside any function) so the `cleanup()` function registered with `atexit` can access it without receiving it as a parameter.

---

```c
static void cleanup(void)
{
    if (g_private_fifo[0] != '\0') {
        unlink(g_private_fifo);
    }
}
```
**Lines 28–33 — Cleanup function.**  
`unlink()` is the system call that deletes a file (or FIFO) by name. This function is registered with `atexit()` later, which means the OS will call it automatically whenever the program exits — whether normally (user types 5 to quit), via `exit()`, or after receiving a signal like Ctrl+C. The `[0] != '\0'` check ensures we only try to unlink if the path was actually set.

---

```c
static void trim_newline(char *text)
{
    size_t len = strlen(text);
    if (len > 0 && text[len - 1] == '\n') {
        text[len - 1] = '\0';
    }
}
```
**Lines 36–41 — Remove trailing newline.**  
`fgets()` includes the `\n` character in the buffer when the user presses Enter. If we leave it in, the username `"alice\n"` would not match `"alice"` in `users.auth`. This function finds the last character and replaces `\n` with the null terminator `\0`.

---

```c
static void read_line(const char *prompt, char *buffer, size_t size)
{
    printf("%s", prompt);
    fflush(stdout);

    if (fgets(buffer, (int)size, stdin) == NULL) {
        buffer[0] = '\0';
        return;
    }

    trim_newline(buffer);
}
```
**Lines 50–61 — Safe line reader.**  
- `printf("%s", prompt)` — print the prompt (e.g., `"Username: "`) without a newline so the cursor stays on the same line.
- `fflush(stdout)` — force the prompt text to appear immediately. Without this, buffered output might not display before `fgets` blocks waiting for input.
- `fgets(buffer, (int)size, stdin)` — reads up to `size-1` characters from keyboard input into `buffer`, always adding a null terminator. This is safer than `scanf("%s")` which has no size limit and can overflow the buffer.
- If `fgets` returns `NULL` (end-of-file or error), set buffer to empty string.

---

```c
static int read_int(const char *prompt)
{
    char line[64];
    read_line(prompt, line, sizeof(line));
    return atoi(line);
}

static double read_amount(const char *prompt)
{
    char line[64];
    read_line(prompt, line, sizeof(line));
    return strtod(line, NULL);
}
```
**Lines 64–76 — Typed input wrappers.**  
- `atoi()` converts a string like `"2"` to integer `2`. It returns `0` if the string is not a number.
- `strtod()` converts a string like `"250.50"` to double `250.5`. The second argument (a pointer for the "end" position) is `NULL` because we do not need error position tracking here.

---

```c
static int send_request(const bank_request_t *request, bank_response_t *response)
{
    int public_fd = open(PUBLIC_FIFO, O_WRONLY);
    if (public_fd == -1) {
        perror("Could not open server public FIFO. Is ./bank_server running?");
        return 0;
    }
```
**Lines 84–89 — Open the public FIFO for writing.**  
`open()` is a system call that returns a **file descriptor** — an integer handle for the open file/pipe. `O_WRONLY` means write-only. This call **blocks** until the server has the read end open (that is how FIFOs work — a writer blocks until a reader is ready). If the server is not running, `open()` will block forever or return `-1`. `perror` prints the system error message. Returning `0` signals the caller that the request failed.

---

```c
    ssize_t written = write(public_fd, request, sizeof(*request));
    close(public_fd);

    if (written != (ssize_t)sizeof(*request)) {
        fprintf(stderr, "Could not send the complete request to the server.\n");
        return 0;
    }
```
**Lines 92–99 — Write the request struct.**  
`write()` sends raw bytes from memory to the file descriptor. `sizeof(*request)` is the exact size of `bank_request_t` in bytes. After writing, we immediately `close()` the public FIFO — the client does not need to keep it open. The size check ensures the kernel accepted all bytes; a partial write would mean the server receives a corrupt packet.

---

```c
    int private_fd = open(request->private_fifo, O_RDONLY);
    if (private_fd == -1) {
        perror("Could not open private FIFO for server response");
        return 0;
    }

    ssize_t received = read(private_fd, response, sizeof(*response));
    close(private_fd);

    if (received != (ssize_t)sizeof(*response)) {
        fprintf(stderr, "Could not read a complete response from the server.\n");
        return 0;
    }

    return 1;
```
**Lines 101–116 — Wait for the server's response.**  
After sending the request, the client opens its own private FIFO for reading. `open()` with `O_RDONLY` on a FIFO **blocks** until the server opens the write end — effectively, the client waits here until the server is ready to respond. Then `read()` waits for the server to write the response. This is a **synchronous** (blocking) design: the client does nothing while the server is processing.

---

```c
static void print_menu(void)
{
    puts("");
    puts("Secure Multi-threaded Banking System");
    puts("1. Balance check");
    puts("2. Deposit");
    puts("3. Withdraw");
    puts("4. Transfer");
    puts("5. Quit");
}
```
**Lines 119–128 — Print the menu.**  
`puts()` prints a string and adds a newline automatically. Simple output function called before each menu choice prompt.

---

```c
int main(void)
{
    bank_request_t request;
    bank_response_t response;
    char username[MAX_USERNAME];
    char password[MAX_PASSWORD];
```
**Lines 130–135 — Main function variables.**  
All declared on the stack. `bank_request_t` and `bank_response_t` are the struct types from `bank_common.h`. `username` and `password` are read once at login and reused for every request in the session.

---

```c
    snprintf(g_private_fifo, sizeof(g_private_fifo),
             "/tmp/smbs_client_%ld", (long)getpid());
    unlink(g_private_fifo);
```
**Lines 141–143 — Create a unique private FIFO name.**  
`getpid()` returns the process's unique ID assigned by the OS. Using the PID in the name guarantees that two simultaneous clients running on the same machine get different FIFO names and cannot intercept each other's replies. `unlink()` removes any leftover FIFO from a previous crashed run, so `mkfifo` below does not fail with "file exists".

---

```c
    if (mkfifo(g_private_fifo, 0600) == -1) {
        perror("mkfifo private FIFO");
        return 1;
    }
```
**Lines 144–147 — Create the private FIFO.**  
`mkfifo()` is a POSIX system call that creates a named pipe. `0600` is the permission mode in octal: owner can read and write, group and others have no access. This prevents other users on the same machine from reading the server's response to this client.

---

```c
    atexit(cleanup);
```
**Line 149 — Register cleanup for automatic FIFO removal.**  
`atexit()` registers a function to be called automatically when the program exits through any normal path. This ensures the private FIFO is always deleted, even if the user quits with Ctrl+C or an unexpected error occurs.

---

```c
    signal(SIGPIPE, SIG_IGN);
```
**Line 155 — Ignore broken pipe signals.**  
`SIGPIPE` is sent to a process when it tries to write to a pipe whose read end has been closed. By default, `SIGPIPE` kills the program immediately. `SIG_IGN` tells the OS to ignore it, so the `write()` call instead returns `-1` with `errno = EPIPE`, which we can handle as a normal error.

---

```c
    read_line("Username: ", username, sizeof(username));
    read_line("Password: ", password, sizeof(password));
```
**Lines 157–158 — Login prompt.**  
Read credentials once. Note: the password is stored in plaintext in the `username` and `password` stack variables for the duration of the session. In a production system, the password would be cleared from memory (`memset`) after use and transmitted over an encrypted channel.

---

```c
    while (1) {
        int choice;

        print_menu();
        choice = read_int("Choose an option: ");
```
**Lines 160–164 — Main interaction loop.**  
Infinite loop that breaks only when the user picks option 5 (Quit). Each iteration shows the menu and reads the user's choice.

---

```c
        memset(&request, 0, sizeof(request));
        snprintf(request.username,     sizeof(request.username),     "%s", username);
        snprintf(request.password,     sizeof(request.password),     "%s", password);
        snprintf(request.private_fifo, sizeof(request.private_fifo), "%s", g_private_fifo);
        request.operation = choice;
```
**Lines 171–175 — Build the request packet.**  
`memset(&request, 0, sizeof(request))` zeroes out the entire struct before filling it. This is important because leftover values from the previous loop iteration might otherwise stay in fields not used by the current operation — for example, `dst_account` from a transfer would still be set the next time the user does a deposit. Zeroing prevents this.

`snprintf` copies strings with a size limit, preventing overflow if `username` is longer than `MAX_USERNAME`.

---

```c
        if (choice == OP_BALANCE) {
            request.src_account = read_int("Your account ID: ");
        } else if (choice == OP_DEPOSIT) {
            request.src_account = read_int("Your account ID: ");
            request.amount = read_amount("Deposit amount: ");
        } else if (choice == OP_WITHDRAW) {
            request.src_account = read_int("Your account ID: ");
            request.amount = read_amount("Withdrawal amount: ");
        } else if (choice == OP_TRANSFER) {
            request.src_account = read_int("Your account ID: ");
            request.dst_account = read_int("Destination account ID: ");
            request.amount = read_amount("Transfer amount: ");
        } else if (choice == OP_QUIT) {
            puts("Goodbye.");
            break;
        } else {
            puts("Invalid option.");
            continue;
        }
```
**Lines 177–195 — Fill operation-specific fields.**  
Each branch fills only the fields needed for that operation. `OP_QUIT` breaks the loop — no request is sent to the server. An invalid choice prints an error and calls `continue` to skip the `send_request` call and go back to the menu.

---

```c
        if (!send_request(&request, &response)) {
            continue;
        }

        printf("\nServer: %s\n", response.message);
        if (response.success) {
            printf("Balance: %.2f\n", response.balance);
        }
    }

    return 0;
```
**Lines 198–208 — Send request and show result.**  
If `send_request` fails (server not running, broken pipe, etc.), `continue` loops back to the menu without crashing. On success, `response.message` is always printed. `response.balance` is only printed when `success == 1` — a failed withdrawal should not print a balance, for example.

---

## File 4: `bank_server.c`

The server is the heart of the project. It handles authentication, encryption, concurrency, and all banking logic.

---

### 4.1 Includes and Constants

```c
#include "bank_common.h"
```
**Line 1 — Shared protocol.**  
Same header as the client, giving the server the same struct definitions and constants.

---

```c
#include <openssl/evp.h>
#include <openssl/rand.h>
#include <openssl/sha.h>
#include <pthread.h>
```
**Lines 20–23 — Key server-only headers.**

| Header | Used For |
|---|---|
| `openssl/evp.h` | EVP abstraction: `EVP_DigestInit`, `EVP_EncryptInit`, etc. |
| `openssl/rand.h` | `RAND_bytes()` — cryptographically secure random number generation |
| `openssl/sha.h` | `SHA256()` shortcut for key derivation |
| `pthread.h` | `pthread_create`, `pthread_mutex_lock`, `pthread_cond_wait`, etc. |

---

```c
#define SALT_BYTES     16
#define HASH_BYTES     SHA256_DIGEST_LENGTH
#define AES_KEY_BYTES  32
#define AES_IV_BYTES   16
#define FILE_BUFFER    4096
```
**Lines 32–36 — Cryptography sizes.**

| Constant | Value | Meaning |
|---|---|---|
| `SALT_BYTES` | 16 | 128-bit random salt per user |
| `HASH_BYTES` | 32 | SHA-256 output is always 256 bits = 32 bytes |
| `AES_KEY_BYTES` | 32 | AES-256 key is 256 bits = 32 bytes |
| `AES_IV_BYTES` | 16 | AES block size is 128 bits = 16 bytes |
| `FILE_BUFFER` | 4096 | Read buffer for decrypting account files |

---

### 4.2 Data Structures

```c
typedef struct {
    pthread_mutex_t mutex;
    pthread_cond_t  readers_ok;
    pthread_cond_t  writers_ok;
    int active_readers;
    int active_writer;
    int waiting_writers;
} account_lock_t;
```
**Lines 45–52 — Writer-preference reader/writer lock.**  
This is a custom synchronization primitive built from POSIX building blocks.

- `mutex` — protects the counters below from being modified by two threads at the same time.
- `readers_ok` — a condition variable that reader threads wait on when they cannot enter.
- `writers_ok` — a condition variable that writer threads wait on when they cannot enter.
- `active_readers` — how many threads are currently reading this account.
- `active_writer` — `1` if a thread is currently writing this account, `0` otherwise.
- `waiting_writers` — how many threads are queued waiting to write. This is what gives writers priority.

---

```c
typedef struct {
    char         username[MAX_USERNAME];
    int          account_id;
    unsigned char salt[SALT_BYTES];
    unsigned char hash[HASH_BYTES];
} user_record_t;
```
**Lines 55–60 — In-memory representation of one line from `users.auth`.**  
This struct is only used during authentication — it is filled by `parse_user_line` from a text line and used to verify the password hash. It is never written to disk as binary; `users.auth` is a text file.

---

```c
static account_lock_t g_account_locks[MAX_ACCOUNTS];
```
**Line 63 — Array of 100 account locks.**  
One lock per possible account ID. Index 0 is unused (account IDs start at 1). `static` at file scope means this array is private to this translation unit.

---

```c
static pthread_mutex_t g_auth_mutex = PTHREAD_MUTEX_INITIALIZER;
static int g_running = 1;
```
**Lines 66–67 — Global server state.**  
`g_auth_mutex` protects `users.auth` from concurrent reads/writes during setup. `PTHREAD_MUTEX_INITIALIZER` is a macro that statically initializes a mutex — no `pthread_mutex_init` call needed. `g_running` controls the main loop; the signal handler sets it to `0` to stop the server.

---

### 4.3 Utility Functions: Hex Conversion

```c
static void bytes_to_hex(const unsigned char *bytes, size_t len,
                          char *hex, size_t hex_size)
{
    size_t i;
    if (hex_size < (len * 2) + 1) { return; }
    for (i = 0; i < len; i++) {
        snprintf(hex + (i * 2), 3, "%02x", bytes[i]);
    }
    hex[len * 2] = '\0';
}
```
**Lines 76–88 — Binary bytes → hex string.**  
Each byte (0–255) becomes two hexadecimal characters. `%02x` formats the byte as exactly two lowercase hex digits, zero-padded if needed (e.g., byte `5` becomes `"05"`, byte `255` becomes `"ff"`). `hex + (i * 2)` advances the write position by 2 characters per iteration. The output string needs `len * 2 + 1` bytes (the `+1` is for the null terminator).

---

```c
static int hex_value(char c)
{
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}
```
**Lines 91–103 — Single hex character → integer value.**  
Converts one hex digit character to its numeric value: `'0'`→`0`, `'a'`→`10`, `'F'`→`15`. Returns `-1` for invalid characters, which `hex_to_bytes` uses to detect corrupt data.

---

```c
static int hex_to_bytes(const char *hex, unsigned char *bytes, size_t len)
{
    size_t i;
    if (strlen(hex) != len * 2) { return 0; }
    for (i = 0; i < len; i++) {
        int high = hex_value(hex[i * 2]);
        int low  = hex_value(hex[(i * 2) + 1]);
        if (high < 0 || low < 0) { return 0; }
        bytes[i] = (unsigned char)((high << 4) | low);
    }
    return 1;
}
```
**Lines 106–126 — Hex string → binary bytes.**  
The reverse of `bytes_to_hex`. Each pair of hex characters becomes one byte. `high << 4` shifts the upper nibble into position (e.g., `0x0A` becomes `0xA0`), then `| low` fills in the lower nibble. Returns `0` (failure) if the string length is wrong or any character is not a valid hex digit.

---

### 4.4 Password Hashing

```c
static void hash_password(const unsigned char salt[SALT_BYTES],
                          const char *password,
                          unsigned char output[HASH_BYTES])
{
    EVP_MD_CTX *ctx = EVP_MD_CTX_new();
    unsigned int output_len = 0;
```
**Lines 134–139 — Hash function setup.**  
`EVP_MD_CTX` is an OpenSSL "message digest context" — an opaque structure that holds the state of an in-progress hash computation. `EVP_MD_CTX_new()` allocates it on the heap. Using EVP (the high-level API) instead of `SHA256()` directly makes the code compatible with all OpenSSL versions including 3.x.

---

```c
    if (EVP_DigestInit_ex(ctx, EVP_sha256(), NULL) != 1 ||
        EVP_DigestUpdate(ctx, salt, SALT_BYTES) != 1 ||
        EVP_DigestUpdate(ctx, (const unsigned char *)password, strlen(password)) != 1 ||
        EVP_DigestFinal_ex(ctx, output, &output_len) != 1 ||
        output_len != HASH_BYTES) {
        memset(output, 0, HASH_BYTES);
    }
    EVP_MD_CTX_free(ctx);
```
**Lines 146–155 — Hash computation.**  
- `EVP_DigestInit_ex` — initialize with SHA-256 algorithm.
- First `EVP_DigestUpdate` with salt — feed 16 random bytes into the hash.
- Second `EVP_DigestUpdate` with password — feed the password bytes.
- `EVP_DigestFinal_ex` — finalize and write 32-byte result to `output`.
- If anything fails, the output is zeroed (a zeroed hash will never match a real stored hash, so authentication fails safely).
- `EVP_MD_CTX_free` — always free the context to prevent memory leaks.

The result is `SHA-256(salt || password)`. Prepending the salt means two users with `password = "pass123"` get completely different stored hashes, defeating precomputed hash (rainbow table) attacks.

---

```c
static int constant_time_equal(const unsigned char *a, const unsigned char *b, size_t len)
{
    unsigned char diff = 0;
    size_t i;
    for (i = 0; i < len; i++) {
        diff |= (unsigned char)(a[i] ^ b[i]);
    }
    return diff == 0;
}
```
**Lines 163–173 — Timing-safe comparison.**  
`XOR` of two equal bytes is `0`. `XOR` of two different bytes is non-zero. `diff |= ...` accumulates any differences with OR. After the loop, `diff == 0` means all 32 bytes matched. Critically, the loop **always runs all 32 iterations** regardless of where a mismatch occurs. A naive `memcmp` returns on the first mismatch, causing slightly shorter response times for "closer" password guesses — a timing side-channel. This function prevents that.

---

```c
static int derive_master_key(unsigned char key[AES_KEY_BYTES])
{
    const char *secret = getenv("SMBS_MASTER_KEY");
    if (secret == NULL || secret[0] == '\0') {
        fprintf(stderr, "SMBS_MASTER_KEY is not set.\n");
        return 0;
    }
    SHA256((const unsigned char *)secret, strlen(secret), key);
    return 1;
}
```
**Lines 181–192 — Derive AES key from environment variable.**  
`getenv("SMBS_MASTER_KEY")` reads the value of the environment variable. If it is not set or is empty, the server cannot encrypt/decrypt and refuses to start. `SHA256()` is used here (the older but simpler API) to convert a human-readable string of any length into exactly 32 bytes of key material. The key is never stored on disk or in the source code.

---

### 4.5 AES Encryption / Decryption

```c
static int encrypt_to_file(int account_id, double balance)
{
    unsigned char key[AES_KEY_BYTES];
    unsigned char iv[AES_IV_BYTES];
    unsigned char plaintext[128];
    unsigned char ciphertext[256];
    ...
    if (!derive_master_key(key) || !ensure_accounts_dir()) { return 0; }

    if (RAND_bytes(iv, sizeof(iv)) != 1) {
        fprintf(stderr, "RAND_bytes failed for AES IV.\n");
        return 0;
    }
```
**Lines 218–238 — Encryption setup.**  
- `derive_master_key(key)` — fills `key` with 32 bytes derived from `SMBS_MASTER_KEY`.
- `ensure_accounts_dir()` — creates the `accounts/` directory if it does not exist.
- `RAND_bytes(iv, sizeof(iv))` — fills `iv` with 16 **cryptographically secure** random bytes. This is critical: AES-CBC requires a unique IV for every encryption. Reusing an IV with the same key leaks information about whether two ciphertexts contain the same plaintext.

---

```c
    plain_len = snprintf((char *)plaintext, sizeof(plaintext), "%.2f\n", balance);
```
**Line 240 — Format the balance as text.**  
The balance is stored as human-readable text like `"1000.00\n"`, not as raw binary bytes. This makes it easier to debug (you could decrypt manually with OpenSSL CLI) and avoids floating-point encoding issues across platforms.

---

```c
    ctx = EVP_CIPHER_CTX_new();
    EVP_EncryptInit_ex(ctx, EVP_aes_256_cbc(), NULL, key, iv)
    EVP_EncryptUpdate(ctx, ciphertext, &out_len, plaintext, plain_len)
    EVP_EncryptFinal_ex(ctx, ciphertext + out_len, &final_len)
    EVP_CIPHER_CTX_free(ctx);
```
**Lines 246–258 — AES-256-CBC encryption.**  
- `EVP_EncryptInit_ex` — initialize with AES-256-CBC, the key, and the IV.
- `EVP_EncryptUpdate` — encrypt the plaintext. May produce ciphertext now, or buffer partial blocks.
- `EVP_EncryptFinal_ex` — flush any remaining buffered bytes and add PKCS#7 padding to make the last block a full 16 bytes.
- Total ciphertext length = `out_len + final_len`.

---

```c
    file = fopen(path, "wb");
    fwrite(iv, 1, sizeof(iv), file);
    fwrite(ciphertext, 1, (size_t)(out_len + final_len), file);
    fclose(file);
```
**Lines 261–273 — Write IV + ciphertext to disk.**  
The IV is written first, unencrypted. This is safe — the IV is not secret, it just needs to be unique. The decryption function reads the IV from the file to reconstruct the same AES state used during encryption.

---

```c
static int decrypt_from_file(int account_id, double *balance)
{
    ...
    fread(iv, 1, sizeof(iv), file);               // read the 16-byte IV
    cipher_len = fread(ciphertext, 1, ...);        // read the rest as ciphertext

    EVP_DecryptInit_ex(ctx, EVP_aes_256_cbc(), NULL, key, iv)
    EVP_DecryptUpdate(ctx, plaintext, &out_len, ciphertext, cipher_len)
    EVP_DecryptFinal_ex(ctx, plaintext + out_len, &final_len)

    plaintext[out_len + final_len] = '\0';
    *balance = strtod((const char *)plaintext, NULL);
```
**Lines 278–329 — Decryption.**  
Exact reverse of encryption. The `*balance = strtod(...)` call converts the decrypted text like `"1000.00\n"` back into a `double`. `strtod` is safer than `atof` because it also stops at non-numeric characters.

---

### 4.6 Reader/Writer Lock

```c
static void account_lock_init(account_lock_t *lock)
{
    pthread_mutex_init(&lock->mutex, NULL);
    pthread_cond_init(&lock->readers_ok, NULL);
    pthread_cond_init(&lock->writers_ok, NULL);
    lock->active_readers  = 0;
    lock->active_writer   = 0;
    lock->waiting_writers = 0;
}
```
**Lines 332–340 — Initialize one account lock.**  
`pthread_mutex_init` and `pthread_cond_init` initialize the mutex and condition variables with default attributes (`NULL`). The counters start at zero — no active readers, no writer, no waiting writers.

---

```c
static void read_lock(account_lock_t *lock)
{
    pthread_mutex_lock(&lock->mutex);
    while (lock->active_writer || lock->waiting_writers > 0) {
        pthread_cond_wait(&lock->readers_ok, &lock->mutex);
    }
    lock->active_readers++;
    pthread_mutex_unlock(&lock->mutex);
}
```
**Lines 348–356 — Acquire a read lock.**  
1. Lock the mutex — get exclusive access to the counters.
2. **While** a writer is active OR writers are waiting: call `pthread_cond_wait`. This atomically releases the mutex and puts the thread to sleep. When woken, it re-acquires the mutex and checks the condition again. The `while` loop (not `if`) is critical — a spurious wakeup or a condition that became false again requires re-checking.
3. Increment `active_readers` — declare that this thread is reading.
4. Release the mutex — allow other threads to check/modify counters.

The `waiting_writers > 0` condition is the **writer-preference** mechanism. Even if no writer is actively writing, if any writers are queued, new readers must wait.

---

```c
static void read_unlock(account_lock_t *lock)
{
    pthread_mutex_lock(&lock->mutex);
    lock->active_readers--;
    if (lock->active_readers == 0) {
        pthread_cond_signal(&lock->writers_ok);
    }
    pthread_mutex_unlock(&lock->mutex);
}
```
**Lines 359–367 — Release a read lock.**  
Decrement the reader count. If this was the **last** reader, signal a waiting writer. Only signal one writer (`pthread_cond_signal`, not `broadcast`) because only one writer should proceed at a time.

---

```c
static void write_lock(account_lock_t *lock)
{
    pthread_mutex_lock(&lock->mutex);
    lock->waiting_writers++;
    while (lock->active_writer || lock->active_readers > 0) {
        pthread_cond_wait(&lock->writers_ok, &lock->mutex);
    }
    lock->waiting_writers--;
    lock->active_writer = 1;
    pthread_mutex_unlock(&lock->mutex);
}
```
**Lines 375–385 — Acquire a write lock.**  
1. Lock mutex.
2. **Immediately** increment `waiting_writers` — this signals to any new readers that a writer wants in, so they should wait.
3. Wait until both `active_writer` is `0` AND `active_readers` is `0` (exclusive access).
4. Decrement `waiting_writers` (no longer just waiting — now active).
5. Set `active_writer = 1`.
6. Release mutex.

---

```c
static void write_unlock(account_lock_t *lock)
{
    pthread_mutex_lock(&lock->mutex);
    lock->active_writer = 0;
    if (lock->waiting_writers > 0) {
        pthread_cond_signal(&lock->writers_ok);
    } else {
        pthread_cond_broadcast(&lock->readers_ok);
    }
    pthread_mutex_unlock(&lock->mutex);
}
```
**Lines 388–398 — Release a write lock.**  
Clear `active_writer`. If more writers are waiting, signal one of them (`pthread_cond_signal`). If no writers are waiting, wake all sleeping readers with `pthread_cond_broadcast` — broadcast is used because multiple readers can all run simultaneously.

---

### 4.7 Authentication

```c
static int authenticate(const char *username, const char *password, int *account_id)
{
    FILE *file;
    char line[256];
    int authenticated = 0;

    pthread_mutex_lock(&g_auth_mutex);
    file = fopen(USERS_FILE, "r");
```
**Lines 439–449 — Open users.auth under mutex.**  
`g_auth_mutex` is locked before reading `users.auth`. This prevents a concurrent `--add-user` operation from writing to the file at the same time, which could cause `fgets` to read a partially written line.

---

```c
    while (fgets(line, sizeof(line), file) != NULL) {
        user_record_t user;
        unsigned char computed_hash[HASH_BYTES];

        if (!parse_user_line(line, &user)) { continue; }
        if (strncmp(user.username, username, MAX_USERNAME) != 0) { continue; }

        hash_password(user.salt, password, computed_hash);
        if (constant_time_equal(user.hash, computed_hash, HASH_BYTES)) {
            *account_id = user.account_id;
            authenticated = 1;
        }
        break;
    }
```
**Lines 452–470 — Scan and verify.**  
For each line: parse it into `user_record_t`, skip if the username does not match, then hash the provided password with the stored salt and compare. `break` after the first username match (usernames are unique) whether authentication succeeded or failed — this prevents iterating further and finding a second match.

---

### 4.8 Banking Operations

#### `process_balance` (line 496)

```c
read_lock(&g_account_locks[request->src_account]);
if (decrypt_from_file(request->src_account, &balance)) {
    response->success = 1;
    response->balance = balance;
    safe_message(response, "Balance check successful.");
} else {
    safe_message(response, "Could not read encrypted account file.");
}
read_unlock(&g_account_locks[request->src_account]);
```
A **read lock** allows multiple threads to check their balances at the same time. If the decrypt fails (file does not exist, wrong key, etc.), success stays `0`.

---

#### `process_deposit` (line 512)

```c
if (request->amount <= 0.0) { safe_message(...); return; }

write_lock(&g_account_locks[request->src_account]);
if (decrypt_from_file(..., &balance)) {
    balance += request->amount;
    if (encrypt_to_file(..., balance)) {
        response->success = 1;
        response->balance = balance;
        safe_message(response, "Deposit committed.");
    }
}
write_unlock(...);
```
Validates the amount first (before acquiring the lock — no point locking if the input is invalid). The write lock is held for the entire read-modify-write cycle so no other thread sees a stale intermediate value.

---

#### `process_withdraw` (line 543)

```c
write_lock(...);
if (decrypt_from_file(..., &balance)) {
    if (balance >= request->amount) {
        balance -= request->amount;
        encrypt_to_file(..., balance);
        response->success = 1;
    } else {
        safe_message(response, "Withdrawal denied: insufficient funds.");
    }
}
write_unlock(...);
```
The check `balance >= amount` and the subtraction both happen **inside the same write lock**. This is the **atomicity guarantee**: two simultaneous withdrawals cannot both pass the check and both subtract from the same balance. The second one will see the already-reduced balance when it gets the lock.

---

#### `process_transfer` (line 580) — The Most Complex Function

```c
if (!valid_account(request->dst_account)) { ... return; }
if (request->src_account == request->dst_account) { ... return; }
if (request->amount <= 0.0) { ... return; }

first  = request->src_account < request->dst_account
         ? request->src_account : request->dst_account;
second = request->src_account < request->dst_account
         ? request->dst_account : request->src_account;
```
**Lines 587–603 — Deadlock prevention: determine lock order.**  
Instead of always locking `src` then `dst`, we always lock the **smaller ID first**. Two transfers running in opposite directions (A→B and B→A) would otherwise deadlock: A→B locks A, waits for B; B→A locks B, waits for A. With ordering, both try to lock the smaller ID first — only one wins, the other waits, and the first completes.

---

```c
write_lock(&g_account_locks[first]);
write_lock(&g_account_locks[second]);

if (!decrypt_from_file(src, &source_balance) ||
    !decrypt_from_file(dst, &destination_balance)) {
    safe_message(response, "Transfer failed while decrypting.");
} else if (source_balance < request->amount) {
    safe_message(response, "Transfer denied: insufficient funds.");
} else {
    source_balance -= request->amount;
    destination_balance += request->amount;
    encrypt_to_file(src, source_balance);
    encrypt_to_file(dst, destination_balance);
    response->success = 1;
}

write_unlock(&g_account_locks[second]);
write_unlock(&g_account_locks[first]);
```
**Lines 606–631 — Atomic two-account update.**  
Both accounts are locked before either balance is read. The unlock order is the reverse of lock order (second unlocked first) — standard practice to avoid subtle priority inversion issues. If encryption of the first file succeeds but the second fails, both balances are in an inconsistent state — this is a known limitation (see Limitations section below).

---

### 4.9 Worker Thread

```c
static void *client_worker(void *arg)
{
    bank_request_t *request = (bank_request_t *)arg;
    bank_response_t response;
    int authenticated_account = -1;

    memset(&response, 0, sizeof(response));
```
**Lines 639–645 — Thread entry point.**  
`void *arg` is the POSIX thread function signature — takes a generic pointer and returns a generic pointer. We cast it back to `bank_request_t *`. `memset` zeros the response so unset fields are `0`/`""` rather than garbage.

---

```c
    if (!authenticate(request->username, request->password, &authenticated_account)) {
        safe_message(&response, "Authentication failed.");
        send_response(request->private_fifo, &response);
        free(request);
        return NULL;
    }
```
**Lines 648–653 — Authentication gate.**  
Every request, without exception, must pass authentication before any account is touched. If authentication fails, the response is sent immediately and the thread exits. `free(request)` is called here because this thread owns the heap-allocated request copy.

---

```c
    if (!valid_account(request->src_account) ||
        request->src_account != authenticated_account) {
        safe_message(&response, "Account access denied.");
        send_response(request->private_fifo, &response);
        free(request);
        return NULL;
    }
```
**Lines 659–664 — Authorization check.**  
Even after successful login, the server verifies the requested `src_account` matches the account belonging to the authenticated user. This prevents a logged-in user from sending a crafted request with a different account ID to access another user's money.

---

```c
    if (request->operation == OP_BALANCE)       { process_balance(request, &response); }
    else if (request->operation == OP_DEPOSIT)  { process_deposit(request, &response); }
    else if (request->operation == OP_WITHDRAW) { process_withdraw(request, &response); }
    else if (request->operation == OP_TRANSFER) { process_transfer(request, &response); }
    else { safe_message(&response, "Unknown operation."); }

    send_response(request->private_fifo, &response);
    free(request);
    return NULL;
```
**Lines 666–680 — Dispatch and respond.**  
Dispatch to the correct handler based on operation code. No matter what happens, `send_response` is always called exactly once, `free` always releases the heap copy, and `return NULL` satisfies the pthread function signature.

---

### 4.10 Setup Commands

```c
static int write_user_record(FILE *file, const char *username,
                              int account_id, const char *password,
                              double initial_balance)
{
    unsigned char salt[SALT_BYTES];
    unsigned char hash[HASH_BYTES];
    char salt_hex[(SALT_BYTES * 2) + 1];
    char hash_hex[(HASH_BYTES * 2) + 1];

    if (RAND_bytes(salt, sizeof(salt)) != 1) { return 0; }
    hash_password(salt, password, hash);
    bytes_to_hex(salt, sizeof(salt), salt_hex, sizeof(salt_hex));
    bytes_to_hex(hash, sizeof(hash), hash_hex, sizeof(hash_hex));

    fprintf(file, "%s:%d:%s:%s\n", username, account_id, salt_hex, hash_hex);
    return encrypt_to_file(account_id, initial_balance);
}
```
**Lines 689–710 — Create one user record.**  
1. Generate 16 random bytes as salt with `RAND_bytes` (cryptographically secure).
2. Hash `SHA-256(salt || password)`.
3. Convert both to hex strings.
4. Write `username:account_id:salt_hex:hash_hex` to `users.auth`.
5. Create the encrypted account file with the initial balance.

---

```c
static int user_or_account_exists(const char *username, int account_id)
{
    FILE *file = fopen(USERS_FILE, "r");
    while (fgets(line, sizeof(line), file) != NULL) {
        if (!parse_user_line(line, &user)) continue;
        if (strncmp(user.username, username, MAX_USERNAME) == 0 ||
            user.account_id == account_id) {
            fclose(file);
            return 1;
        }
    }
    fclose(file);
    return 0;
}
```
**Lines 713–738 — Duplicate check.**  
Scans `users.auth` before adding a new user. Rejects both duplicate usernames AND duplicate account IDs — both must be unique. This prevents two users sharing an account file.

---

```c
static int init_demo_data(void)
{
    file = fopen(USERS_FILE, "w");   // "w" mode: truncate/overwrite
    write_user_record(file, "alice", 1, "pass123", 1000.00);
    write_user_record(file, "bob",   2, "pass123", 1000.00);
    write_user_record(file, "carol", 3, "pass123", 1000.00);
    write_user_record(file, "dave",  4, "pass123", 1000.00);
    write_user_record(file, "erin",  5, "pass123", 1000.00);
    fclose(file);
}
```
**Lines 796–825 — Demo initialization.**  
Opens `users.auth` in `"w"` (write) mode, which **overwrites** any existing file. Creates 5 preset users. Notice: the same `write_user_record` function is used here and in `add_user`, ensuring consistent file format.

---

### 4.11 Signal Handler and Main Loop

```c
static void handle_signal(int signum)
{
    (void)signum;
    g_running = 0;
    unlink(PUBLIC_FIFO);
}
```
**Lines 828–833 — Graceful shutdown.**  
`(void)signum` silences the "unused parameter" compiler warning. Setting `g_running = 0` tells the main loop to exit. `unlink(PUBLIC_FIFO)` removes the FIFO file — this will cause the blocking `read()` in the main loop to fail, waking it from its wait and allowing the loop condition to be checked.

---

```c
public_fd = open(PUBLIC_FIFO, O_RDONLY | O_NONBLOCK);
...
keepalive_fd = open(PUBLIC_FIFO, O_WRONLY | O_NONBLOCK);
...
fcntl(public_fd, F_SETFL, fcntl(public_fd, F_GETFL) & ~O_NONBLOCK);
```
**Lines 876–898 — FIFO open strategy.**  
A FIFO's `open()` blocks until the other end is opened. To avoid deadlock during startup:
1. Open read end with `O_NONBLOCK` (returns immediately even without a writer).
2. Open write end as a "keepalive" descriptor — this satisfies the read-end's need for a writer.
3. Switch the read end back to blocking mode so the main loop `read()` blocks efficiently when no clients are sending.

Without the keepalive write descriptor, once all client writers close their end, `read()` would return `0` (EOF) on every call, spinning the CPU at 100% in a busy loop.

---

```c
while (g_running) {
    bank_request_t request;
    ssize_t received = read(public_fd, &request, sizeof(request));

    if (received == 0) { continue; }
    if (received == -1) {
        if (errno == EINTR) { continue; }
        perror("read public FIFO");
        break;
    }
    if (received != (ssize_t)sizeof(request)) {
        fprintf(stderr, "Ignored incomplete request.\n");
        continue;
    }

    bank_request_t *copy = malloc(sizeof(*copy));
    *copy = request;

    pthread_t thread;
    pthread_create(&thread, NULL, client_worker, copy);
    pthread_detach(thread);
}
```
**Lines 902–942 — Main accept loop.**  
- `read()` blocks until a client writes a full request.
- `received == 0` — the last writer closed (shouldn't happen with keepalive, but safe to handle).
- `errno == EINTR` — `read()` was interrupted by a signal (e.g., Ctrl+C). Loop back to check `g_running`.
- Size check — reject partial packets that would corrupt a worker.
- `malloc(sizeof(*copy))` — allocate a **private copy** of the request on the heap. The worker thread takes ownership of this pointer.
- `pthread_create` — spawn a new thread running `client_worker(copy)`. The second argument (NULL) uses default thread attributes.
- `pthread_detach` — tell the OS that this thread will clean up its own resources when it exits. The main loop does not need to call `pthread_join`.

---

```c
int main(int argc, char **argv)
{
    if (argc == 2 && strcmp(argv[1], "--init-demo") == 0) {
        return init_demo_data();
    }
    if (argc == 6 && strcmp(argv[1], "--add-user") == 0) {
        return add_user(argv[2], atoi(argv[3]), strtod(argv[4], NULL), argv[5]);
    }
    if (argc != 1) {
        fprintf(stderr, "Usage: ...\n");
        return 1;
    }
    return start_server();
}
```
**Lines 950–972 — Main entry point.**  
A simple command-line dispatcher. `argc` is the argument count, `argv` is the argument array. `argc == 1` means no arguments (normal server mode). The exact argument count check (`argc == 6`) prevents partial `--add-user` calls from crashing with a missing `argv[5]`.

---

## Project Limitations

These are real weaknesses in the current design that you should be able to discuss:

### 1. Password Sent in Plaintext
The client sends `username` and `password` as plain text fields in every `bank_request_t`. Since FIFOs are kernel pipes (not network sockets), this is only safe on a single machine. If this were adapted to network use, anyone on the network could intercept credentials. A real system would use TLS or transmit only a challenge-response token.

### 2. Password Stored in Client Memory
The password string lives in a stack variable (`char password[MAX_PASSWORD]`) for the entire client session. A memory dump of the running client process would reveal the plaintext password. A hardened implementation would overwrite the variable with `memset` immediately after building the request.

### 3. Non-Atomic Two-File Transfer
In `process_transfer`, the server writes the source account file first, then the destination account file. If the server crashes between these two writes, the source has lost money but the destination has not gained it — the money is "lost." A production system would use a **write-ahead log** or a **transaction journal** to ensure both writes either happen together or neither does (ACID atomicity).

### 4. No Account Balance Integrity Check
The encrypted account file contains only the balance value. There is no checksum, MAC (Message Authentication Code), or digital signature. A user who has physical access to the `accounts/` directory could replace an account file with a different one (from a backup when the balance was higher). AES-CBC does not provide integrity — that requires **AES-GCM** or **HMAC**.

### 5. Fixed Packet Size Has No Overflow Detection
The request and response are sent as raw binary structs. If the client and server are compiled on machines with different `int` sizes or different struct alignment rules, the communication breaks silently. A robust protocol would use a serialization format (like Protocol Buffers or JSON) with explicit field sizes.

### 6. No Maximum Thread Limit
The server spawns one thread per request with no upper bound. Under a flood of connections (intentional DoS or just many simultaneous clients), the server could exhaust OS thread limits or memory. A production server uses a **thread pool** with a fixed maximum.

### 7. Mutex on users.auth Is Too Coarse
`g_auth_mutex` serializes all authentication. Under high load with many users logging in simultaneously, this becomes a bottleneck. A finer approach would use per-user locking or an in-memory user table that only needs the file mutex during initial load.

### 8. Account IDs Are User-Supplied and Unverified Beyond Range
The client sends `src_account` in the request. The server checks `src_account == authenticated_account`, but `dst_account` is only validated as `valid_account(id)` — it checks range (1–99) but not whether that account actually exists on disk. A transfer to a non-existent account will fail at `decrypt_from_file` but the error message is generic.

### 9. No Session Token / Replay Attack Possible
Authentication is done on every single request using the full username and password. There is no session token or nonce. A replay attack is possible in theory: an attacker who captures the raw bytes of a `bank_request_t` from the FIFO could resend them later to repeat the same transaction. FIFOs are local kernel objects (not network), so this is a low practical risk, but a real system would use challenge-response authentication or session tokens.

### 10. `SMBS_MASTER_KEY` in Shell History
Setting the key with `export SMBS_MASTER_KEY="secret"` logs it to the shell's command history (`~/.bash_history`). A production deployment would read the key from a secrets manager or a file with restricted permissions, never from a command-line argument or exported environment variable.

---

## Defense Questions & Answers

### Section A — IPC and FIFOs

**Q1. What is a FIFO and how is it different from a regular file?**  
A FIFO (First-In, First-Out), also called a named pipe, is a special file that acts as a communication channel between processes. Unlike a regular file, data written to a FIFO is not stored on disk — it lives in the kernel's memory buffer and is consumed by the reader. If no reader is open, a writer blocks. If no writer is open, a reader gets EOF. In our project, `/tmp/smbs_public_fifo` is the FIFO all clients write to, and the server reads from.

---

**Q2. Why does the client use a private FIFO for responses instead of sharing one FIFO for all replies?**  
If all clients used the same reply FIFO, responses from different worker threads would be mixed together. Client A could read a response meant for Client B. By using a per-PID private FIFO (`/tmp/smbs_client_<PID>`), each client gets its own isolated channel. The server knows where to send each response because the client includes its private FIFO path in every request.

---

**Q3. Why does the server open the public FIFO twice — once for reading and once for writing?**  
A FIFO returns EOF to the reader when no writer has it open. Without the second (write) open — called the "keepalive" descriptor — the server would get EOF every time the last client closes its connection, causing `read()` to return `0` in a tight infinite loop, burning 100% CPU. Keeping one write descriptor open prevents EOF and allows the server to sleep efficiently between requests.

---

**Q4. The client opens the public FIFO with `O_WRONLY`. What happens if the server is not running?**  
`open()` on a FIFO in write-only mode blocks until a reader opens the other end. If the server is not running, the client's `open()` call blocks forever, appearing to hang. We handle this with `perror` after a failed `open()` with an informative message, though in this implementation there is no timeout — a more robust client would use `O_NONBLOCK` and retry with a timeout.

---

### Section B — Multi-threading

**Q5. Why does the server create a new thread for each client request instead of handling requests one at a time?**  
Handling one request at a time means Client B waits until Client A's request is fully processed. With threads, the server can decrypt and process multiple requests simultaneously on multi-core hardware, dramatically improving throughput. This is a direct demonstration of the **concurrency** OS concept.

---

**Q6. Why is the request struct copied to the heap before passing it to the worker thread?**  
The main loop reads the request into a local stack variable. If we passed a pointer to that stack variable, the main loop might overwrite it with the next incoming request while the worker thread is still reading it — a classic data race. By copying to `malloc`ed heap memory and giving ownership to the worker, both can run without interfering.

---

**Q7. Why are the worker threads detached instead of joined?**  
`pthread_join` blocks the calling thread until the target thread finishes. If the main loop joined every worker, it could not accept new requests while waiting — back to sequential behavior. `pthread_detach` tells the OS to automatically reclaim thread resources when the thread exits, so the main loop never blocks.

---

**Q8. What is a race condition? Can you give an example of one that this project prevents?**  
A race condition is when the result of a computation depends on the unpredictable timing of multiple concurrent threads. Example: without locks, two threads could simultaneously read balance = $1000, both pass the `balance >= 500` check, and both subtract $500 — resulting in balance = $500 instead of the correct $0 (double spend). Our write lock prevents this: only one thread can hold the write lock at a time, so the second withdrawal sees the updated balance.

---

### Section C — Synchronization

**Q9. What is a mutex and how is it used in this project?**  
A mutex (mutual exclusion lock) is a synchronization primitive that allows only one thread to hold it at a time. In our project, `g_auth_mutex` protects the `users.auth` file from concurrent reads and writes. Any thread that wants to read or write the auth file first calls `pthread_mutex_lock` — if another thread holds it, the caller blocks until it is released.

---

**Q10. What is a condition variable and why is it needed alongside a mutex?**  
A condition variable allows a thread to atomically release a mutex and sleep, then re-acquire the mutex when woken. It is needed for scenarios like "wait until `active_writer == 0`" — a mutex alone can only block all access, but a condition variable lets a thread say "wait for a specific state change." In `read_lock`, we use `pthread_cond_wait` to sleep while a writer is active and wake up when the writer releases the lock.

---

**Q11. What is writer-preference in a reader/writer lock, and why did we choose it?**  
In a standard reader/writer lock, readers can keep arriving and indefinitely block writers. Writer-preference adds the rule: if any writer is waiting, new readers must wait too. We chose this because banking operations (deposits, withdrawals, transfers) are writes and must not be starved by a flood of balance-check reads. Without it, a busy system could delay a deposit indefinitely.

---

**Q12. Why does `read_lock` use a `while` loop instead of `if` to check the condition?**  
`pthread_cond_wait` can return spuriously — woken by the OS for reasons unrelated to the condition being signaled. If we used `if`, the thread would proceed even if the condition (no active writer) is still false. The `while` loop re-checks the condition after every wakeup, ensuring the thread only proceeds when the condition is genuinely true.

---

**Q13. What is `pthread_cond_broadcast` and when is it used over `pthread_cond_signal`?**  
`pthread_cond_signal` wakes one waiting thread. `pthread_cond_broadcast` wakes all waiting threads. In `write_unlock`, when no more writers are waiting, we use `broadcast` to wake all sleeping readers simultaneously, because multiple readers can all run at the same time — waking them one by one would be unnecessarily slow.

---

### Section D — Deadlock

**Q14. What is deadlock and what are its four conditions?**  
Deadlock is when two or more threads are permanently blocked waiting for each other. The four necessary conditions (Coffman conditions) are:
1. **Mutual exclusion** — resources cannot be shared (a lock is held by one thread at a time).
2. **Hold and wait** — a thread holds a resource and waits for another.
3. **No preemption** — a thread's held resource cannot be forcibly taken.
4. **Circular wait** — Thread A waits for Thread B which waits for Thread A.

---

**Q15. How does `process_transfer` prevent deadlock?**  
By always locking the account with the smaller ID first, regardless of transfer direction. If Account 1 and Account 2 are involved:
- Transfer 1→2 locks Account 1 then Account 2.
- Transfer 2→1 also locks Account 1 then Account 2.

Both try to acquire Account 1 first. One wins and proceeds. The other waits. The first finishes and releases both locks. The second then acquires them. Circular wait is eliminated.

---

**Q16. What would happen without the resource ordering in transfer?**  
Consider Thread A (transfer 1→2) acquires Lock 1, then Thread B (transfer 2→1) acquires Lock 2. Now A waits for Lock 2 (held by B) and B waits for Lock 1 (held by A). Neither can proceed — classic deadlock. The server would hang indefinitely for those two clients.

---

### Section E — Security

**Q17. What is a salt in password hashing and why is it important?**  
A salt is a random value unique to each user, concatenated with the password before hashing. Without salt, if two users have the same password, their stored hashes are identical — an attacker can find all matching users at once. Also, precomputed rainbow tables work on known hash values. Salt forces the attacker to compute new hashes for each unique salt, making precomputed attacks impractical.

---

**Q18. Why is SHA-256 alone not enough for production password storage?**  
SHA-256 is very fast — a GPU can compute billions of hashes per second. An attacker with the `users.auth` file could brute-force weak passwords rapidly. Production systems use **slow hash functions** like bcrypt, scrypt, or Argon2 that are intentionally expensive to compute, making brute-force attacks orders of magnitude slower. Our project uses SHA-256 because it demonstrates the hashing concept clearly for coursework purposes.

---

**Q19. Why does AES-CBC need an IV, and why must it be unique per encryption?**  
AES-CBC (Cipher Block Chaining) XORs each plaintext block with the previous ciphertext block before encrypting. The IV is the "previous block" for the first block. If the same IV is used twice with the same key, an attacker who knows one plaintext can recover information about the other. A unique random IV per encryption ensures that encrypting the same balance twice produces different ciphertext, preventing the attacker from detecting unchanged balances.

---

**Q20. What is a timing attack and how does `constant_time_equal` defend against it?**  
A timing attack exploits the fact that a naive comparison returns faster when it finds a mismatch earlier. By measuring how long authentication takes, an attacker could deduce how many bytes of the hash matched — progressively narrowing down the correct hash. `constant_time_equal` always XORs and ORs all 32 bytes, taking the same time regardless of where a mismatch is. This removes the timing signal.

---

**Q21. Why is the AES key derived from an environment variable rather than hard-coded in the source?**  
Hard-coded secrets become part of the compiled binary and are visible to anyone who decompiles it. They also end up in version control (Git), which may be public. An environment variable is set at runtime, is process-local, and is not stored in the source code or binary. It can be changed without recompiling and rotated by simply re-exporting a new value.

---

**Q22. Why is the IV stored in the account file alongside the ciphertext?**  
The IV is not secret — it just needs to be unique per encryption. Storing it with the file means the server does not need to track IVs separately. When decrypting, the server reads the first 16 bytes as the IV and the rest as ciphertext. This is standard practice in symmetric encryption file formats.

---

### Section F — General OS Concepts

**Q23. What is Inter-Process Communication (IPC) and what method does this project use?**  
IPC refers to mechanisms that allow processes to exchange data. Our project uses **named pipes (FIFOs)**, which are special files in the filesystem that act as unidirectional communication channels. Client writes to the public FIFO; server reads from it. Server writes to the private FIFO; client reads from it. Other IPC methods include shared memory, message queues, sockets, and signals.

---

**Q24. What is the difference between a process and a thread?**  
A **process** is an independent program instance with its own memory space, file descriptors, and PID. A **thread** is a unit of execution within a process — multiple threads share the same memory, open files, and global variables. In this project, the client and server are separate processes. Within the server, each client request is handled by a separate thread that shares the global `g_account_locks` array and `g_auth_mutex`.

---

**Q25. What does `pthread_detach` do and what problem does it solve?**  
`pthread_detach` marks a thread so the OS automatically reclaims its resources (stack memory, thread descriptor) when it finishes. Without it, those resources leak until `pthread_join` is called. Since our worker threads finish independently and the main loop never calls `pthread_join`, detaching prevents memory leaks that would grow with every handled request.

---

**Q26. What is a signal in UNIX and how does the server use it?**  
A signal is an asynchronous notification sent to a process by the OS or another process. Common signals: `SIGINT` (Ctrl+C), `SIGTERM` (graceful shutdown request), `SIGPIPE` (broken pipe). Our server registers `handle_signal` for both `SIGINT` and `SIGTERM`. When received, `handle_signal` sets `g_running = 0` and unlinks the public FIFO, causing the main loop to exit cleanly and remove the FIFO file.

---

**Q27. What does `mkfifo` do and what arguments does it take?**  
`mkfifo(path, mode)` creates a new named pipe at `path` with file permissions `mode`. The mode `0666` means all users can read and write (subject to umask). The mode `0600` (used for private FIFOs) means only the file owner can read and write, preventing other users from reading the server's responses.

---

**Q28. What is the `O_NONBLOCK` flag and when does the server use it?**  
`O_NONBLOCK` makes file operations return immediately rather than blocking. Normally, `open()` on a FIFO blocks until both ends are open. The server uses `O_NONBLOCK` during startup to open both ends of the public FIFO without deadlocking (each `open` would otherwise wait for the other). After both ends are open, it switches back to blocking mode with `fcntl` so `read()` sleeps efficiently.

---

**Q29. What is `atexit` and why is it used in the client?**  
`atexit(function)` registers a function to be called automatically when the program exits via `exit()` or returning from `main()`. The client uses it to register `cleanup()`, which removes the private FIFO. Without this, if the client crashes or is killed by a signal, the FIFO file would remain in `/tmp`. The next run would fail at `mkfifo` with "file already exists" unless the leftover file is manually removed.

---

**Q30. If you had to improve this project for real-world use, what would be the most important change?**  
The most critical improvement would be replacing plaintext password transmission with a challenge-response protocol or TLS-encrypted channel, because credentials are currently sent in every request as readable text. The second most important would be using a crash-safe transaction log for transfers, because a server crash between writing the source and destination files would result in permanent money loss with no recovery mechanism.

---

*End of LINE_BY_LINE.md*
