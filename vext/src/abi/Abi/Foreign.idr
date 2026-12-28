-- SPDX-License-Identifier: MPL-2.0
-- Copyright (c) Jonathan D.A. Jewell <j.d.a.jewell@open.ac.uk>
--
-- Vext Foreign Function Interface Declarations
--
-- The Zig side does not export these symbols yet: its source still has an
-- unfilled template placeholder where the symbol prefix belongs. Nothing has
-- been linked or run.
--
-- NOTE: This Foreign.idr needs per-component customization for the
-- vext verifiable communications protocol. It should define FFI
-- functions for:
--   - vext_init / vext_free
--   - vext_create_message / vext_verify_message
--   - vext_sign / vext_verify_signature
--
-- Of these, only vext_init and vext_free are declared below, along with the
-- placeholder vext_process and vext_version.
--
-- Vext is meant to combine Idris2 (types and proofs) and Rust
-- (implementation). This module is the C-compatible bridge between them.
--
-- TODO: Replace with vext-specific types matching the protocol's
-- message, signature, and verification result types.

module Abi.Foreign

import Abi.Types
import Abi.Layout

%default total

--------------------------------------------------------------------------------
-- Library Lifecycle
--------------------------------------------------------------------------------

||| Initialize the vext protocol library
||| Returns a handle to the library instance, or Nothing on failure
export
%foreign "C:vext_init, libvext"
prim__init : PrimIO Bits64

||| Wrapper for library initialization: Nothing if the pointer is null
export
init : IO (Maybe Handle)
init = do
  ptr <- primIO prim__init
  pure (createHandle ptr)

||| Clean up library resources
export
%foreign "C:vext_free, libvext"
prim__free : Bits64 -> PrimIO ()

||| Wrapper for cleanup. The handle value can still be used afterwards;
||| nothing here prevents that.
export
free : Handle -> IO ()
free h = primIO (prim__free (h.ptr))

--------------------------------------------------------------------------------
-- Core Operations (placeholder, needs vext customization)
--------------------------------------------------------------------------------

||| Process protocol message
export
%foreign "C:vext_process, libvext"
prim__process : Bits64 -> Bits32 -> PrimIO Bits32

||| Wrapper, as in the template: `Right ()` on code 0; `Left` on any other
||| known code; an unknown code is reported as `Error`. The code table is
||| Abi.Types.resultCode.
export
process : Handle -> Bits32 -> IO (Either Result ())
process h input = do
  code <- primIO (prim__process h.ptr input)
  pure $ case fromCode code of
    Just Ok => Right ()
    Just r  => Left r
    Nothing => Left Error

--------------------------------------------------------------------------------
-- Version Information
--------------------------------------------------------------------------------

||| Get library version
export
%foreign "C:vext_version, libvext"
prim__version : PrimIO Bits64

||| Get version as string
export
%foreign "support:idris2_getString, libidris2_support"
prim__getString : Bits64 -> String

||| Get version string
export
version : IO String
version = do
  ptr <- primIO prim__version
  pure (prim__getString ptr)
