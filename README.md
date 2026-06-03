# Cardea

<p align="center">
  <img src="logo.svg" width="160" alt="Cardea — la soglia romana col cardine visibile, divisa nei tre stati del lattice"/>
</p>

> *Prima dies tibi, Carna, datur. dea cardinis haec est:*
> *numine clausa aperit, claudit aperta suo.*
>
> — Ovidio, *Fasti* VI, 101-102

Cardea è la dea romana del **cardine**: del perno su cui ruota la porta,
della soglia. Apre ciò che è chiuso, chiude ciò che è aperto. Le sue
*manus* hanno potere sui passaggi.

Questa libreria formalizza in Agda l'idea che la configurazione di un
microservizio è una soglia: l'insieme delle variabili d'ambiente può
essere **parziale**, **completo**, o **chiuso** — e la transizione tra
questi stati segue *un'unica* legge, la **monotonia**.

---

## L'idea, in una riga

Un *environment* è una **mappa monotona** dal reticolo dei possibili
insiemi di variabili (l'insieme potenza di V, ordinato per ⊆) al
reticolo dei tre stati:

```
partial  ⊑  complete  ⊑  closed
```

`complete` significa "contiene una facet dichiarata".
`closed`   significa "contiene una combinazione vietata" (ed è top: chi
            entra non esce).
`partial`  è tutto il resto.

`complete` e `closed` sono **insiemi superiormente chiusi** (filtri) nel
reticolo potenza — e questo rende la monotonia un *teorema*, dimostrato
una volta sola per *ogni* environment. Mai un obbligo per dichiarazione.

> *Numine clausa aperit, claudit aperta suo.*

Cardea apre ciò che è chiuso (un sottoinsieme `partial` può diventare
`complete` aggiungendo variabili) e chiude ciò che è aperto (aggiungere
una variabile vietata porta a `closed`, da cui non si esce più).
La monotonia è il *numen* della dea.

---

## Scrivere un environment

Niente bitmask, niente `Vec Bool n`, niente `Fin` esposti. Una
dichiarazione si legge come un'espressione di reticolo:

```agda
database : Env Var
database = environment
  (facet  (⌜ DB_HOST ⌝ ∧ ⌜ DB_USER ⌝ ∧ ⌜ DB_PASS ⌝))
  (forbid (⌜ DB_HOST ⌝ ∧ ⌜ DEBUG_FLAG ⌝))
```

Le invarianti — *nessuna faccia propria di una facet è un environment
valido*, *le variabili in eccesso non rompono la validità a meno che non
formino una combinazione vietata* — valgono **per calcolo**. Si
verificano con `refl`, mai con prove scritte a mano.

```agda
_ : status database (DB_HOST ∷ DB_USER ∷ DB_PASS ∷ []) ≡ complete
_ = refl

_ : status database (DB_HOST ∷ DB_USER ∷ []) ≡ partial
_ = refl

_ : status noDebugInProd (PROD_KEY ∷ DEBUG_FLAG ∷ []) ≡ closed
_ = refl
```

---

## Vincoli di progetto

1. **Matematica, non plumbing.** Il codice deve leggersi come teoria
   dell'ordine. Niente bitmask, niente indici `Fin` esposti.
2. **Bello da scrivere.** Nessuna prova dentro le dichiarazioni: gli
   invarianti valgono per riduzione, controllati con `refl` solo nei
   test.
3. **Nessuna code generation, nessun YAML, nessun "compilatore" esterno.**
   La riflessione è ammessa solo come meccanismo per derivare
   l'uguaglianza decidibile sui tipi enumerati.
4. **Niente setoidi, a meno che non siano *davvero* necessari.** Le
   facet sono `List V` come *rappresentanti*; tutto passa per ⊆, che è
   cieco a ordine e duplicati. Se serve la canonizzazione (per il
   merge), si introduce un `norm : List V → List V` e un lemma di
   invarianza — non un `Setoid`, non un tipo quoziente.

---

## Toolchain

Agda **2.7.0.1** + standard-library **2.1.1**, via
[piforge](https://github.com/avit-io/piforge). Il flake espone:

| Output                | Contenuto                                              |
|-----------------------|--------------------------------------------------------|
| `packages.lib`        | la libreria Agda come derivazione Nix                  |
| `packages.default`    | idem                                                   |
| `devShells.default`   | shell per sviluppare Cardea (Agda + stdlib + watchexec)|
| `lib.mkShell`         | shell per i consumer (Agda + stdlib + cardea in scope) |

### Uso come libreria

```nix
# flake.nix del tuo progetto
inputs.cardea.url = "github:tuonome/cardea";
inputs.cardea.inputs.nixpkgs.follows = "nixpkgs";

devShells.x86_64-linux.default =
  inputs.cardea.lib.mkShell {
    pkgs = nixpkgs.legacyPackages.x86_64-linux;
  };
```

```
# mio-progetto.agda-lib
name: mio-progetto
include: .
depend: standard-library cardea
```

### Uso come sviluppatore di Cardea

```bash
nix develop
agda src/Cardea.agda
```

---

## Struttura del progetto

```
cardea/
├── src/
│   ├── Cardea.agda                # la teoria: status lattice, mono, surface syntax
│   ├── Example.agda               # esempio con uguaglianza decidibile a mano
│   ├── DeriveEnumEq.agda          # macro reflection per derivare _≟_ sui tipi enumerati
│   ├── ExampleDeriveByHand.agda   # esempio con la macro — stato finale preferito
│   └── ExampleDerived.agda        # alternativa via agda-stdlib-classes
├── cardea.agda-lib
└── flake.nix
```

---

## Roadmap

- [x] **Green build.** `Cardea.agda` e `Example.agda` typecheckano su
      Agda 2.7.0.1 + stdlib 2.1.1.
- [x] **Uguaglianza derivata.** `deriveEnumEq` compila, e
      `ExampleDeriveByHand.agda` typecheckа senza casi scritti a mano.
- [ ] **Livello microservice.** Un servizio dichiara l'environment che
      richiede; la dichiarazione è ben formata sse la configurazione
      richiesta computa a `complete`.
- [ ] **Facet come rappresentanti** (solo quando servirà davvero):
      `norm : List V → List V` e una `_≋?_` decidibile derivata da
      `_⊆?_` nei due versi. Niente setoidi, niente quoziente. Si fa
      quando `_⊔_` richiederà dedup canonica delle facet.
- [ ] **Più avanti** (non iniziare senza richiesta): merge non banale
      di environment via `_⊔_`, filtrazione temporale K₀ ↪ K₁ ↪ … con
      la seconda monotonia `E ⊑ F → status E s ⊑ status F s`,
      emitter Terraform/Key-Vault dalla lista delle facet.

---

## Sulla scelta del nome

Cardea apre e chiude soglie. In Ovidio è la dea che, *cum pignore*,
riceve da Giano il dominio sui cardini. È invocata sulle porte di casa
per tenere fuori ciò che fa male a chi sta dentro — la metafora si
estende senza forzature alle variabili d'ambiente di un servizio:
quelle che mancano lasciano una soglia *aperta*, quelle vietate la
*chiudono* in modo definitivo, e l'ordine tra i due stati è
naturalmente monotono.

> *«Cum Iano clusit aperta, aperit clusa.»*
> Con Giano chiude l'aperto, apre il chiuso.

---

## Licenza

MIT.
