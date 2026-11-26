import Foundation

func check(_ condition: @autoclosure () -> Bool, _ label: String) {
  if !condition() { fatalError("Adaptive context: " + label) }
}

var memory = AdaptiveDialogueMemory()
for i in 0..<24 { _ = memory.observe("LUCIA: line \(i) with the getaway car", at: Double(i)) }
let next = memory.observe("JASON: Is the car ready?", at: 24)
check(next.prior.count == 20, "bounded memory")
check(!next.prior.contains(where: { $0.contains("line 0 ") }), "eviction")
let prompt = next.prompt(input: "Is the car ready?", recentCount: 6)
check(prompt.contains("line 23 "), "newest retained")
check(prompt.contains("JASON:"), "source speaker preserved")
check(!prompt.contains("Arabic:"), "no previous model answers")
let zero = next.prompt(input: "Is the car ready?", recentCount: 0)
check(!zero.contains("EARLIER ENGLISH"), "remote zero disables prior history")
let small = next.prompt(input: "Is the car ready?", recentCount: 6, budget: 60)
check(small.contains("line 23 "), "budget newest first")
let repeatLine = memory.observe("JASON: Is the car ready?", at: 25)
check(!repeatLine.prior.contains("JASON: Is the car ready?"), "no duplicate on retry")
let older = AdaptiveDialogueContext(prior: ["LUCIA: Hide the passport.", "Fine.", "Okay.", "Sure."], original: "Where is the passport?")
check(older.prompt(input: "Where is the passport?", recentCount: 2).contains("Hide the passport"), "relevant older context")
let clean = memory.observe("New scene", at: 210)
check(clean.prior.isEmpty, "inactivity reset")
memory.reset()
check(memory.observe("Fresh session", at: 211).prior.isEmpty, "explicit reset")
let turn = next.forTurn("LUCIA: Go!", earlier: ["JASON: Wait."])
check(turn.prior.last == "JASON: Wait.", "earlier turn available")
check(AdaptiveDialogueContext.current == nil, "no leaked context")
AdaptiveDialogueContext.withValue(next) {
  check(AdaptiveDialogueContext.current?.original == next.original, "thread context")
  AdaptiveDialogueContext.withValue(turn) {
    check(AdaptiveDialogueContext.current?.original == turn.original, "nested context")
  }
  check(AdaptiveDialogueContext.current?.original == next.original, "restored context")
}
check(AdaptiveDialogueContext.current == nil, "cleared context")
print("Adaptive context regression tests passed")
