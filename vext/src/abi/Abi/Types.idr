-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) Jonathan D.A. Jewell <j.d.a.jewell@open.ac.uk>
||| ABI Types for Vext, a verifiable communications protocol
|||
||| Defines the types of the interface for integrity verification,
||| feed verification, hash chains, and attestation, with their integer codes,
||| followed by the status codes and the library handle used by Abi.Foreign.
|||
||| What the types establish about the hash chain: a `Chain n` holds exactly
||| n links, and `appendIncreases` returns a chain one link longer.
|||
||| Typecheck from the directory above this one:
||| `idris2 --typecheck abi.ipkg`.

module Abi.Types

import Data.Bits
import Data.So
import Data.Vect
import Decidable.Equality

%default total

-- ═══════════════════════════════════════════════════════════════════════
-- Core Types
-- ═══════════════════════════════════════════════════════════════════════

||| Verification result
public export
data VerifyResult = Verified | Tampered | Expired | Unknown

||| Vext operation
public export
data Operation
  = VerifyIntegrity     -- Verify message integrity
  | VerifyFeed          -- Verify feed content provenance
  | AppendChain         -- Append to hash chain
  | CreateAttestation   -- Create attestation document
  | CheckAttestation    -- Verify an attestation

||| Hash algorithm used in chains
public export
data HashAlgo = SHA256 | SHA3_256 | BLAKE3

-- ═══════════════════════════════════════════════════════════════════════
-- Hash Chain Length
-- ═══════════════════════════════════════════════════════════════════════

||| A hash chain with known length
public export
data Chain : Nat -> Type where
  Empty : Chain 0
  Link  : (hash : String) -> Chain n -> Chain (S n)

||| Append a hash to a chain. The type says the result is one link longer
||| than the input. The hash is an arbitrary string: nothing here computes it
||| or checks it against the chain.
public export
appendIncreases : (c : Chain n) -> (hash : String) -> Chain (S n)
appendIncreases c hash = Link hash c

-- ═══════════════════════════════════════════════════════════════════════
-- C ABI Integer Codes
-- ═══════════════════════════════════════════════════════════════════════

export
verifyResultToInt : VerifyResult -> Int
verifyResultToInt Verified = 0
verifyResultToInt Tampered = 1
verifyResultToInt Expired  = 2
verifyResultToInt Unknown  = 3

export
operationToInt : Operation -> Int
operationToInt VerifyIntegrity   = 0
operationToInt VerifyFeed        = 1
operationToInt AppendChain       = 2
operationToInt CreateAttestation = 3
operationToInt CheckAttestation  = 4

export
hashAlgoToInt : HashAlgo -> Int
hashAlgoToInt SHA256   = 0
hashAlgoToInt SHA3_256 = 1
hashAlgoToInt BLAKE3   = 2

--------------------------------------------------------------------------------
-- Platform Model
--------------------------------------------------------------------------------

||| Target platforms for the FFI bridge
public export
data Platform = Linux | MacOS | Windows | WASM | RISCV

||| Pointer size in bits per platform
public export
ptrSize : Platform -> Nat
ptrSize Linux = 64
ptrSize MacOS = 64
ptrSize Windows = 64
ptrSize WASM = 32
ptrSize RISCV = 64

||| The platform these definitions assume. It is fixed, not detected.
public export
thisPlatform : Platform
thisPlatform = Linux -- fixed by hand

--------------------------------------------------------------------------------
-- Core Types
--------------------------------------------------------------------------------

||| Status codes for FFI calls: the reference table of five.
||| ok = 0, error = 1, invalid_param = 2, out_of_memory = 3, null_pointer = 4,
||| the same order as `Result = enum(c_int)` in the project's Zig source.
public export
data Result = Ok | Error | InvalidParam | OutOfMemory | NullPointer

||| The C integer each constructor crosses the seam as. The Zig enum is
||| `enum(c_int)`, a 32-bit C `int`, so the code is 32 bits wide, not Idris's
||| 64-bit `Int`. Every code here is non-negative, so `Bits32` carries the
||| same bit pattern; a negative C code reads as a large `Bits32` and decodes
||| to `Nothing`.
public export
resultCode : Result -> Bits32
resultCode Ok = 0
resultCode Error = 1
resultCode InvalidParam = 2
resultCode OutOfMemory = 3
resultCode NullPointer = 4

