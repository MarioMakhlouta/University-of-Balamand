# SMBS OS Final Project Solution Plan

## Summary
Build a complete POSIX C project for the Secure Multi-threaded Banking System in:

`C:\Users\mario\OneDrive\Desktop\UOB (read readme)\CSIS221\Project`

The solution will target WSL/Linux because the assignment requires `pthread` and POSIX Named Pipes/FIFOs. It will include source code, documentation, demo steps, and presentation guidance for the group classroom demo on **Monday, May 11, 2026, starting at 10:00 AM**.

Deliverables:

- `bank_server.c`
- `bank_client.c`
- `bank_common.h`
- `Makefile`
- `README.md`
- `SMBS_Report.md`

## Key Implementation Changes

### Server
- Create and listen on a public FIFO such as `/tmp/smbs_public_fifo`.
- Accept requests from multiple clients.
- Authenticate users against `users.auth`.
- Spawn a new `pthread` for each authenticated client/session.
- Support:
  - balance check
  - deposit
  - withdrawal
  - transfer
  - quit
- Store account balances in encrypted files under `accounts/`.
- Decrypt account data only in memory during processing.
- Re-encrypt account data immediately after each committed transaction.
- Use `SMBS_MASTER_KEY` as the encryption secret.

### Client
- Provide a simple command-line menu.
- Ask for username and password.
- Create a private FIFO per session, for example `/tmp/smbs_client_<pid>`.
- Send requests through the public FIFO.
- Receive responses through the private FIFO.
- Use bounded buffers and safe string handling to reduce buffer overflow risk.

### Security
- Use OpenSSL SHA-256 for password hashing.
- Use a unique salt per user.
- Store users in `users.auth` using a format like:
  ```text
  username:account_id:salt_hex:hash_hex
  ```
- Use OpenSSL AES-256-CBC for encrypted account files.
- Ensure raw balance files are unreadable if the server is killed.
- Never store plaintext passwords.

### Synchronization
- Use mutexes and condition variables around shared account access.
- Balance checks use reader access.
- Deposits, withdrawals, and transfers use writer access.
- Withdrawals and transfers validate the balance while holding the write lock, making the transaction atomic.
- Prevent race conditions by ensuring no two writer threads can update the same account at the same time.
- Prevent starvation with writer-preference logic so balance checks cannot endlessly block transactions.

### Deadlock Prevention
- Transfers lock two accounts using resource ordering.
- The lower account ID is always locked first.
- The higher account ID is locked second.
- This prevents circular wait, which prevents transfer deadlocks.
- The report and demo will explicitly explain this as the Chapter 6 deadlock mitigation strategy.

## Step-by-Step Walkthrough

1. Open WSL/Linux terminal.
2. Go to the project folder:
   ```bash
   cd "/mnt/c/Users/mario/OneDrive/Desktop/UOB (read readme)/CSIS221/Project"
   ```
3. Install needed packages:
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
6. Initialize demo users/accounts:
   ```bash
   ./bank_server --init-demo
   ```
7. Start the server:
   ```bash
   ./bank_server
   ```
8. Open at least 5 more terminals and run:
   ```bash
   ./bank_client
   ```
9. Log in using demo users such as:
   - `alice`
   - `bob`
   - `carol`
   - `dave`
   - `erin`

   Demo password: `pass123`.

10. Demonstrate:
   - successful login
   - failed login
   - balance check
   - deposit
   - withdrawal
   - transfer
   - five concurrent clients
   - simultaneous withdrawals from the same account
   - opposite-direction transfers without deadlock

## Report And Presentation

The report will explain:

- project goal and architecture
- public FIFO and private FIFO communication
- server threading model
- mutex and reader/writer synchronization logic
- atomic transactions
- race-condition prevention
- deadlock prevention using resource ordering
- starvation prevention
- salted SHA-256 password hashing
- AES encrypted account storage
- secure string handling
- demo instructions and expected output

The live presentation should include:

- running the server
- running at least 5 clients at the same time
- showing concurrent withdrawals do not corrupt balances
- showing transfers do not deadlock
- walking through the exact code sections for:
  - `pthread_create`
  - mutex lock/unlock
  - transfer account ordering
  - SHA-256 hashing
  - AES encryption/decryption
  - FIFO request/response handling

## Test Plan

Verify:

- `make` compiles without errors.
- Server starts and creates the public FIFO.
- Client creates a private FIFO.
- Valid login succeeds.
- Invalid login fails.
- Deposits update encrypted account files correctly.
- Withdrawals fail if funds are insufficient.
- Concurrent withdrawals do not create negative balances.
- Five clients can run at once.
- Transfers in opposite directions do not deadlock.
- Account files are unreadable as plaintext.
- The demo can be completed before the class presentation on **Monday, May 11, 2026, at 10:00 AM**.

## Assumptions

- The project will be implemented for WSL/Linux, not native Windows.
- OpenSSL is allowed for SHA-256 and AES-256-CBC.
- The solution should be simple enough to explain clearly in class.
- Demo credentials are acceptable for classroom testing only.
- The classroom presentation is done by a group of two members.
- Moodle may later provide the exact presentation schedule, but the known start date/time is **Monday, May 11, 2026, 10:00 AM**.
