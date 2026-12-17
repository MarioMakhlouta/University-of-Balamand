# Secure Multi-threaded Banking System (SMBS)

**Course:** CSIS 221 – Operating Systems  
**Language:** C (C11) &nbsp;|&nbsp; **Platform:** Linux / WSL (POSIX required)

---

## What Is This?

SMBS is a client-server banking application built to demonstrate key Operating Systems concepts in a real, working program. Each concept maps directly to code you can read and test:

| OS Concept | Implementation |
|---|---|
| Inter-Process Communication (IPC) | POSIX named pipes — FIFOs |
| Multi-threading | `pthread_create` / `pthread_detach` — one thread per request |
| Synchronization | Custom reader/writer locks (mutex + condition variables) |
| Deadlock Prevention | Resource ordering: always lock the lower account ID first |
| Security | SHA-256 salted password hashing + AES-256-CBC encrypted account files |

---

## Project Files

```
Project/
├── bank_common.h    ← Shared protocol: structs, constants, operation codes
├── bank_server.c    ← Server: authentication, encryption, concurrency (973 lines)
├── bank_client.c    ← Client: terminal menu, FIFO communication (210 lines)
└── Makefile         ← Build rules (GCC + OpenSSL + pthreads)
```

---

## Architecture

```
┌──────────────┐    bank_request_t      ┌─────────────────────────────────┐
│  bank_client │ ──────────────────────► │           bank_server           │
│  (process A) │    /tmp/smbs_public     │                                 │
│              │         _fifo           │  on each request:               │
│              │ ◄────────────────────── │  pthread_create → worker thread │
│              │    bank_response_t      │    ├─ authenticate user          │
└──────────────┘  /tmp/smbs_client_<PID> │    ├─ acquire account lock       │
                                         │    ├─ decrypt → modify → encrypt │
┌──────────────┐                         │    └─ send response to client    │
│  bank_client │ ──────────────────────► │                                 │
│  (process B) │  (same public FIFO)     │  all threads share one server   │
└──────────────┘                         └─────────────────────────────────┘
```

**Communication flow per operation:**
1. Client writes one `bank_request_t` struct → public FIFO
2. Server reads the struct, copies it, and spawns a detached thread
3. Worker thread authenticates, locks the account, reads/writes the encrypted file
4. Worker writes one `bank_response_t` struct → client's private FIFO
5. Client reads and displays the result

---

## Build

> **WSL or Linux only.** Windows does not support POSIX FIFOs or `pthreads` natively.

```bash
# Install dependencies once (Ubuntu/Debian)
sudo apt update && sudo apt install gcc libssl-dev

# Navigate to the source folder
cd "/mnt/c/Users/<you>/Desktop/UOB (read readme)/CSIS221/Project/Project"

# Build both programs
make

# Clean binaries and stale FIFOs
make clean
```

---

## Setup & Run

### 1. Set the Master Encryption Key

Account balance files are encrypted with AES-256-CBC. The key is read from an environment variable so it is never hard-coded.

```bash
export SMBS_MASTER_KEY="my_secret_key"
```

> Set this variable **every time** you open a new terminal before starting the server.

---

### 2. Create User Accounts

**Option A — Demo preset (5 users, fastest for demos)**

```bash
./bank_server --init-demo
```

| Username | Account ID | Password | Starting Balance |
|---|---|---|---|
| alice | 1 | pass123 | $1,000.00 |
| bob | 2 | pass123 | $1,000.00 |
| carol | 3 | pass123 | $1,000.00 |
| dave | 4 | pass123 | $1,000.00 |
| erin | 5 | pass123 | $1,000.00 |

**Option B — Custom user**

```bash
./bank_server --add-user <username> <account_id> <initial_balance> <password>

# Examples
./bank_server --add-user mario 1 1500.00 mypassword
./bank_server --add-user sara  2  900.00 sara_pass
```

---

### 3. Start the Server

```bash
export SMBS_MASTER_KEY="my_secret_key"
./bank_server
```

```
SMBS server is running on /tmp/smbs_public_fifo
```

The server blocks and waits for client connections. Press `Ctrl+C` to stop it — it cleans up the public FIFO automatically.

---

### 4. Connect a Client (new terminal)

```bash
./bank_client
```

```
Username: alice
Password: pass123

Secure Multi-threaded Banking System
1. Balance check
2. Deposit
3. Withdraw
4. Transfer
5. Quit
Choose an option:
```

---

## Operations

| # | Menu Option | What Happens |
|---|---|---|
| 1 | Balance check | Read-only; multiple clients can check simultaneously |
| 2 | Deposit | Exclusive write lock; adds amount to balance |
| 3 | Withdraw | Exclusive write lock; fails with message if funds are insufficient |
| 4 | Transfer | Locks two accounts (lower ID first); atomically moves money |
| 5 | Quit | Removes private FIFO and exits |

---

## Concurrency Demo

Open **multiple terminals** and run `./bank_client` in each simultaneously.

The server handles all clients concurrently:
- Balance checks on **different** accounts run **in parallel** (multiple readers)
- A deposit or withdrawal on **any** account blocks only readers/writers on **that** account
- A transfer between accounts 1 and 2 always locks account 1 before account 2 — even if a simultaneous transfer goes the other direction — so **deadlock cannot form**

---

## Security Details

### Passwords — Salted SHA-256

`users.auth` stores one line per user:

```
alice:1:<32 hex chars salt>:<64 hex chars SHA-256 hash>
```

The stored hash is `SHA-256(salt || password)`. Every user gets a unique random salt generated at account creation time. Two users with the same password produce completely different stored values.

### Account Files — AES-256-CBC

`accounts/account_N.dat` contains:

```
[ 16-byte random IV ][ AES-256-CBC ciphertext of "1000.00\n" ]
```

A fresh random IV is generated on **every write**, so the file content changes even when the balance does not. The encryption key is derived from `SMBS_MASTER_KEY` using SHA-256.

### Timing Attack Prevention

Hash comparison uses a constant-time loop that always reads all 32 bytes regardless of where a mismatch occurs, preventing an attacker from measuring response time to guess password bytes.

---

## Files Created at Runtime

| Path | Contents |
|---|---|
| `users.auth` | username:account_id:salt_hex:hash_hex per line |
| `accounts/account_N.dat` | AES-encrypted balance for account N |
| `/tmp/smbs_public_fifo` | Server's shared request pipe (removed on shutdown) |
| `/tmp/smbs_client_<PID>` | Each client's private reply pipe (removed on client exit) |

---

## Troubleshooting

| Symptom | Solution |
|---|---|
| `SMBS_MASTER_KEY is not set` | Run `export SMBS_MASTER_KEY="your_key"` before starting the server |
| `Could not open server public FIFO` | Make sure `./bank_server` is running in another terminal |
| `Authentication failed` | Username/password must match what was used in `--init-demo` or `--add-user` |
| Server fails to start | Run `make clean` to remove stale FIFOs, then restart |
| `libssl.so: not found` at build time | Run `sudo apt install libssl-dev` |
| Transfer hangs | Check that the other account actually exists (valid ID 1–99) |

---

## Clean Up Everything

```bash
make clean           # remove binaries and stale FIFOs
rm -rf accounts users.auth   # remove all user and account data
```
