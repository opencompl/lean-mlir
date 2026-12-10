import SSA.Projects.SLLVM.Dialect

/-!
# SLLVM memory tests

A `load` reads back what the last `store` to the same bits wrote, and a `store` leaves the bits
outside its range unchanged.
-/

namespace LeanMLIR.SLLVM.MemoryTests

/-- One live, zeroed block of 8 bytes, with id 0. -/
private def mem8 : MemoryState :=
  { mem := (∅ : Std.HashMap BlockId Block).insert ⟨0⟩ (.live { length := 8, bytes := 0#64 }) }

/-- A pointer to byte `o` of block 0. -/
private def at8 (o : Nat) : SLLVM.Ptr := .value { id := ⟨0⟩, offset := BitVec.ofNat 64 o }

/-- Run `prog` on `mem8`; the loaded 32-bit value, or `none` on UB or poison. -/
private def run32 (prog : MemorySSAM (LLVM.IntW 32)) : Option (BitVec 32) :=
  match prog.run mem8 with
  | .value (.value x, _) => some x
  | _ => none

/-- A store at a nonzero offset is read back. -/
private def storeAtOffset : MemorySSAM (LLVM.IntW 32) := do
  store (at8 4) (.value (5#32))
  load (at8 4) 32

/-- A second store to the same bits replaces the first. -/
private def storeTwice : MemorySSAM (LLVM.IntW 32) := do
  store (at8 0) (.value (5#32))
  store (at8 0) (.value (2#32))
  load (at8 0) 32

/-- A store leaves the bits outside its range unchanged. -/
private def storeElsewhere : MemorySSAM (LLVM.IntW 32) := do
  store (at8 0) (.value (7#32))
  store (at8 4) (.value (5#32))
  load (at8 0) 32

/-- A narrower store replaces only its own bytes. -/
private def storeNarrower : MemorySSAM (LLVM.IntW 32) := do
  store (at8 0) (.value (0x11223344#32))
  store (at8 2) (.value (0xffff#16))
  load (at8 0) 32

#guard run32 storeAtOffset == some 5#32
#guard run32 storeTwice == some 2#32
#guard run32 storeElsewhere == some 7#32
#guard run32 storeNarrower == some 0xffff3344#32

end LeanMLIR.SLLVM.MemoryTests
