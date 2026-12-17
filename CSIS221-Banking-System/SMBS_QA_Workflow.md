# SMBS Project: Key Questions And Final Workflow

This file explains the most important practical questions for running and presenting the Secure Multi-threaded Banking System project.

The Markdown documentation files are stored in:

```text
C:\Users\mario\OneDrive\Desktop\UOB (read readme)\CSIS221\Project
```

The C source code, Makefile, compiled binaries, `users.auth`, and `accounts/` folder are stored in:

```text
C:\Users\mario\OneDrive\Desktop\UOB (read readme)\CSIS221\Project\Project
```

## 1. How To See The Files Created By The Project

First, go to the project folder in WSL:

```bash
cd "/mnt/c/Users/mario/OneDrive/Desktop/UOB (read readme)/CSIS221/Project/Project"
```

After running:

```bash
export SMBS_MASTER_KEY="my-secret-class-demo-key"
./bank_server --init-demo
```

the project creates the authentication file and encrypted account folder.

To see them:

```bash
ls -la
ls -la accounts
cat users.auth
```

The file `users.auth` contains users, account IDs, salts, and password hashes.

Example format:

```text
username:account_id:salt_hex:hash_hex
```

To prove account files are encrypted:

```bash
cat accounts/account_1.dat
xxd accounts/account_1.dat
```

You should see unreadable/binary-looking data, not a normal balance like `1000.00`.

To see the public FIFO, start the server:

```bash
./bank_server
```

Then in another terminal:

```bash
ls -l /tmp/smbs_public_fifo
```

The output should start with `p`, which means it is a FIFO:

```text
prw-r--r-- ... /tmp/smbs_public_fifo
```

When clients are running, check private FIFOs:

```bash
ls -l /tmp/smbs_client_*
```

Private FIFOs are created by `bank_client` and removed when the client exits.

## 2. What Is The Key, Why Is It Needed, And What Does `export` Mean?

The key is the secret used to encrypt and decrypt the account balance files.

In this project, this command sets the key:

```bash
export SMBS_MASTER_KEY="my-secret-class-demo-key"
```

Meaning:

- `SMBS_MASTER_KEY` is the environment variable name.
- `"my-secret-class-demo-key"` is the secret key text.
- `export` makes the variable available to programs started from that terminal.
- `./bank_server` reads this variable and uses it for encryption/decryption.

The server uses the key like this:

```text
SMBS_MASTER_KEY -> SHA-256 -> AES-256 key -> encrypt/decrypt account files
```

Why it matters:

- Without the key, the server cannot decrypt balances.
- If someone opens `accounts/account_1.dat`, they cannot read the balance.
- If you initialize accounts with one key and later use a different key, decryption will fail.

For the class demo, this is acceptable:

```bash
export SMBS_MASTER_KEY="my-secret-class-demo-key"
```

For a stronger random key:

```bash
openssl rand -hex 32
```

Example:

```text
9f4c2e7a8b1d3c6f0a5e9d2b7c8a1f3e4d6c9b0a7e2f5c1d8a3b6e9f0c2a4d7b
```

Then use it:

```bash
export SMBS_MASTER_KEY="9f4c2e7a8b1d3c6f0a5e9d2b7c8a1f3e4d6c9b0a7e2f5c1d8a3b6e9f0c2a4d7b"
```

Simple presentation explanation:

> The master key is the server's encryption secret. It is not stored in the code. We pass it through an environment variable using `export`, then the server derives an AES-256 key from it and uses it to encrypt account files at rest.

## 3. What Are AES-256, SHA-256, And OpenSSL?

OpenSSL is a C library that provides ready-made cryptography functions.

In this project, OpenSSL is used for:

```text
SHA-256 password hashing
AES-256-CBC account file encryption
```

### SHA-256

SHA-256 is a hashing algorithm.

A hash turns data into a fixed-size fingerprint:

```text
password + salt -> SHA-256 -> hash
```

Example idea:

```text
pass123 + random_salt -> long unreadable hash
```

Important points:

- SHA-256 is one-way.
- You cannot easily turn the hash back into the password.
- The server does not store the real password.
- During login, the server hashes the entered password again and compares hashes.

In this project:

```text
users.auth stores salt + hash, not plaintext password
```

### AES-256

AES-256 is an encryption algorithm.

