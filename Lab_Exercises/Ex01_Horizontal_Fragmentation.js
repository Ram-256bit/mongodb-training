/*
Experiment 01: Horizontal Data Fragmentation
Aim: Split student records into two collections and reconstruct the original list.
Theory: Horizontal fragmentation divides rows by a rule while keeping the same fields.
Algorithm: Display the input, split by department, store each fragment, and union them.
Expected output: Three CS records, three ECE records, and roll numbers 101-106 in the union.
Result: The two fragments reconstruct the original dataset.
*/

const lab = db.getSiblingDB("lab01_fragmentation");
const students = [
  { _id: 101, name: "Arun", department: "CS" },
  { _id: 102, name: "Priya", department: "ECE" },
  { _id: 103, name: "Kumar", department: "CS" },
  { _id: 104, name: "Divya", department: "ECE" },
  { _id: 105, name: "Ravi", department: "CS" },
  { _id: 106, name: "Meena", department: "ECE" }
];
const sample = { _id: { $in: students.map(student => student._id) } };

print("=== EXPERIMENT 01: HORIZONTAL FRAGMENTATION ===");
print("\nSTEP 1: Original student records (_id is the roll number)");
printjson(students);

print("\nSTEP 2: Split by department and store the two fragments");
const csStudents = students.filter(student => student.department === "CS");
const eceStudents = students.filter(student => student.department === "ECE");

// Reset the reserved sample IDs so this exercise can be run again.
lab.students_cs.deleteMany(sample);
lab.students_ece.deleteMany(sample);
lab.students_cs.insertMany(csStudents);
lab.students_ece.insertMany(eceStudents);

print("CS fragment:");
printjson(lab.students_cs.find(sample).sort({ _id: 1 }).toArray());
print("ECE fragment:");
printjson(lab.students_ece.find(sample).sort({ _id: 1 }).toArray());

print("\nSTEP 3: Reconstruct the student list with $unionWith");
const reconstructed = lab.students_cs.aggregate([
  { $match: sample },
  { $unionWith: { coll: "students_ece", pipeline: [{ $match: sample }] } },
  { $sort: { _id: 1 } }
]).toArray();
printjson(reconstructed);

const matchesOriginal = reconstructed.length === students.length &&
  reconstructed.every((student, index) =>
    student._id === students[index]._id &&
    student.name === students[index].name &&
    student.department === students[index].department
  );
if (!matchesOriginal) {
  throw new Error("The fragments did not reconstruct the original dataset.");
}
print("RESULT: All six original records were reconstructed.");
