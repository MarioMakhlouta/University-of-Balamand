# Secure Multi-threaded Banking System (SMBS)

## 1. Introduction

The Secure Multi-threaded Banking System is a client-server banking simulation written in C for the Operating Systems final project. The goal is to show how a server can safely process many financial requests at the same time while protecting shared data from race conditions, deadlocks, starvation, and unauthorized access.

The project uses concepts from Chapter 5, Mutual Exclusion and Synchronization, and Chapter 6, Deadlock and Starvation. The server handles balance checks, deposits, withdrawals, and transfers. Clients communicate with the server using POSIX Named Pipes, also called FIFOs.

The live presentation is scheduled for Monday, May 11, 2026, starting at 10:00 AM.

## 2. System Architecture

The system has two programs:

- `bank_server`: the main banking server
- `bank_client`: the command-line client used by customers

The project is organized with Markdown documentation in the parent project folder and C source code in the inner code folder:

```text
C:\Users\mario\OneDrive\Desktop\UOB (read readme)\CSIS221\Project
C:\Users\mario\OneDrive\Desktop\UOB (read readme)\CSIS221\Project\Project
```

The server creates one public FIFO:

```text
/tmp/smbs_public_fifo
```

Every client creates a private FIFO:

```text
/tmp/smbs_client_<pid>
```

The client sends a request structure to the public FIFO. The request includes the username, password, operation, account numbers, amount, and the path of the private FIFO. The server processes the request and sends a response structure back through the client's private FIFO.

This design allows many clients to share one public request channel while still receiving separate private responses.

## 3. Authentication And Password Hashing

Users are stored in `users.auth`. Each line has this format:

```text
username:account_id:salt_hex:hash_hex
```

Plaintext passwords are never stored. During initialization, the server creates a unique random salt for each user. It hashes the salt plus the password using SHA-256:

```text
SHA256(salt || password)
```

During login, the server reads the user's salt, hashes the password entered by the client, and compares the result with the stored hash. The comparison is done in constant-time style to avoid leaking information through timing differences.

The demo users are:

| Username | Account ID | Password |
|---|---:|---|
| alice | 1 | pass123 |
| bob | 2 | pass123 |
| carol | 3 | pass123 |
| dave | 4 | pass123 |
| erin | 5 | pass123 |

These passwords are for classroom testing only.

## 4. Encrypted Account Storage

Each account balance is stored in a separate encrypted file:

```text
accounts/account_1.dat
accounts/account_2.dat
...
```

The account files are encrypted using AES-256-CBC from OpenSSL. The encryption key is derived from the environment variable:

```bash
SMBS_MASTER_KEY
```

The server decrypts an account file only when it needs to process a transaction. After the transaction is committed, the server immediately writes the balance back in encrypted form. If someone opens the account file directly from disk, the balance is unreadable without the master key.

## 5. Multi-threading Model

The server uses the POSIX `pthread` library. When a complete request arrives from the public FIFO, the server copies the request and creates a worker thread:

```c
pthread_create(&thread, NULL, client_worker, copy);
```

The worker thread authenticates the user, validates account ownership, performs the operation, sends a response to the private FIFO, and exits. Threads are detached because the server does not need to join them later.

This satisfies the requirement that the server handles multiple simultaneous clients.

## 6. Synchronization Logic

Account files are shared resources. If two threads update the same account at the same time without synchronization, the final balance could be wrong. For example, two withdrawals could both read the old balance before either writes the new balance.

To prevent this, every account has a custom reader/writer lock built from:

- `pthread_mutex_t`
- `pthread_cond_t`
- active reader count
- waiting writer count
- active writer flag

Balance checks use a read lock. Multiple readers can check a balance together if no writer is active or waiting.

Deposits, withdrawals, and transfers use write locks. A writer gets exclusive access to the account, so no other thread can read or modify the same account during the update.

The lock gives preference to waiting writers. This prevents endless balance checks from starving deposit, withdrawal, or transfer operations.

## 7. Atomic Transactions

A withdrawal is atomic because the server performs all important steps while holding the account write lock:

