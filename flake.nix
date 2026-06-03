{
  description = "Cardea — variabili d'ambiente come teoria dell'ordine, in Agda";

  inputs = {
    nixpkgs.url = "https://flakehub.com/f/NixOS/nixpkgs/0.2511.912939";
    piforge = {
      url  = "github:avit-io/piforge";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, piforge }:
    let
      system = "x86_64-linux";
      pkgs   = nixpkgs.legacyPackages.${system};

      # La libreria, come derivazione Nix. include: src per rispettare il
      # layout del progetto (i moduli stanno tutti in src/).
      cardeaLib = pkgs.stdenv.mkDerivation {
        name      = "cardea-agda-lib";
        src       = builtins.path { path = ./.; name = "cardea-src"; };
        dontBuild = true;
        installPhase = ''
          mkdir -p $out
          cp -r src $out/
          cat > $out/cardea.agda-lib <<EOF
          name: cardea
          include: $out/src
          depend: standard-library
          EOF
        '';
      };

      # Brief: Agda 2.7.x + standard-library 2.x.
      # piforge.v27 → Agda 2.7.0.1 + stdlib 2.1.1.
      stdlib27 = piforge.packages.${system}."stdlib-27";

      # Agda 2.x scrive _build/ risalendo dal sorgente fino al .agda-lib più
      # vicino. Se quel file è nello store → EROFS. Soluzione: copiare le
      # librerie in una dir scrivibile locale. Stessa strategia di
      # wrapAgda in piforge — e identica a quella di agdovana.
      copyStdlib = ''
        _cache="''${XDG_CACHE_HOME:-$HOME/.cache}/piforge"
        _stdlib="$_cache/stdlib-2.1.1"
        if [ ! -d "$_stdlib" ]; then
          echo "cardea: copying stdlib 2.1.1 to $_stdlib (one-time setup)..." >&2
          mkdir -p "$_stdlib"
          cp -r ${stdlib27}/. "$_stdlib/"
          chmod -R u+w "$_stdlib"
        fi
      '';

      # Copia scrivibile della libreria cardea, per i consumer.
      # include: . per evitare che agda risalga allo store cercando un .agda-lib.
      copyCardea = ''
        _crd="$_cache/cardea-src"
        if [ ! -d "$_crd" ]; then
          echo "cardea: copying Cardea library to $_crd (one-time setup)..." >&2
          mkdir -p "$_crd"
          cp -r ${cardeaLib}/. "$_crd/"
          chmod -R u+w "$_crd"
          printf 'name: cardea\ninclude: src\ndepend: standard-library\n' \
            > "$_crd/cardea.agda-lib"
        fi
      '';

    in
    {
      packages.${system} = {
        lib     = cardeaLib;
        default = cardeaLib;
      };

      # Sviluppo di Cardea stesso: serve solo la stdlib;
      # il cardea.agda-lib locale viene trovato per traversal della dir.
      devShells.${system}.default = piforge.lib.agda.mkShell {
        inherit pkgs;
        version = "v27";
        useRuntimeLibraries = true;
        extraPackages = with pkgs; [ watchexec ];
        shellHook = copyStdlib + ''
          mkdir -p "$_cache/cardea-dev"
          printf '%s\n' "$_stdlib/standard-library.agda-lib" \
            > "$_cache/cardea-dev/libraries"
          export AGDA_DIR="$_cache/cardea-dev"
        '';
      };

      # API per i consumer: una devShell con Agda + stdlib + cardea già in scope.
      lib.mkShell = { pkgs, extraPackages ? [], shellHook ? "" }:
        piforge.lib.agda.mkShell {
          inherit pkgs;
          version = "v27";
          useRuntimeLibraries = true;
          extraPackages = with pkgs; [ watchexec ] ++ extraPackages;
          shellHook = copyStdlib + copyCardea + ''
            mkdir -p "$_cache/cardea-lib"
            printf '%s\n%s\n' \
              "$_stdlib/standard-library.agda-lib" \
              "$_crd/cardea.agda-lib" \
              > "$_cache/cardea-lib/libraries"
            export AGDA_DIR="$_cache/cardea-lib"
          '' + shellHook;
        };
    };
}
