------------------------------------------------------------------------
-- ExampleDeriveByHand.agda  —  for Agda 2.7 + stdlib 2.x
-- ====================================================================
--
-- Same example as Example.agda, but the decidable equality on Var is
-- produced by our OWN reflection macro (DeriveEnumEq) — no external
-- libraries, only the standard library.
--
-- NOT machine-checked in the authoring session (Agda 2.6.3 there);
-- intended to be compiled locally on Agda 2.7 + stdlib 2.x. If the macro
-- needs a tweak, see the notes in DeriveEnumEq.agda.
------------------------------------------------------------------------

module ExampleDeriveByHand where

open import Relation.Binary.PropositionalEquality using (_≡_; refl)
open import Relation.Binary using (DecidableEquality)
open import Data.List using (List; []; _∷_)

open import DeriveEnumEq using (deriveEnumEq)

------------------------------------------------------------------------
-- Variables — and equality derived in ONE line by our macro.
------------------------------------------------------------------------

data Var : Set where
  DB_HOST DB_USER DB_PASS PROD_KEY DEBUG_FLAG : Var

_≟ᵥ_ : DecidableEquality Var
_≟ᵥ_ = deriveEnumEq Var          -- the 25 lines of boilerplate, generated

------------------------------------------------------------------------
-- Instantiate Cardea and declare environments exactly as before.
------------------------------------------------------------------------

open import Cardea Var _≟ᵥ_

database : Env
database = facet (⌜ DB_HOST ⌝ ∧ ⌜ DB_USER ⌝ ∧ ⌜ DB_PASS ⌝)

noDebugInProd : Env
noDebugInProd = forbid (⌜ PROD_KEY ⌝ ∧ ⌜ DEBUG_FLAG ⌝)

-- invariants hold by computation
_ : status database (DB_HOST ∷ DB_USER ∷ DB_PASS ∷ []) ≡ complete
_ = refl

_ : status database (DB_HOST ∷ DB_USER ∷ []) ≡ partial
_ = refl

_ : status noDebugInProd (PROD_KEY ∷ DEBUG_FLAG ∷ []) ≡ closed
_ = refl
