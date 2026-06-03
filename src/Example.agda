------------------------------------------------------------------------
-- Example: declaring environments with Cardea.
--
-- This file is the AUTHORING surface — what a person actually writes.
-- Note what is absent: no Fin, no bitmasks, no `refl` inside any
-- declaration.  An environment is written as a lattice expression of
-- facets, and its invariants hold by computation.
------------------------------------------------------------------------

module Example where

open import Relation.Binary.PropositionalEquality using (_≡_; refl)
open import Relation.Nullary using (Dec; yes; no)
open import Data.List using (List; []; _∷_)

------------------------------------------------------------------------
-- The variables of our system, as a plain enumerated type.
------------------------------------------------------------------------

data Var : Set where
  DB_HOST DB_USER DB_PASS PROD_KEY DEBUG_FLAG : Var

------------------------------------------------------------------------
-- Decidable equality on Var.
--
-- This is the one piece of boilerplate Cardea requires (it is how set
-- membership is tested).  It is purely mechanical — every "same" pair is
-- `yes refl`, every "different" pair is `no λ ()` — and in practice would
-- be derived automatically.  It is spelled out here so nothing is hidden.
------------------------------------------------------------------------

_≟_ : (x y : Var) → Dec (x ≡ y)
DB_HOST    ≟ DB_HOST    = yes refl
DB_USER    ≟ DB_USER    = yes refl
DB_PASS    ≟ DB_PASS    = yes refl
PROD_KEY   ≟ PROD_KEY   = yes refl
DEBUG_FLAG ≟ DEBUG_FLAG = yes refl
DB_HOST    ≟ DB_USER    = no λ ()
DB_HOST    ≟ DB_PASS    = no λ ()
DB_HOST    ≟ PROD_KEY   = no λ ()
DB_HOST    ≟ DEBUG_FLAG = no λ ()
DB_USER    ≟ DB_HOST    = no λ ()
DB_USER    ≟ DB_PASS    = no λ ()
DB_USER    ≟ PROD_KEY   = no λ ()
DB_USER    ≟ DEBUG_FLAG = no λ ()
DB_PASS    ≟ DB_HOST    = no λ ()
DB_PASS    ≟ DB_USER    = no λ ()
DB_PASS    ≟ PROD_KEY   = no λ ()
DB_PASS    ≟ DEBUG_FLAG = no λ ()
PROD_KEY   ≟ DB_HOST    = no λ ()
PROD_KEY   ≟ DB_USER    = no λ ()
PROD_KEY   ≟ DB_PASS    = no λ ()
PROD_KEY   ≟ DEBUG_FLAG = no λ ()
DEBUG_FLAG ≟ DB_HOST    = no λ ()
DEBUG_FLAG ≟ DB_USER    = no λ ()
DEBUG_FLAG ≟ DB_PASS    = no λ ()
DEBUG_FLAG ≟ PROD_KEY   = no λ ()

-- Instantiate the theory at our variable set.
open import Cardea Var _≟_

------------------------------------------------------------------------
-- Declaring environments.  THIS is the surface — read it aloud:
-- "database is the facet made of DB_HOST, DB_USER and DB_PASS together."
------------------------------------------------------------------------

database : Env
database = facet (⌜ DB_HOST ⌝ ∧ ⌜ DB_USER ⌝ ∧ ⌜ DB_PASS ⌝)

-- An environment with two alternative facets — satisfy EITHER:
-- "auth is OAUTH-style (id + secret) OR token-style (a single token)."
-- (Reusing PROD_KEY/DEBUG_FLAG only to avoid declaring more variables.)
auth : Env
auth = facet (⌜ PROD_KEY ⌝)
     ⊔ facet (⌜ DB_HOST ⌝ ∧ ⌜ DB_USER ⌝)

-- A prohibition: these two must never co-occur.
noDebugInProd : Env
noDebugInProd = forbid (⌜ PROD_KEY ⌝ ∧ ⌜ DEBUG_FLAG ⌝)

------------------------------------------------------------------------
-- The invariants hold BY COMPUTATION.
--
-- The lines below are CHECKS (each proved by `refl`) that demonstrate the
-- status map does the right thing.  They are not part of any declaration
-- above — `database` etc. carry no proofs.  `refl` works because `status`
-- literally reduces to the stated value.
------------------------------------------------------------------------

-- the full triangle is a complete (valid) environment
_ : status database (DB_HOST ∷ DB_USER ∷ DB_PASS ∷ []) ≡ complete
_ = refl

-- a proper face is incomplete — the original invariant
_ : status database (DB_HOST ∷ DB_USER ∷ []) ≡ partial
_ = refl

-- harmless extra variables keep it complete (your design decision)
_ : status database (DB_HOST ∷ DB_USER ∷ DB_PASS ∷ PROD_KEY ∷ []) ≡ complete
_ = refl

-- the forbidden pair is closed, and absorbs everything around it
_ : status noDebugInProd (PROD_KEY ∷ DEBUG_FLAG ∷ []) ≡ closed
_ = refl

-- either alternative satisfies `auth`
_ : status auth (PROD_KEY ∷ []) ≡ complete
_ = refl
_ : status auth (DB_HOST ∷ DB_USER ∷ []) ≡ complete
_ = refl
