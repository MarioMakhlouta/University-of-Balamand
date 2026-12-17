# SMBS Testing Guide

This guide explains how to test the Secure Multi-threaded Banking System. Testing is different from a demo: in testing, every step has an expected result.

The test commands are run inside the code folder:

```text
C:\Users\mario\OneDrive\Desktop\UOB (read readme)\CSIS221\Project\Project
```

The Markdown guides are stored one level above, in:

```text
C:\Users\mario\OneDrive\Desktop\UOB (read readme)\CSIS221\Project
```

## 1. Prepare The Project

Go to the project folder:

```bash
cd "/mnt/c/Users/mario/OneDrive/Desktop/UOB (read readme)/CSIS221/Project/Project"
```

Compile:

```bash
make clean
make
```

Set the test encryption key:

```bash
export SMBS_MASTER_KEY="test-key"
```

Initialize fresh demo data:

```bash
./bank_server --init-demo
```

If you do not want demo data, create custom users instead:

```bash
./bank_server --add-user mario 1 1500 pass123
./bank_server --add-user jad 2 900 pass456
```

Then use those usernames, passwords, and account IDs in the tests.

Start the server:

```bash
./bank_server
```

Keep the server terminal open. Run the client tests from other terminals.

## 2. Test Files Are Created Correctly

In another terminal:

```bash
cd "/mnt/c/Users/mario/OneDrive/Desktop/UOB (read readme)/CSIS221/Project/Project"
ls -la users.auth accounts
ls -la accounts
```

Expected result:

```text
users.auth exists
accounts/ exists
accounts/account_1.dat exists
accounts/account_2.dat exists
accounts/account_3.dat exists
accounts/account_4.dat exists
accounts/account_5.dat exists
```

## 3. Test Account Files Are Encrypted

Run:

```bash
cat accounts/account_1.dat
xxd accounts/account_1.dat
```

Expected result:

```text
The file should look unreadable or binary.
You should not see 1000.00 as normal readable text.
```

This proves the account balance is encrypted at rest.

## 4. Test Correct Login

Run:

```bash
./bank_client
```

Input:

```text
Username: alice
Password: pass123
Choose an option: 1
Your account ID: 1
```

Expected result:

```text
Server: Balance check successful.
Balance: 1000.00
```

## 5. Test Wrong Password

Run:

```bash
./bank_client
```

Input:

```text
Username: alice
Password: wrongpass
Choose an option: 1
Your account ID: 1
```

Expected result:

```text
Server: Authentication failed.
```

## 6. Test Account Access Denied

Login as Alice but try to access Bob's account.

Input:

```text
Username: alice
Password: pass123
Choose an option: 1
Your account ID: 2
```

Expected result:

```text
Server: Account access denied.
```

This proves Alice cannot access another user's account.

## 7. Test Deposit

Login as Alice:

```bash
./bank_client
```

Input:

```text
Username: alice
Password: pass123
Choose an option: 2
Your account ID: 1
Deposit amount: 200
```

Expected result:

```text
Server: Deposit committed.
Balance: 1200.00
```

Then check balance:

```text
Choose an option: 1
Your account ID: 1
```

Expected result:

```text
Balance: 1200.00
```

## 8. Test Withdrawal

Continuing as Alice:

```text
Choose an option: 3
Your account ID: 1
Withdrawal amount: 300
```

Expected result:

```text
Server: Withdrawal committed.
Balance: 900.00
```

## 9. Test Insufficient Funds

Continuing as Alice:

```text
Choose an option: 3
Your account ID: 1
Withdrawal amount: 999999
```

Expected result:

```text
Server: Withdrawal denied: insufficient funds.
```

The balance should not become negative.

## 10. Test Transfer

Login as Alice:

```text
Username: alice
Password: pass123
Choose an option: 4
Your account ID: 1
Destination account ID: 2
Transfer amount: 100
```

Expected result:

```text
Server: Transfer committed.
Balance: 800.00
```

Then login as Bob and check account `2`:

```text
Username: bob
Password: pass123
Choose an option: 1
Your account ID: 2
```

Expected result:

```text
Balance: 1100.00
```

This assumes Alice's balance was `900.00` before the transfer because of the previous deposit and withdrawal tests.

## 11. Test Server Public FIFO

While the server is running:

```bash
ls -l /tmp/smbs_public_fifo
```

Expected result:

```text
The first character should be p.
```

Example:

```text
prw-r--r-- ... /tmp/smbs_public_fifo
```

The `p` means it is a FIFO.

## 12. Test Client Private FIFO

While a client is open:

```bash
ls -l /tmp/smbs_client_*
```

Expected result:

```text
/tmp/smbs_client_<pid>
```

Private FIFOs are removed when the client exits.

## 13. Test Concurrent Clients

Open five terminals and run:

```bash
./bank_client
```

Login using:

```text
alice
bob
carol
dave
erin
```

Expected result:

```text
All clients work at the same time.
The server does not crash.
The server does not freeze.
```

## 14. Race Condition Test

Reset the data first.

Stop the server, then run:

```bash
export SMBS_MASTER_KEY="test-key"
./bank_server --init-demo
./bank_server
```

Open two or more clients as Alice and quickly withdraw from account `1`.

Client 1:

```text
Username: alice
Password: pass123
Choose an option: 3
Your account ID: 1
Withdrawal amount: 700
```

Client 2:

```text
Username: alice
Password: pass123
Choose an option: 3
Your account ID: 1
Withdrawal amount: 700
```

Expected result:

```text
Only one withdrawal succeeds.
The other withdrawal is denied.
The final balance is never negative.
```

Check final balance:

```text
Choose an option: 1
Your account ID: 1
```

Expected result:

```text
Balance: 300.00
```

This proves the withdrawal operation is atomic.

## 15. Deadlock Test

Open two clients.

Client 1 logs in as Alice:

```text
Username: alice
Password: pass123
Choose an option: 4
Your account ID: 1
Destination account ID: 2
Transfer amount: 100
```

Client 2 logs in as Bob:

```text
Username: bob
Password: pass123
Choose an option: 4
Your account ID: 2
Destination account ID: 1
Transfer amount: 100
```

Expected result:

```text
Both transfers complete.
The server does not freeze.
No deadlock happens.
```

This proves resource ordering works because transfers always lock the lower account ID first.

## 16. Wrong Encryption Key Test

Stop the server.

Use a different key:

```bash
export SMBS_MASTER_KEY="wrong-key"
./bank_server
```

Try checking a balance from a client.

Expected result:

```text
Server: Could not read encrypted account file.
```

This proves the account file needs the correct encryption key.

To restore normal testing:

```bash
export SMBS_MASTER_KEY="test-key"
./bank_server --init-demo
./bank_server
```

## 17. Clean Retest

To delete generated data and start over:

```bash
make clean
rm -rf accounts users.auth
export SMBS_MASTER_KEY="test-key"
./bank_server --init-demo
make
```

Only run `rm -rf accounts users.auth` if you want to delete the demo banking data.

## 18. Testing Summary

If all tests pass, then the project proves:

- authentication works
- wrong passwords are rejected
- account ownership is enforced
- deposits are saved correctly
- withdrawals are atomic
- insufficient withdrawals are denied
- transfers update two accounts safely
- account files are encrypted
- the public FIFO exists
- private FIFOs are created per client
- five clients can run concurrently
- race conditions are prevented
- transfer deadlocks are prevented
- the correct encryption key is required