Encryption is different from hashing because encryption is reversible with the correct key:

```text
plaintext balance + key -> encrypted data
encrypted data + same key -> plaintext balance
```

In this project:

```text
1000.00 -> AES-256 encryption -> unreadable account file
```

When the server needs the balance:

```text
encrypted account file -> AES-256 decryption -> 1000.00
```

### Why "256"?

The number `256` refers to 256-bit security data:

- SHA-256 outputs a 256-bit hash.
- AES-256 uses a 256-bit encryption key.

Simple presentation explanation:

> OpenSSL is the library. SHA-256 is used to safely store passwords as hashes. AES-256 is used to encrypt account balance files so they are unreadable on disk without the server's master key.

## 4. Final Project Workflow

### Step 1: Go To The Project Folder

```bash
cd "/mnt/c/Users/mario/OneDrive/Desktop/UOB (read readme)/CSIS221/Project/Project"
```

### Step 2: Compile The Project

```bash
make clean
make
```

This creates:

```text
bank_server
bank_client
```

### Step 3: Set The Encryption Key

```bash
export SMBS_MASTER_KEY="my-secret-class-demo-key"
```

This key is used by the server to encrypt and decrypt account balance files.

### Step 4: Create Demo Users And Accounts

Option A: create the default classroom demo users:

```bash
./bank_server --init-demo
```

This creates:

```text
users.auth
accounts/
accounts/account_1.dat
accounts/account_2.dat
accounts/account_3.dat
accounts/account_4.dat
accounts/account_5.dat
```

Demo users:

```text
alice / pass123 / account 1
bob   / pass123 / account 2
carol / pass123 / account 3
dave  / pass123 / account 4
erin  / pass123 / account 5
```

Option B: create your own users without using demo data:

```bash
./bank_server --add-user mario 1 1500 pass123
./bank_server --add-user jad 2 900 pass456
./bank_server --add-user sara 3 2000 pass789
```

Use Option B when you want a non-demo setup. After users are created, the normal server command is still:

```bash
./bank_server
```

### Step 5: Start The Server

```bash
./bank_server
```

The server creates the public FIFO:

```text
/tmp/smbs_public_fifo
```

Keep this terminal open.

### Step 6: Start Clients

Open new WSL terminals. In each one:

```bash
cd "/mnt/c/Users/mario/OneDrive/Desktop/UOB (read readme)/CSIS221/Project/Project"
./bank_client
```

Each client creates a private FIFO:

```text
/tmp/smbs_client_<pid>
```

### Step 7: Login

Example:

```text
Username: alice
Password: pass123
```

Then choose operations:

```text
1. Balance check
2. Deposit
3. Withdraw
4. Transfer
5. Quit
```

### Step 8: Show Created Files

In another terminal:

```bash
ls -la
ls -la accounts
cat users.auth
cat accounts/account_1.dat
xxd accounts/account_1.dat
ls -l /tmp/smbs_public_fifo
ls -l /tmp/smbs_client_*
```

### Step 9: Class Demo Checklist

Show these cases:

```text
1. Successful login
2. Failed login with wrong password
3. Balance check
4. Deposit
5. Withdraw
6. Withdraw too much money -> denied
7. Transfer from Alice to Bob
8. Run 5 clients at the same time
9. Do opposite transfers:
   Alice -> Bob
   Bob -> Alice
   Show no deadlock happens
10. Show encrypted account files are unreadable
```

### Step 10: Explain The OS And Security Concepts

Use this explanation in the presentation:

```text
pthread_create:
Server creates a worker thread for each request.

Mutex / condition variables:
Protect account files from race conditions.

Reader/writer lock:
Balance checks can read safely.
Deposits, withdrawals, and transfers write exclusively.

Atomic transaction:
Withdraw checks balance and updates while holding the lock.

Deadlock prevention:
Transfers always lock the lower account ID first.

Starvation prevention:
Waiting writers get priority over new readers.

SHA-256:
Stores password hashes, not real passwords.

AES-256:
Encrypts account balance files on disk.

FIFOs:
Public FIFO receives requests.
Private FIFO sends each client its response.
```

### Step 11: Clean When Finished

```bash
make clean
rm -rf accounts users.auth
```

Only run `rm -rf accounts users.auth` if you want to delete the demo banking data.