||| Decode a C integer from the seam. Anything outside the table is Nothing:
||| the caller decides what an unknown code means, never this module.
public export
fromCode : Bits32 -> Maybe Result
fromCode 0 = Just Ok
fromCode 1 = Just Error
fromCode 2 = Just InvalidParam
fromCode 3 = Just OutOfMemory
fromCode 4 = Just NullPointer
fromCode _ = Nothing

||| The code table round-trips: decoding what we encode gives back the
||| constructor. This is the Idris2 half of the seam's code table; the Zig
||| half is the enum literal in ffi/zig/src/main.zig. The two are not checked
||| against each other here.
export
fromCodeResultCode : (r : Result) -> fromCode (resultCode r) = Just r
fromCodeResultCode Ok = Refl
fromCodeResultCode Error = Refl
fromCodeResultCode InvalidParam = Refl
fromCodeResultCode OutOfMemory = Refl
fromCodeResultCode NullPointer = Refl

||| `Just` is injective (local, so the proof below needs no extra import).
justInjective : {0 x, y : a} -> Just x = Just y -> x = y
justInjective Refl = Refl

||| No two constructors share a code: the table is injective. Derived from the
||| round trip alone, so it needs no reasoning about primitive integers.
export
resultCodeInjective : (a, b : Result) -> resultCode a = resultCode b -> a = b
resultCodeInjective a b prf =
  justInjective (trans (sym (fromCodeResultCode a))
                       (trans (cong fromCode prf) (fromCodeResultCode b)))

||| Results are decidably equal (table generated, one clause per pair)
public export
implementation DecEq Result where
  decEq Ok Ok = Yes Refl
  decEq Ok Error = No (\case Refl impossible)
  decEq Ok InvalidParam = No (\case Refl impossible)
  decEq Ok OutOfMemory = No (\case Refl impossible)
  decEq Ok NullPointer = No (\case Refl impossible)
  decEq Error Ok = No (\case Refl impossible)
  decEq Error Error = Yes Refl
  decEq Error InvalidParam = No (\case Refl impossible)
  decEq Error OutOfMemory = No (\case Refl impossible)
  decEq Error NullPointer = No (\case Refl impossible)
  decEq InvalidParam Ok = No (\case Refl impossible)
  decEq InvalidParam Error = No (\case Refl impossible)
  decEq InvalidParam InvalidParam = Yes Refl
  decEq InvalidParam OutOfMemory = No (\case Refl impossible)
  decEq InvalidParam NullPointer = No (\case Refl impossible)
  decEq OutOfMemory Ok = No (\case Refl impossible)
  decEq OutOfMemory Error = No (\case Refl impossible)
  decEq OutOfMemory InvalidParam = No (\case Refl impossible)
  decEq OutOfMemory OutOfMemory = Yes Refl
  decEq OutOfMemory NullPointer = No (\case Refl impossible)
  decEq NullPointer Ok = No (\case Refl impossible)
  decEq NullPointer Error = No (\case Refl impossible)
  decEq NullPointer InvalidParam = No (\case Refl impossible)
  decEq NullPointer OutOfMemory = No (\case Refl impossible)
  decEq NullPointer NullPointer = Yes Refl

||| Opaque handle for library resources
||| Invariant: Handle pointer must be non-null
public export
record Handle where
  constructor MkHandle
  ptr : Bits64
  0 prf : So (ptr /= 0)

||| Returns Nothing if pointer is null
public export
createHandle : Bits64 -> Maybe Handle
createHandle 0 = Nothing
createHandle ptr = case decSo (ptr /= 0) of
  Yes p => Just (MkHandle ptr p)
  No _ => Nothing

--------------------------------------------------------------------------------
-- C-Types Mapping
--------------------------------------------------------------------------------

||| Tagged types for C-FFI boundary
public export
data CType = CInt | CUInt | CLong | CULong | CPtrType

||| Pointer type for platform
public export
CPtr : Platform -> CType -> Type
CPtr p _ = Bits64 -- always 64 bits, whatever the platform
