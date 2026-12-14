# Distributed Database Systems and NoSQL Lab — Exercises 01–04

Periyar University, Semester II, Practical III. See [the syllabus, PDF page 49 (printed page 61)](https://www.periyaruniversity.ac.in/Documents/2026/syllabus/affillated/pg/science/17.pdf#page=49).

## 1. Install MongoDB on each lab computer

The installer detects **Windows 10 x64** (primary target) or **Windows 11 x64** and selects the packages below. It installs MongoDB Community Server as the `MongoDB` Windows service, MongoDB Shell (`mongosh`), and MongoDB Compass. All four exercises connect to the local server at `127.0.0.1:27017`; no shared database server is required.

Windows 10 uses MongoDB 6.0, which [has reached end of life](https://www.mongodb.com/legal/support-policy/lifecycles). Use this setup for the local lab exercises. To keep Compass compatible with MongoDB 6.0, leave Compass on 1.49.12 and turn off automatic updates in its settings.

Double-click [`Installation\Install_MongoDB.bat`](Installation/Install_MongoDB.bat) and click **Yes** on the Windows administrator prompt. The setup window stays open so you can read the result.

For manual setup, open **Windows PowerShell → Run as administrator**, go to the `MongoDB_Training` folder, and run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\Installation\Scripts\Install_MongoDB_Community_Server_Shell_And_Compass.ps1
```

### Prepare an offline or USB copy

On an internet-connected computer, run this command from the package root to prepare the **Windows 10** installers. Download-only mode does not require administrator access and does not install anything.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\Installation\Scripts\Install_MongoDB_Community_Server_Shell_And_Compass.ps1 -DownloadOnly -TargetOS Windows10
```

Use `-TargetOS Windows11` for Windows 11 packages, or leave out `-TargetOS` to use the current computer's Windows version. Run once for each target to prepare one folder for both.

Copy the entire folder, including `Installation\Installers`, to each lab computer. Then double-click `Installation\Install_MongoDB.bat` there. You can also put the following official files in `Installation\Installers` yourself. Keep their exact filenames.

| Component | Windows 10 x64 | Windows 11 x64 |
|---|---|---|
| MongoDB Community Server | [6.0.30 MSI](https://fastdl.mongodb.org/windows/mongodb-windows-x86_64-6.0.30-signed.msi) | [8.0.26 MSI](https://fastdl.mongodb.org/windows/mongodb-windows-x86_64-8.0.26-signed.msi) |
| MongoDB Shell | [2.14.4 MSI](https://downloads.mongodb.com/compass/mongosh-2.14.4-x64.msi) | [2.14.4 MSI](https://downloads.mongodb.com/compass/mongosh-2.14.4-x64.msi) |
| MongoDB Compass | [1.49.12 MSI](https://downloads.mongodb.com/compass/mongodb-compass-1.49.12-win32-x64.msi) or [EXE](https://downloads.mongodb.com/compass/mongodb-compass-1.49.12-win32-x64.exe) | [1.53.4 MSI](https://downloads.mongodb.com/compass/mongodb-compass-1.53.4-win32-x64.msi) or [EXE](https://downloads.mongodb.com/compass/mongodb-compass-1.53.4-win32-x64.exe) |

Setup uses compatible installed software first, then a matching local installer. It shows progress while downloading a missing package and keeps the verified file for reuse. A missing package needs internet access and a writable `Installers` folder. Setup stops if a local file fails its checksum. Compass defaults to the **MSI** for machine-wide installation; the **EXE** is used if it is the only Compass package provided and installs for the Windows account running setup.

On Windows 10, setup expects MongoDB Server 6.0.30 and Compass 1.49.12. It reports a version mismatch rather than replacing an existing MongoDB service or downgrading a newer Compass installation.

## 2. Run and teach the exercises

Double-click an `ExNN_Run.bat` file in `Lab_Exercises`. Open the matching `.js` file in a text editor to explain the program. For a manual demonstration from the package root:

```powershell
mongosh.exe "mongodb://127.0.0.1:27017/" --norc --quiet --file ".\Lab_Exercises\Ex01_Horizontal_Fragmentation.js"
```

Each exercise can run independently. On reruns, the programs reset their reserved sample IDs inside their own lab collections. Open Compass, connect to `mongodb://127.0.0.1:27017/`, and refresh the database list after running an exercise.

Exercises 01–04 use the same scripts and expected results on MongoDB 6.0 and 8.0. The scripts use commands available in 6.0 and sort lists before displaying them where order matters.

For beginners, a useful teaching order is **03 → 04 → 01 → 02**.

### Daily logs

The installer (including `-DownloadOnly`) and the four `ExNN_Run.bat` launchers share one daily log in the package's `Logs` folder, alongside `Installation` and `Lab_Exercises`. They still show output on screen and print the saved log path when they finish.

Each run includes a detailed diagnostics section with command arguments, timings, exit codes, and full PowerShell error details when available. Setup also records package checksums and verbose Windows Installer output whenever it runs an MSI.

| Setting | Default |
|---|---|
| `MONGODB_LAB_LOG_DIR` | `MongoDB_Training\Logs`, created automatically inside the package |
| `MONGODB_LAB_LOG_RETENTION_DAYS` | `2` (today and yesterday; accepts `1`–`365`) |
| Log filename | `MongoDB_Lab_YYYY-MM-DD.log`; runs on the same day append to the same file |

Older daily logs are deleted the next time the installer or an exercise launcher finishes. Run the package from a writable folder, or set `MONGODB_LAB_LOG_DIR` to a writable location. To change the defaults, set the values as Windows user environment variables and open a new terminal or sign back in. A direct `mongosh --file` command does not go through the logging launcher.

### 01 — Horizontal data fragmentation

**Aim:** Split a student list by department and reconstruct it. A relational database uses tables; this MongoDB version uses collections. Think of two class registers with the same columns and different students.

**Algorithm and commands:** Define six student records, split them using the `department` field, and use `insertMany()` to write the two fragments. Read each fragment with `find()`. Use `aggregate()` with `$unionWith` to combine the records and `$sort` to put them in roll-number order.

**Expected output:** CS: 101, 103, 105. ECE: 102, 104, 106. Reconstructed list: 101–106.

**Compass:** Open `lab01_fragmentation.students_cs` and `lab01_fragmentation.students_ece`. Ask students where they would look for roll number 104.

**Result:** Two horizontal fragments were created, and all six original records were reconstructed.

**Viva**

1. What is horizontal fragmentation? Splitting a dataset by rows or documents.
2. Which field decides the fragment here? `department`.
3. Do the two fragments have different fields? No. They contain the same fields for different students.
4. What does `$unionWith` do? It appends results from another collection and can retain duplicates.
5. Why is this a manual fragmentation demo? The program decides which collection receives each document; both collections are on one server.

### 02 — Two-Phase Commit simulation

**Aim:** Show how a coordinator uses votes from two participants to decide whether a transfer should go ahead. Arun has INR 1,000 on Node A; Priya has INR 500 on Node B.

**Algorithm and commands:** Seed accounts with `replaceOne()` and `upsert`. Read balances with `findOne()`. In **Prepare**, calculate a pending debit and credit in JavaScript and show each vote. In **Decision**, use `updateOne()` only if both vote YES. In the abort scenario, discard the pending debit and leave both balances alone.

| Scenario | Node A votes | Node B votes | Decision | Final balances (A, B) |
|---|---|---|---|---|
| `commit_demo` | YES | YES | COMMIT | 900, 600 |
| `abort_demo` | YES | NO | ABORT | 1,000, 500 |

**Compass:** Open `lab02_node_a.accounts` and `lab02_node_b.accounts`. Match the documents by scenario `_id`; both scenarios remain visible.

**Result:** Unanimous YES committed the simulated transfer, and one NO aborted it. The two nodes are logical participants on one server. The prepared values are in memory, and the two commit writes are separate; this exercise does not provide distributed atomicity or crash recovery.

**Viva**

1. Who collects the votes? The coordinator.
2. What does a YES vote mean? The participant is ready to apply the change when told to commit.
3. Is one YES enough? No. All participants must vote YES.
4. Why is Arun's balance unchanged on abort? The prepared debit was never written.
5. What would a real implementation need beyond the demo? Durable prepare and decision records, recovery, and a database commit protocol.

### 03 — Create a database and sample collection

**Aim:** Create `lab03_college` with a `students` collection and three student documents. The shared setup script covers the MongoDB installation part of this exercise.

| Relational term | MongoDB equivalent |
|---|---|
| Table | Collection |
| Row | Document |
| Column | Field |
| Primary key | `_id` |

**Algorithm and commands:** `getSiblingDB()` selects the database. `createCollection()` creates the collection if needed. `insertMany()` adds the three example documents. `getCollectionNames()`, `find()`, and `countDocuments()` show what was created.

**Expected output:** Database `lab03_college`, collection `students`, and three sample documents: Arun (CS), Priya (ECE), and Kumar (IT).

**Compass:** Open `lab03_college.students`. Expand a document to see `_id`, `name`, `department`, and `age`.

**Result:** The database and collection were created and the three sample documents were verified.

**Viva**

1. What contains collections? A database.
2. What is a document? A record made up of fields and values.
3. What format does MongoDB use to store documents? BSON.
4. What is `_id` used for? It uniquely identifies a document within its collection.
5. Does selecting a new database persist it immediately? No. Creating a collection or writing data makes it exist on the server.

### 04 — CRUD operations

**Aim:** Create, read, update, and delete documents using a student marks register.

| Step | Commands | Expected result |
|---|---|---|
| Create | `insertOne()`, `insertMany()` | Arun 80, Priya 90, Kumar 75 |
| Read | `find()`, `findOne()` | All three records; roll number 101 returns Arun |
| Update | `updateOne()` with `$set` | Arun's marks become 95 |
| Delete | `deleteOne()` | Kumar is removed; Arun 95 and Priya 90 remain |

**Compass:** Open `lab04_crud.students`. Confirm that roll 101 has `marks: 95` and roll 103 is absent.

**Result:** All four CRUD operations were performed and the remaining documents verified.

**Viva**

1. What does CRUD stand for? Create, Read, Update, Delete.
2. How does `findOne()` differ from `find()`? It returns one matching document or `null`; `find()` returns a cursor.
3. What does `$set` do? It assigns a value to a field while keeping other fields.
4. Why use `_id` in the update and delete filters? It identifies the intended record uniquely.
5. How can you tell whether a deletion succeeded? Inspect `deletedCount` and query the collection to confirm.

## Troubleshooting

| Symptom | What to check |
|---|---|
| PowerShell blocks the manual command | If Windows marked the trusted script as downloaded, open `Installation\Scripts` and use the script's **Properties → Unblock**. On managed PCs, follow the college's execution policy. |
| Setup says an installer is missing or reports a failed download | Copy the exact file into `Installation\Installers`, or retry from an internet-connected PC. |
| Installer fails its checksum | Replace the file with the official download of the exact listed version. |
| Launcher says `mongosh.exe` was not found | Run setup, then open a new terminal if using the manual command. |
| `ECONNREFUSED` when running an exercise | Check that the `MongoDB` service is running in Windows **Services** and the server listens on local port `27017`. |
| Compass shows no lab databases | Connect to the local URI, run the exercise, then refresh the list. |
| Windows Installer returns an error code | Check the daily log printed at the end of setup for MSI diagnostics. If setup requests a restart, restart and run it again. |
