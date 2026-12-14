/*
Experiment 03: Create a MongoDB Database and Collection
Aim: Use the installed MongoDB server to create a database and sample collection.
Theory: A database contains collections, and collections contain BSON documents.
Algorithm: Select the database, create the collection, insert students, and read them back.
Expected output: Database lab03_college, collection students, three sample documents.
Result: The database and collection contain the expected student records.
*/

const college = db.getSiblingDB("lab03_college");
const students = [
  { _id: 101, name: "Arun", department: "CS", age: 21 },
  { _id: 102, name: "Priya", department: "ECE", age: 22 },
  { _id: 103, name: "Kumar", department: "IT", age: 21 }
];
const sample = { _id: { $in: students.map(student => student._id) } };

print("=== EXPERIMENT 03: CREATE A DATABASE AND COLLECTION ===");
print(`\nSTEP 1: Select database ${college.getName()} and create the students collection`);
if (!college.getCollectionNames().includes("students")) {
  college.createCollection("students");
}

print("\nSTEP 2: Insert three sample student documents");
college.students.deleteMany(sample);
college.students.insertMany(students);

print("\nSTEP 3: Display collections and sample documents");
printjson(college.getCollectionNames().sort());
const savedStudents = college.students.find(sample).sort({ _id: 1 }).toArray();
printjson(savedStudents);

const sampleCount = college.students.countDocuments(sample);
print(`Sample document count: ${sampleCount}`);
print(`Total documents in students: ${college.students.countDocuments({})}`);
const matchesSample = savedStudents.length === students.length &&
  savedStudents.every((student, index) =>
    student._id === students[index]._id &&
    student.name === students[index].name &&
    student.department === students[index].department &&
    student.age === students[index].age
  );
if (sampleCount !== students.length || !matchesSample) {
  throw new Error("The saved student documents did not match the sample data.");
}
print("RESULT: The students collection contains all three sample documents.");
