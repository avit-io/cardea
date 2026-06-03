------------------------------------------------------------------------
-- DeriveEnumEq
-- ============
-- A reflection macro that derives decidable equality on an enumerated
-- datatype (all constructors nullary), using ONLY the standard library
-- and Agda's builtin reflection.
--
-- Usage:
--     data Var : Set where A B C : Var
--     _≟ᵥ_ : DecidableEquality Var
--     _≟ᵥ_ = deriveEnumEq Var
--
-- Strategy: inspect the data type's constructor list, emit a
-- pattern-matching lambda with one clause per ordered pair (cᵢ, cⱼ):
--     cᵢ , cᵢ ↦ yesEq   (= yes refl, via a quotable helper)
--     cᵢ , cⱼ ↦ noEq (λ ())   (for i ≠ j; absurd by no-confusion)
--
-- Note: in stdlib 2.x `Dec` is a record with constructor `_because_`,
-- and `yes`/`no` are PATTERN SYNONYMS — not quotable.  We provide thin
-- top-level helpers `yesEq` / `noEq` that we CAN quote.
------------------------------------------------------------------------

module DeriveEnumEq where

open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit
open import Agda.Builtin.Equality
open import Agda.Builtin.List
open import Agda.Builtin.String
open import Agda.Builtin.Sigma
open import Agda.Builtin.Bool

open import Relation.Nullary using (Dec; yes; no; ¬_)

-- Top-level helpers, exposed only so the macro can `quote` them.
private

  yesEq : ∀ {a} {A : Set a} {x : A} → Dec (x ≡ x)
  yesEq = yes refl

  noEq : ∀ {a} {A : Set a} {x y : A} → ¬ (x ≡ y) → Dec (x ≡ y)
  noEq = no

  _>>=_ : ∀ {a b} {A : Set a} {B : Set b} → TC A → (A → TC B) → TC B
  _>>=_ = bindTC

  -- visible, relevant, ω-quantity argument
  vra : {A : Set} → A → Arg A
  vra = arg (arg-info visible (modality relevant quantity-ω))

  ----------------------------------------------------------------------
  -- bodies for the two kinds of clauses
  ----------------------------------------------------------------------

  -- matching constructors  →  yes refl
  yesBody : Term
  yesBody = def (quote yesEq) []

  -- distinct constructors  →  no λ ()
  --
  -- The absurd lambda is a pat-lam with one absurd-clause taking a
  -- single (inferred-type) equality argument.  Agda resolves the type
  -- from the surrounding `noEq : ¬ (cᵢ ≡ cⱼ) → …` and justifies the
  -- absurd by no-confusion on distinct nullary constructors.
  noBody : Term
  noBody =
    def (quote noEq)
      ( vra (pat-lam
              ( absurd-clause
                  (("e" , vra unknown) ∷ [])
                  (vra (absurd 0) ∷ [])
              ∷ [])
              [])
      ∷ [])

  ----------------------------------------------------------------------
  -- clause construction
  ----------------------------------------------------------------------

  mkClause : Name → Name → Clause
  mkClause cᵢ cⱼ with primQNameEquality cᵢ cⱼ
  ... | true  = clause [] (vra (con cᵢ []) ∷ vra (con cⱼ []) ∷ []) yesBody
  ... | false = clause [] (vra (con cᵢ []) ∷ vra (con cⱼ []) ∷ []) noBody

  _++ᴸ_ : ∀ {ℓ} {A : Set ℓ} → List A → List A → List A
  []       ++ᴸ ys = ys
  (x ∷ xs) ++ᴸ ys = x ∷ (xs ++ᴸ ys)

  buildRow : Name → List Name → List Clause
  buildRow _ []       = []
  buildRow c (d ∷ ds) = mkClause c d ∷ buildRow c ds

  buildAll : List Name → List Name → List Clause
  buildAll []       _  = []
  buildAll (c ∷ cs) ys = buildRow c ys ++ᴸ buildAll cs ys

------------------------------------------------------------------------
-- the macro
------------------------------------------------------------------------

macro
  deriveEnumEq : Term → Term → TC ⊤
  deriveEnumEq (def X _) hole = getDefinition X >>= λ where
    (data-type _ cs) → unify hole (pat-lam (buildAll cs cs) [])
    _                → typeError (strErr "deriveEnumEq: not a data type" ∷ [])
  deriveEnumEq _ _ =
    typeError (strErr "deriveEnumEq: expected a type name" ∷ [])
