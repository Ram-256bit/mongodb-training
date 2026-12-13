# Distributed Database Systems and NoSQL Lab — Exercises 01–04

Periyar University, Semester II, Practical III. See [the syllabus, PDF page 49 (printed page 61)](https://www.periyaruniversity.ac.in/Documents/2026/syllabus/affillated/pg/science/17.pdf#page=49).

## 1. Install MongoDB on each lab computer

Use **Windows 11 x64** on an Intel or AMD computer. The setup installs MongoDB Community Server as the `MongoDB` Windows service, MongoDB Shell (`mongosh`), and MongoDB Compass. The exercises connect to the local server on `127.0.0.1:27017`.

Open **Windows PowerShell → Run as administrator**, go to the `MongoDB_Training` folder, and run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\Installation\Install_MongoDB.ps1
```

### Prepare an offline or USB copy

On an internet-connected computer, run this command from the package root. Download-only mode does not require administrator access and does not install anything.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File .\Installation\Install_MongoDB.ps1 -DownloadOnly
```

Copy the entire folder, including `Installation\Installers`, to each lab computer. Then run the normal installation command there. You can also put the following official files in `Installation\Installers` yourself. Keep their exact filenames.

| Component | Installer |
|---|---|
| MongoDB Community Server | [mongodb-windows-x86_64-8.0.26-signed.msi](https://fastdl.mongodb.org/windows/mongodb-windows-x86_64-8.0.26-signed.msi) |
| MongoDB Shell | [mongosh-2.14.4-x64.msi](https://downloads.mongodb.com/compass/mongosh-2.14.4-x64.msi) |
| MongoDB Compass | [mongodb-compass-1.53.4-win32-x64.msi](https://downloads.mongodb.com/compass/mongodb-compass-1.53.4-win32-x64.msi) **or** [mongodb-compass-1.53.4-win32-x64.exe](https://downloads.mongodb.com/compass/mongodb-compass-1.53.4-win32-x64.exe) |

Setup uses compatible installed software first, then a matching local installer. It downloads only a missing package and keeps it for reuse. A missing package needs internet access and a writable `Installers` folder. Setup stops if a local file fails its checksum. Compass defaults to the **MSI** for machine-wide installation; the **EXE** is used if it is the only Compass package provided and installs for the Windows account running setup.

## 2. Run and teach the exercises

Double-click an `ExNN_Run.bat` file in `Lab_Exercises`. Open the matching `.js` file in a text editor to explain the program. For a manual demonstration from the package root:

```powershell
mongosh.exe "mongodb://127.0.0.1:27017/" --norc --quiet --file ".\Lab_Exercises\Ex01_Horizontal_Fragmentation.js"
```

Each exercise can run independently. On reruns, the programs reset their reserved sample IDs inside their own lab collections. Open Compass, connect to `mongodb://127.0.0.1:27017/`, and refresh the database list after running an exercise.

For beginners, a useful teaching order is **03 → 04 → 01 → 02**.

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
| PowerShell blocks the script | If Windows marked the trusted script as downloaded, use its **Properties → Unblock** or run `Unblock-File .\Installation\Install_MongoDB.ps1`. On managed PCs, follow the college's execution policy. |
| Setup says an installer is missing or reports a failed download | Copy the exact file into `Installation\Installers`, or retry from an internet-connected PC. |
| Installer fails its checksum | Replace the file with the official download of the exact listed version. |
| Launcher says `mongosh.exe` was not found | Run setup, then open a new terminal if using the manual command. |
| `ECONNREFUSED` when running an exercise | Check that the `MongoDB` service is running in Windows **Services** and the server listens on local port `27017`. |
| Compass shows no lab databases | Connect to the local URI, run the exercise, then refresh the list. |
| Windows Installer returns an error code | Setup prints the location of the MSI log. If it requests a restart, restart and run setup again. |
