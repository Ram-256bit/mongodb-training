/*
Experiment 04: MongoDB CRUD Operations
Aim: Insert, read, update, and delete student documents.
Theory: CRUD stands for Create, Read, Update, and Delete.
Algorithm: Insert three students, find them, update Arun's marks, then delete Kumar.
Expected output: Arun has 95 marks, Priya has 90, and Kumar is no longer present.
Result: All four CRUD operations were demonstrated.
*/

const students = db.getSiblingDB("lab04_crud").students;
const sample = { _id: { $in: [101, 102, 103] } };

print("=== EXPERIMENT 04: CRUD OPERATIONS ===");
// Reset only the reserved IDs used by this exercise.
students.deleteMany(sample);

print("\nSTEP 1 - CREATE: Insert three students");
students.insertOne({ _id: 101, name: "Arun", marks: 80 });
students.insertMany([
  { _id: 102, name: "Priya", marks: 90 },
  { _id: 103, name: "Kumar", marks: 75 }
]);
print(`Sample documents inserted: ${students.countDocuments(sample)}`);

print("\nSTEP 2 - READ: Show all sample students, then find roll number 101");
printjson(students.find(sample).sort({ _id: 1 }).toArray());
printjson(students.findOne({ _id: 101 }));

print("\nSTEP 3 - UPDATE: Set Arun's marks to 95");
const update = students.updateOne({ _id: 101 }, { $set: { marks: 95 } });
print(`Documents updated: ${update.modifiedCount}`);
printjson(students.find(sample).sort({ _id: 1 }).toArray());

print("\nSTEP 4 - DELETE: Remove roll number 103");
const deletion = students.deleteOne({ _id: 103 });
print(`Documents deleted: ${deletion.deletedCount}`);
const remaining = students.find(sample).sort({ _id: 1 }).toArray();
printjson(remaining);

if (update.modifiedCount !== 1 || deletion.deletedCount !== 1 ||
    remaining.length !== 2 || remaining[0]._id !== 101 || remaining[0].marks !== 95 ||
    remaining[1]._id !== 102 || remaining[1].marks !== 90) {
  throw new Error("The final sample records did not match the expected CRUD results.");
}
print("RESULT: All four CRUD operations were performed successfully.");
