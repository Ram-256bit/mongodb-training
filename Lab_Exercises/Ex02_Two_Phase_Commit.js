/*
Experiment 02: Two-Phase Commit
Aim: Simulate a coordinator and two database participants.
Theory: In phase 1, participants prepare and vote. In phase 2, the coordinator
         commits only if all participants vote YES; otherwise it aborts.
Algorithm: Seed two accounts, prepare a debit and a credit, then commit or abort.
Expected output: COMMIT leaves balances 900 and 600; ABORT leaves 1000 and 500.
Result: The two scenarios illustrate unanimous commit and a participant veto.
*/

const nodeA = db.getSiblingDB("lab02_node_a").accounts;
const nodeB = db.getSiblingDB("lab02_node_b").accounts;
const amount = 100;

function demonstrateTransfer(scenario, nodeBReady) {
  const account = { _id: scenario };

  // Each scenario has its own sample documents so both outcomes remain visible.
  nodeA.replaceOne(account, { _id: scenario, name: "Arun", balance: 1000 }, { upsert: true });
  nodeB.replaceOne(account, { _id: scenario, name: "Priya", balance: 500 }, { upsert: true });
  const beforeA = nodeA.findOne(account).balance;
  const beforeB = nodeB.findOne(account).balance;

  print(`\nSCENARIO: ${scenario} | Transfer: INR ${amount}`);
  print(`Before: A = ${beforeA}, B = ${beforeB}`);
  print("PHASE 1 - PREPARE: The coordinator asks both nodes to vote.");

  // In this simulation, prepared balances are held in memory until the decision.
  const pendingA = beforeA >= amount ? beforeA - amount : null;
  const pendingB = nodeBReady ? beforeB + amount : null;
  const voteA = pendingA !== null;
  const voteB = pendingB !== null;
  print(`  Node A: ${voteA ? "YES (debit prepared)" : "NO (insufficient balance)"}`);
  print(`  Node B: ${voteB ? "YES (credit prepared)" : "NO (credit unavailable)"}`);

  print("PHASE 2 - DECISION");
  if (voteA && voteB) {
    print("  Coordinator -> both nodes: COMMIT");
    // These are separate writes on a standalone server, not an atomic transaction.
    const debit = nodeA.updateOne(account, { $set: { balance: pendingA } });
    const credit = nodeB.updateOne(account, { $set: { balance: pendingB } });
    if (debit.modifiedCount !== 1 || credit.modifiedCount !== 1) {
      throw new Error("A simulated participant did not apply its prepared change.");
    }
  } else {
    print("  Coordinator -> both nodes: ABORT (discard pending changes)");
  }

  const afterA = nodeA.findOne(account).balance;
  const afterB = nodeB.findOne(account).balance;
  print(`After:  A = ${afterA}, B = ${afterB}, total = ${afterA + afterB}`);
  return [afterA, afterB];
}

print("=== EXPERIMENT 02: TWO-PHASE COMMIT SIMULATION ===");
const [commitA, commitB] = demonstrateTransfer("commit_demo", true);
const [abortA, abortB] = demonstrateTransfer("abort_demo", false);
if (commitA !== 900 || commitB !== 600 || abortA !== 1000 || abortB !== 500) {
  throw new Error("The simulated final balances did not match the expected outcomes.");
}
print("\nRESULT: A unanimous YES committed; a single NO aborted.");
