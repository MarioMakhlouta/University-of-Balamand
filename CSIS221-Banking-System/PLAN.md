# SMBS OS Final Project Solution Plan

## Summary
Build a complete POSIX C project in `C:\Users\mario\OneDrive\Desktop\UOB (read readme)\CSIS221\Project` for WSL/Linux. The solution will include:

- `bank_server.c`
- `bank_client.c`
- `bank_common.h`
- `Makefile`
- `README.md`
- `SMBS_Report.md`

The project will implement a secure multi-threaded banking system using:

- `pthread` threads
- POSIX named pipes/FIFOs
- salted SHA-256 password hashes with OpenSSL
- AES-256-CBC encrypted account files
- mutexes and condition variables for synchronization
- ordered locking to prevent transfer deadlocks
- demo instructions for 5 concurrent clients

## Key Implementation Changes

### Server
- Create a public FIFO at `/tmp/smbs_public_fifo`.
- Listen for client requests containing:
  - username
  - password for login
  - operation type: balance, deposit, withdraw, transfer, quit
  - source account
  - destination account
  - amount
  - private response FIFO path
- Authenticate users against `users.auth`.
- For every authenticated client request/session, spawn a `pthread` worker.
- Store account balances in encrypted files under `accounts/`.
- Decrypt an account only while processing a transaction, then immediately re-encrypt it.
- Use OpenSSL:
  - SHA-256 for password hashing
  - random per-user salts
  - AES-256-CBC for account files
- Use `SMBS_MASTER_KEY` environment variable as the server encryption secret.

### Synchronization
- Each account will have a writer-preference read/write lock implemented with:
  - `pthread_mutex_t`
  - `pthread_cond_t`
  - active reader count
  - waiting writer count
  - active writer flag
- Balance checks use read locks.
- Deposits and withdrawals use write locks.
- Transfers lock both accounts using resource ordering:
  - always lock the lower account ID first
  - then lock the higher account ID
- This prevents circular wait and therefore prevents transfer deadlocks.
- Withdrawals and transfers validate balance while holding the write lock, so concurrent withdrawals cannot create negative balances.

### Client
- Command-line menu:
  - login
  - check balance
  - deposit
  - withdraw
  - transfer
  - quit
- On startup, create a private FIFO named like `/tmp/smbs_client_<pid>`.
- Send requests to the public FIFO.
- Wait for server responses through the private FIFO.
- Use bounded buffers and safe C string functions to avoid buffer overflow risks.

### Demo Data
- Add a server initialization mode:
  - `./bank_server --init-demo`
- This creates:
  - `users.auth`
  - encrypted account files
  - demo users such as `alice`, `bob`, `carol`, `dave`, `erin`
- Default demo password can be `pass123` for all users, clearly documented for class testing only.

## Step-by-Step Walkthrough

1. Open WSL/Linux terminal.
2. Go to the project folder:
   ```bash
   cd "/mnt/c/Users/mario/OneDrive/Desktop/UOB (read readme)/CSIS221/Project"
   ```
3. Install OpenSSL development files if needed:
   ```bash
   sudo apt update
   sudo apt install build-essential libssl-dev
   ```
4. Compile:
   ```bash
   make
   ```
5. Set the encryption key:
   ```bash
   export SMBS_MASTER_KEY="my-secret-class-demo-key"
   ```
6. Initialize demo users and accounts:
   ```bash
   ./bank_server --init-demo
   ```
7. Start the server:
   ```bash
   ./bank_server
   ```
8. Open 5 more terminals and run:
   ```bash
   ./bank_client
   ```
9. Log in as different demo users and perform:
   - balance checks
   - simultaneous withdrawals
   - deposits
   - transfers between accounts
10. For the race-condition demo:
   - run multiple withdrawals from the same account at the same time
   - show that only valid withdrawals succeed
   - show the balance never becomes negative
11. For the deadlock demo:
   - run transfers in opposite directions, for example:
     - Alice to Bob
     - Bob to Alice
   - explain that lower account ID is always locked first.

## Report Content

The report will be written as a 5-10 page Markdown document and can be converted to PDF if needed. It will explain:

- project overview
- client-server FIFO design
- authentication file format
- salted SHA-256 hashing
- encrypted storage design
- account lock design
- atomic withdrawals and transfers
- deadlock prevention using resource ordering
- starvation prevention using writer-preference locks
- buffer overflow prevention
- demo steps
- expected instructor Q&A answers

## Testing Plan

Run these tests manually and document the output:

- Compile successfully with `make`.
- Start server with no missing FIFO errors.
- Login succeeds with valid users.
- Login fails with wrong passwords.
- Balance check returns correct decrypted balance.
- Deposit increases balance.
- Withdrawal decreases balance only when funds are sufficient.
- Withdrawal fails safely when funds are insufficient.
- Five clients can run at once.
- Concurrent withdrawals on the same account never produce negative balance.
- Opposite-direction transfers do not deadlock.
- Account files remain unreadable as plain text on disk.

## Assumptions

- The project will target WSL/Linux because the assignment requires POSIX FIFOs and pthreads.
- OpenSSL is allowed and will be used for SHA-256 and AES encryption.
- The solution folder is:
  `C:\Users\mario\OneDrive\Desktop\UOB (read readme)\CSIS221\Project`
- Demo credentials are acceptable for class presentation, but the report will clearly state they are for testing only.
- The implementation will keep the code simple and readable for explanation during the live walkthrough.