1. Lock the account.
2. Decrypt the balance.
3. Check whether the balance is sufficient.
4. Subtract the amount only if enough money exists.
5. Re-encrypt the new balance.
6. Unlock the account.

Because no other writer can access the account during these steps, two simultaneous withdrawals cannot incorrectly spend the same money. The balance is never allowed to become negative.

Deposits follow the same pattern: lock, decrypt, add money, encrypt, unlock.

Transfers lock both accounts before changing either balance. This protects the source and destination balances as one transaction.

## 8. Deadlock Prevention

Transfers are dangerous because they need two locks. If one thread locks Account A then waits for Account B, while another thread locks Account B then waits for Account A, the system deadlocks.

The project prevents this using resource ordering.

During every transfer:

1. Find the lower account ID.
2. Lock the lower account ID first.
3. Lock the higher account ID second.
4. Complete the transfer.
5. Unlock in reverse order.

Example:

- Alice transfers from Account 1 to Account 2.
- Bob transfers from Account 2 to Account 1.

Both operations lock Account 1 first, then Account 2. Since all threads follow the same order, circular wait cannot happen. Without circular wait, deadlock cannot happen.

## 9. Starvation Prevention

The reader/writer lock uses writer preference. If a writer is waiting, new readers are blocked until the writer gets access. This matters because balance checks are readers and transactions are writers.

Without writer preference, many balance checks could repeatedly enter and prevent withdrawals or transfers from running. With writer preference, transactions eventually proceed.

## 10. Buffer Overflow Prevention

The code uses fixed-size buffers and bounded string functions such as `snprintf`. Request and response structures have maximum field sizes defined in `bank_common.h`.

Examples:

- usernames are limited by `MAX_USERNAME`
- passwords are limited by `MAX_PASSWORD`
- FIFO paths are limited by `MAX_FIFO_PATH`
- response messages are limited by `MAX_MESSAGE`

The client reads input using `fgets`, which limits how many characters can be placed into a buffer.

## 11. Live Demo Steps

Compile:

```bash
make
```

Set the master key:

```bash
export SMBS_MASTER_KEY="my-secret-class-demo-key"
```

Initialize demo data:

```bash
./bank_server --init-demo
```

For non-demo testing, custom users can be created instead:

```bash
./bank_server --add-user mario 1 1500 pass123
./bank_server --add-user jad 2 900 pass456
```

After either setup method, the server is started normally:

```bash
./bank_server
```

Start the server:

```bash
./bank_server
```

Start five clients in five terminals:

```bash
./bank_client
```

Recommended demo:

1. Log in with valid credentials.
2. Try a wrong password and show authentication failure.
3. Check Alice's balance.
4. Deposit money into Alice's account.
5. Withdraw a valid amount.
6. Attempt to withdraw more than the account balance.
7. Transfer money from Alice to Bob.
8. Run opposite transfers from Alice to Bob and Bob to Alice.
9. Explain that deadlock is prevented because the lower account ID is always locked first.
10. Open an account file with `cat accounts/account_1.dat` and show that the balance is not stored as readable plaintext.

## 12. Code Walkthrough Guide

During the presentation, explain these functions in `bank_server.c`:

- `start_server`: creates the public FIFO and accepts requests.
- `client_worker`: authenticates the user and dispatches the operation.
- `authenticate`: checks `users.auth` using salted SHA-256.
- `read_lock` and `write_lock`: implement synchronization.
- `process_withdraw`: shows atomic withdrawal.
- `process_transfer`: shows resource ordering for deadlock prevention.
- `encrypt_to_file` and `decrypt_from_file`: show encrypted balance storage.

In `bank_client.c`, explain:

- private FIFO creation
- menu input
- sending requests to the public FIFO
- reading responses from the private FIFO

## 13. Conclusion

The SMBS project demonstrates how operating system concepts are used in a realistic banking scenario. Mutual exclusion prevents race conditions, writer-preference synchronization reduces starvation, resource ordering prevents deadlocks, and cryptographic techniques protect user credentials and account data.

The result is a simple but complete secure multi-threaded banking system that can be defended during a live class walkthrough.
