# SMBS Code Walkthrough

A file-by-file, function-by-function guide to the Secure Multi-threaded Banking System.  
Read this alongside the source code.

---

## Table of Contents

1. [bank_common.h — The Shared Protocol](#1-bank_commonh--the-shared-protocol)
2. [bank_server.c — The Server](#2-bank_serverc--the-server)
   - [Security Layer: Passwords](#21-security-layer-passwords)
   - [Security Layer: Account Encryption](#22-security-layer-account-encryption)
   - [Synchronization: Reader/Writer Locks](#23-synchronization-readerwriter-locks)
   - [Banking Operations](#24-banking-operations)
   - [Authentication](#25-authentication)
   - [Worker Thread](#26-worker-thread)
   - [Setup Commands](#27-setup-commands)
   - [Main Server Loop](#28-main-server-loop)
3. [bank_client.c — The Client](#3-bank_clientc--the-client)
4. [Makefile](#4-makefile)
5. [End-to-End Flow Diagram](#5-end-to-end-flow-diagram)
6. [OS Concepts Map](#6-os-concepts-map)

---

## 1. `bank_common.h` — The Shared Protocol

Both `bank_server.c` and `bank_client.c` include this single header. It is the **contract** between the two programs: if either side changes a struct without updating this file, their messages become incompatible.

### Constants

```c
#define PUBLIC_FIFO   "/tmp/smbs_public_fifo"  // one shared pipe for all clients
#define MAX_USERNAME  32
#define MAX_PASSWORD  64
#define MAX_FIFO_PATH 128
#define MAX_MESSAGE   256
#define MAX_ACCOUNTS  100
```

`PUBLIC_FIFO` is the only address the client needs to know to reach the server. The rest are buffer size guards that prevent stack overflows if a user types a very long string.

### Operation Codes

```c
typedef enum {
    OP_BALANCE  = 1,
    OP_DEPOSIT  = 2,
    OP_WITHDRAW = 3,
    OP_TRANSFER = 4,
    OP_QUIT     = 5
} operation_t;
```

The client puts one of these integers into `bank_request_t.operation`. The server reads it and dispatches to the right handler. Using an enum instead of raw integers prevents accidental collisions.

### Request and Response Structs

```c
typedef struct {
    char   username[MAX_USERNAME];
    char   password[MAX_PASSWORD];
    char   private_fifo[MAX_FIFO_PATH];  // where to send the reply
    int    operation;
    int    src_account;
    int    dst_account;                  // only used for transfers
    double amount;                       // only used for deposits/withdrawals/transfers
} bank_request_t;

typedef struct {
    int    success;      // 1 = operation succeeded, 0 = error or denial
    double balance;      // current balance after the operation
    char   message[MAX_MESSAGE];
} bank_response_t;
```

These are written and read as **raw binary blobs** through the FIFOs using `write()` and `read()`. Because both programs are compiled from the same header, the memory layout is identical on both ends.

---

## 2. `bank_server.c` — The Server

The server is split into logical layers. Each layer is independent and testable on its own.

### 2.1 Security Layer: Passwords

#### `hash_password` (line 134)

```c
static void hash_password(const unsigned char salt[SALT_BYTES],
                          const char *password,
                          unsigned char output[HASH_BYTES])
```

Computes `SHA-256(salt || password)` using OpenSSL's EVP API.

**Why EVP instead of the older `SHA256()` function?**  
EVP is OpenSSL's recommended abstraction layer. It works correctly across all OpenSSL versions including OpenSSL 3.x, which deprecated the legacy `SHA256()` shortcut.

**Steps:**
1. `EVP_DigestInit_ex` — choose the SHA-256 algorithm
2. `EVP_DigestUpdate` with `salt` — feed 16 random bytes
3. `EVP_DigestUpdate` with `password` — feed the password string
4. `EVP_DigestFinal_ex` — produce the 32-byte hash

The salt is prepended so two users with the same password produce different hashes. Without salt, an attacker with a stolen `users.auth` file could use pre-computed rainbow tables.

---

#### `constant_time_equal` (line 163)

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

A **timing-safe** byte comparison. A normal `memcmp` returns as soon as it finds a mismatch. An attacker who can measure response time very precisely could exploit that: shorter response = more bytes matched = closer guess. This loop always processes all 32 bytes regardless of where the first difference is.

---

#### `bytes_to_hex` / `hex_to_bytes` (lines 76–126)

Utility functions to convert binary salt and hash bytes into printable hex strings for storage in `users.auth`, and back again when loading them. Each byte becomes two hex characters, so 16 salt bytes → 32 hex characters.

---

### 2.2 Security Layer: Account Encryption

#### `derive_master_key` (line 181)

```c
static int derive_master_key(unsigned char key[AES_KEY_BYTES])
{
    const char *secret = getenv("SMBS_MASTER_KEY");
    SHA256((const unsigned char *)secret, strlen(secret), key);
    return 1;
}
```

Turns the human-readable `SMBS_MASTER_KEY` environment variable into exactly 32 bytes (256 bits) of key material by running it through SHA-256. The key is never hard-coded in the source or stored on disk.

---

#### `encrypt_to_file` (line 218)

```c
static int encrypt_to_file(int account_id, double balance)
```

**File format written:**
```
[ 16 bytes: random AES IV ][ N bytes: AES-256-CBC ciphertext ]
```

**Steps:**
1. Derive the master key from the environment variable
2. Generate a fresh random 16-byte IV using `RAND_bytes`
3. Format the balance as a decimal string (e.g., `"1000.00\n"`)
4. Encrypt the string with `EVP_EncryptInit_ex → EVP_EncryptUpdate → EVP_EncryptFinal_ex`
5. Write IV first, then ciphertext, to the account file

A new IV every write means the stored bytes change even if the balance did not. This prevents an attacker from noticing "account_1.dat didn't change, so no money moved."

---

#### `decrypt_from_file` (line 278)

The exact reverse of `encrypt_to_file`:
1. Read 16-byte IV from the file
2. Read the rest as ciphertext
3. Decrypt with the master key + that IV
4. Parse the decimal string back into a `double`

---

### 2.3 Synchronization: Reader/Writer Locks

The standard POSIX `pthread_rwlock_t` exists, but this project implements a **writer-preference** variant from scratch to demonstrate the underlying mechanism.

#### The Lock Structure (line 45)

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

There is one of these for every possible account ID (array of 100). Only the entries for accounts that actually exist get used.

#### Why writer preference?

Without it, a steady stream of balance checks (readers) could lock out deposits and withdrawals (writers) indefinitely — **reader starvation**. The `waiting_writers` counter fixes this: new readers must wait if any writer is queued, so a writer will eventually get its turn.

---

#### `read_lock` / `read_unlock` (lines 348–367)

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

A reader waits if:
- A writer is currently active (`active_writer == 1`), **or**
- Writers are queued (`waiting_writers > 0`) — this is the writer-preference part

On unlock, the last reader signals `writers_ok` to wake a waiting writer.

---

#### `write_lock` / `write_unlock` (lines 375–398)

```c
static void write_lock(account_lock_t *lock)
{
    pthread_mutex_lock(&lock->mutex);
    lock->waiting_writers++;                         // announce intent
    while (lock->active_writer || lock->active_readers > 0) {
        pthread_cond_wait(&lock->writers_ok, &lock->mutex);
    }
    lock->waiting_writers--;
    lock->active_writer = 1;
    pthread_mutex_unlock(&lock->mutex);
}
```

A writer needs **exclusive** access. It increments `waiting_writers` immediately so new readers start queuing up, then waits until both `active_writer` and `active_readers` are zero.

On unlock: if more writers are waiting, signal the next writer; otherwise broadcast to all readers (`pthread_cond_broadcast`).

---

### 2.4 Banking Operations

Each operation follows the same pattern: acquire the right lock, read the encrypted balance, check validity, modify, write the encrypted balance, release the lock.

#### `process_balance` (line 496)

```c
read_lock(&g_account_locks[request->src_account]);
decrypt_from_file(request->src_account, &balance);
// ... fill response ...
read_unlock(&g_account_locks[request->src_account]);
```

Uses a **read lock** — multiple clients can check their balances at the same time without blocking each other.

---

#### `process_deposit` (line 512)

```c
write_lock(&g_account_locks[request->src_account]);
decrypt_from_file(...);
balance += request->amount;
encrypt_to_file(...);
write_unlock(...);
```

Uses a **write lock** — exclusive access so no other thread can read a stale balance while this deposit is in progress.

---

#### `process_withdraw` (line 543)

Same as deposit, but checks `balance >= request->amount` before subtracting. The check and the subtraction happen inside the **same write lock**, so two simultaneous withdrawals cannot both pass the check and overdraw the account. This is the classic "test-and-act atomically" pattern.

---

#### `process_transfer` (line 580) — Deadlock Prevention

```c
// Always lock the smaller account ID first
first  = src < dst ? src : dst;
second = src < dst ? dst : src;

write_lock(&g_account_locks[first]);
write_lock(&g_account_locks[second]);
// ... decrypt, check, modify, encrypt both accounts ...
write_unlock(&g_account_locks[second]);
write_unlock(&g_account_locks[first]);
```

**Why this prevents deadlock:**

Consider two simultaneous transfers:
- Thread A: transfer from account 1 to account 2
- Thread B: transfer from account 2 to account 1

Without ordering, A might lock account 1 while B locks account 2, and then both wait for the other — circular wait — **deadlock**.

With ordering: both threads try to lock account 1 first (the lower ID). One wins, proceeds, and finishes. The other waits. No circular wait can form.

This is the **resource ordering** (also called **lock ordering**) technique for deadlock prevention.

---

### 2.5 Authentication

#### `authenticate` (line 439)

```c
static int authenticate(const char *username, const char *password, int *account_id)
```

1. Acquires `g_auth_mutex` to prevent concurrent reads/writes of `users.auth`
2. Opens `users.auth` and scans line by line
3. For each line, calls `parse_user_line` to extract username, account ID, salt, and hash
4. On username match: recomputes `SHA-256(stored_salt || provided_password)` and compares to the stored hash using `constant_time_equal`
5. On success: fills `*account_id` and returns 1

---

### 2.6 Worker Thread

#### `client_worker` (line 639)

```c
static void *client_worker(void *arg)
{
    bank_request_t *request = (bank_request_t *)arg;
    // ...
    if (!authenticate(...)) { send_response(...); free(request); return NULL; }
    if (!valid_account(...) || src != authenticated_account) { /* deny */ }
    // dispatch to process_balance / process_deposit / etc.
    send_response(request->private_fifo, &response);
    free(request);
    return NULL;
}
```

This function runs in its own thread. Important design decisions:

- **`arg` is a heap-allocated copy** of the request. The main loop allocates with `malloc`, and the worker frees it with `free`. This prevents the main loop from overwriting the request while the worker is still processing it.
- **The thread is detached** (`pthread_detach`). It cleans up its own resources when it finishes, so the main loop does not need to call `pthread_join`.
- **Authorization check after authentication**: even if login succeeds, the server verifies that `request->src_account == authenticated_account`. This prevents a logged-in user from accessing another user's account by simply sending a different account ID.

---

### 2.7 Setup Commands

#### `init_demo_data` (line 796)

Called with `./bank_server --init-demo`. Writes a fresh `users.auth` with five preset users and creates an encrypted account file for each using `write_user_record`.

#### `add_user` (line 746)

Called with `./bank_server --add-user <username> <account_id> <balance> <password>`.  
Validates inputs, checks for duplicate username/account ID in the existing `users.auth`, then appends one new line and creates the account file.

#### `write_user_record` (line 689)

Shared by both setup commands. Generates a random salt, hashes the password, formats the hex strings, writes the `users.auth` line, and calls `encrypt_to_file` to create the account's encrypted balance file.

---

### 2.8 Main Server Loop

#### `start_server` (line 851)

```
1. Validate SMBS_MASTER_KEY is set
2. Initialize all 100 account locks
3. Register SIGINT/SIGTERM handlers for clean shutdown
4. Create /tmp/smbs_public_fifo with mkfifo
5. Open public FIFO O_RDONLY (for reading requests)
6. Open public FIFO O_WRONLY as keepalive (prevents spurious EOF)
7. Switch read descriptor to blocking mode
8. Loop:
   a. read() one bank_request_t from the public FIFO
   b. malloc a copy
   c. pthread_create → client_worker
   d. pthread_detach
```

**The keepalive descriptor (line 883):**  
A FIFO returns EOF from `read()` when the last writer closes it. If the server only opens the read end, the first client to finish would cause `read()` to return 0 forever. Holding an open write descriptor on the same FIFO prevents that. The server keeps this descriptor open but never writes to it.

**Signal handling (line 828):**  
`handle_signal` sets `g_running = 0` and calls `unlink(PUBLIC_FIFO)`. The unlink causes `read()` on the FIFO to fail with `EBADF` or return 0, which breaks the main loop. The server then closes both descriptors and exits cleanly.

---

## 3. `bank_client.c` — The Client

The client is intentionally simple — all sensitive logic lives in the server.

### Startup (line 131)

```c
snprintf(g_private_fifo, ..., "/tmp/smbs_client_%ld", (long)getpid());
mkfifo(g_private_fifo, 0600);
atexit(cleanup);
signal(SIGPIPE, SIG_IGN);
```

- The private FIFO name includes the process ID, so two simultaneous clients get different names.
- `atexit(cleanup)` ensures the FIFO is removed even if the client crashes or is killed.
- `SIGPIPE` is ignored: if the server closes the FIFO unexpectedly, `write()` returns an error instead of killing the process.

### Login (line 157)

```c
read_line("Username: ", username, sizeof(username));
read_line("Password: ", password, sizeof(password));
```

Both are read once and reused for every subsequent request in the session. The password is sent in plaintext over the FIFO — in production this would be over a TLS connection, but here the FIFO is a local kernel pipe.

### Menu Loop (line 160)

Each iteration:
1. `memset(&request, 0, sizeof(request))` — clears any leftover fields from the previous operation
2. Fills in username, password, private FIFO path, operation, and any needed fields
3. Calls `send_request`

### `send_request` (line 84)

```c
int public_fd = open(PUBLIC_FIFO, O_WRONLY);
write(public_fd, request, sizeof(*request));   // send
close(public_fd);

int private_fd = open(request->private_fifo, O_RDONLY);
read(private_fd, response, sizeof(*response)); // wait for reply
close(private_fd);
```

The client:
1. Opens the public FIFO in write-only mode and sends the entire request as one `write()` call
2. Immediately opens its own private FIFO in read-only mode and **blocks** until the server responds
3. Prints the server's message and, if successful, the new balance

---

## 4. Makefile

```makefile
CC      = gcc
CFLAGS  = -Wall -Wextra -Wpedantic -std=c11 -D_POSIX_C_SOURCE=200809L -g
LDLIBS  = -lssl -lcrypto -lpthread

bank_server: bank_server.c bank_common.h
    $(CC) $(CFLAGS) bank_server.c -o bank_server $(LDLIBS)

bank_client: bank_client.c bank_common.h
    $(CC) $(CFLAGS) bank_client.c -o bank_client
```

Key flags:
- `-std=c11` — use the C11 standard
- `-D_POSIX_C_SOURCE=200809L` — expose POSIX.1-2008 APIs (FIFOs, `getenv`, etc.)
- `-lssl -lcrypto` — OpenSSL libraries linked to the **server only** (client has no crypto)
- `-lpthread` — POSIX threads library

---

## 5. End-to-End Flow Diagram

```
CLIENT                             FIFO                      SERVER
──────                             ────                      ──────

main()
  mkfifo("/tmp/smbs_client_PID")
  read_line("Username:")
  read_line("Password:")

  [menu: user picks Deposit]
  fill bank_request_t
  send_request():
    open(PUBLIC_FIFO, O_WRONLY) ─────────────────────────► main loop
    write(request)                                          read(request)
    close()                                                 malloc(copy)
                                                            pthread_create(client_worker)
                                                            pthread_detach()

                                                            client_worker(copy):
                                                              authenticate()
                                                              write_lock(account)
                                                              decrypt_from_file()
                                                              balance += amount
                                                              encrypt_to_file()
                                                              write_unlock(account)
                                                              send_response():
    open(private_fifo, O_RDONLY) ◄───────────────────────── open(private_fifo, O_WRONLY)
    read(response)                                           write(response)
    close()                                                  close()
                                                             free(copy)
                                                             return NULL  [thread exits]

  printf(response.message)
  printf("Balance: %.2f")
```

---

## 6. OS Concepts Map

| Concept | File | Function(s) | Line(s) |
|---|---|---|---|
| Named pipe creation | server | `start_server` | 866 |
| Named pipe creation | client | `main` | 144 |
| FIFO read (blocking) | server | `start_server` | 904 |
| FIFO write | client | `send_request` | 92 |
| Thread creation | server | `start_server` | 935 |
| Thread detach | server | `start_server` | 941 |
| Mutex lock/unlock | server | `authenticate` | 445, 473 |
| Condition variable wait | server | `read_lock`, `write_lock` | 351, 379 |
| Condition variable signal | server | `read_unlock`, `write_unlock` | 363, 393 |
| Condition variable broadcast | server | `write_unlock` | 395 |
| Deadlock prevention (ordering) | server | `process_transfer` | 602–607 |
| Signal handling | server | `handle_signal`, `start_server` | 828, 861 |
| SHA-256 hashing | server | `hash_password` | 134 |
| AES-256-CBC encryption | server | `encrypt_to_file` | 218 |
| AES-256-CBC decryption | server | `decrypt_from_file` | 278 |
| Salted password storage | server | `write_user_record` | 689 |
| Constant-time comparison | server | `constant_time_equal` | 163 |
