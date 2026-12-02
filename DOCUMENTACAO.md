# Guia Completo: Ecossistema Den, npins, nh e Como Portar Aplicações para o NixOS

Este documento explica como a sua configuração em `/home/asaph/nixos` funciona por baixo dos panos e ensina passo a passo como trazer qualquer repositório do GitHub ou programa externo (mesmo os que não foram feitos para o Nix) para dentro do seu sistema.

---

## 1. Entendendo a Arquitetura do seu `/home/asaph/nixos`

Sua configuração usa uma arquitetura modular moderna **sem depender de `flake.nix`** na raiz, combinando 5 ferramentas leves:

```mermaid
flowchart LR
    A["npins (npins/sources.json)"] --> B["with-inputs (default.nix)"]
    B --> C["import-tree (modules/**.nix)"]
    C --> D["Den (Aspectos Modulares)"]
    D --> E["NixOS + nix-maid (Dotfiles)"]
```

### 1.1. `npins` (Gerenciador de Dependências / Pinning)
O **npins** substitui o `flake.lock`. Ele guarda no arquivo [sources.json](file:///home/asaph/nixos/npins/sources.json) a revisão exata (commit e hash SHA256) do `nixpkgs` e de qualquer repositório externo que você usa (como `den`, `nix-maid`, `antigravity-nix`).

**Comandos essenciais do `npins` (rodar dentro de `/home/asaph/nixos`):**
```bash
# Listar todos os repositórios fixados (pins)
npins show

# Adicionar um repositório do GitHub (ex: dono/repositorio)
npins add github owner repo --branch main

# Adicionar com um nome personalizado
npins add github owner repo --name meu-pacote

# Atualizar apenas um repositório específico
npins update antigravity-nix

# Atualizar todo o sistema (incluindo o nixpkgs-unstable)
npins update
```

> [!TIP]
> Todo repositório adicionado com `npins add` fica automaticamente disponível no argumento `inputs.<nome>` em qualquer módulo do seu sistema graças ao `with-inputs` configurado em [default.nix](file:///home/asaph/nixos/default.nix).

---

### 1.2. `import-tree` (Importação Automática de Módulos)
No seu [default.nix](file:///home/asaph/nixos/default.nix#L11), a linha:
```nix
modules = [ (inputs.import-tree ./modules) ];
```
faz com que **qualquer arquivo terminado em `.nix` dentro de `/home/asaph/nixos/modules/`** (exceto pastas que começam com `_`, como `_nixos/`) seja importado automaticamente!
- **Para criar um módulo novo:** Basta criar um arquivo `meu-modulo.nix` em qualquer subpasta de `modules/`. Você **não precisa** adicioná-lo manualmente em uma lista `imports = [ ... ]`.
- **Arquivos ignorados pelo `import-tree`:** Pastas com prefixo `_` (como `modules/_nixos/`) não são auto-importadas como módulos do Den — por isso o `configuration.nix` tradicional fica lá dentro e é importado manualmente em [den.nix](file:///home/asaph/nixos/modules/den.nix#L27).

---

### 1.3. `den` (Arquitetura Orientada a Aspectos)
Em vez de espalhar configurações de um mesmo assunto em vários lugares, o **Den** organiza o sistema em **Aspectos** (`den.aspects.<nome>`).

Cada aspecto pode conter:
- **`includes`**: Outros aspectos que vêm juntos quando este aspecto é ativado.
- **`nixos`**: Configurações do sistema operacional NixOS (`services`, `programs`, `environment.systemPackages`, etc.).
- **`os` / `user`**: Configurações atreladas a usuários específicos.

**Exemplo prático de como criar um aspecto novo (`modules/softwares/midia.nix`):**
```nix
{ den, ... }: {
  den.aspects.midia = {
    nixos = { pkgs, ... }: {
      environment.systemPackages = [
        pkgs.mpv
        pkgs.obs-studio
      ];
    };
  };
}
```
Depois, para ativá-lo na sua máquina (`casita`), basta incluí-lo na lista `includes` de `den.aspects.casita` em [den.nix](file:///home/asaph/nixos/modules/den.nix#L14-L22):
```nix
  den.aspects.casita = {
    includes = [
      den.aspects.niri
      den.aspects.apps
      den.aspects.midia # <-- seu novo aspecto!
      # ...
    ];
```

---

### 1.4. `nix-maid` (Gerenciador Leve de Dotfiles)
O **nix-maid** substitui o *Home Manager* de forma muito mais rápida e sem duplicar a avaliação do `nixpkgs`. Ele cria links simbólicos em `/home/asaph` via `systemd-tmpfiles`.

**Como gerenciar arquivos na sua `~/` (`home`) dentro de qualquer aspecto:**
```nix
users.users.asaph.maid.file = {
  # Linkar um arquivo estático que vai para a Nix Store:
  home.".config/meu-app/config.toml".source = ./config.toml;

  # Linkar diretamente para o arquivo editável na sua pasta (edição em tempo real sem rebuild):
  home.".config/meu-app/live.toml".source = "/home/asaph/nixos/modules/meu-app/live.toml";

  # Ou escrever o conteúdo do arquivo diretamente no Nix:
  home.".config/meu-app/settings.ini".text = ''
    [Geral]
    tema = escuro
  '';
};
```

---

### 1.5. `nh` (Nix Helper)
O **nh** substitui comandos longos do `nixos-rebuild` e `nix-collect-garbage`, mostrando uma árvore visual do que está sendo compilado/baixado e uma tabela de diff de versões no final.

Você pode usar tanto o wrapper do Den ([nh.nix](file:///home/asaph/nixos/modules/nh.nix)) quanto o `nh` diretamente:
```bash
# Usando o atalho 'rb' configurado no seu terminal:
rb

# Usando o nh diretamente para aplicar e ver o diff de pacotes:
nh os switch --file /home/asaph/nixos/default.nix -A flake.nixosConfigurations.casita

# Usando o den.sh (wrapper automático do Den + nh):
nix-shell /home/asaph/nixos -A den.sh --run 'casita switch'

# Limpar gerações antigas e pacotes órfãos do /nix/store (mantendo os últimos 5 dias):
nh clean all --keep-since 5d --keep 3
```

---

## 2. Como Portar Repositórios do GitHub para o Nix

Quando você encontra um programa no GitHub e quer instalá-lo no seu NixOS, existem **4 cenários possíveis**:

### Cenário A: O repositório já tem `default.nix`, `flake.nix` ou `pkgs/*.nix`
Exemplo real que você tem no seu [den.nix](file:///home/asaph/nixos/modules/den.nix#L32-L33): o `antigravity-nix`.

1. Adicione o repositório ao `npins`:
   ```bash
   cd /home/asaph/nixos
   npins add github jacopone antigravity-nix --branch master
   ```
2. **Importante (`inputs.<nome>` vs `sources.<nome>`):**
   - `inputs.<nome>`: O `with-inputs` tenta avaliar o `flake.nix` do repositório. Se o `flake.nix` do repositório depender de entradas que não estão no seu `npins` (como `flake-utils`), usar `inputs.<nome>` dará erro de atributo ausente (`error: attribute 'lib' missing`).
   - `sources.<nome>`: Passado via `specialArgs` em [default.nix](file:///home/asaph/nixos/default.nix#L13), aponta **diretamente para a pasta do código-fonte baixado na Nix Store**, ignorando o `flake.nix`!
3. Chame o arquivo `.nix` do pacote diretamente com `pkgs.callPackage`:
   ```nix
   # Se o repositório tiver um default.nix na raiz:
   (pkgs.callPackage "${sources.nome-do-repo}" {})

   # Ou apontando para o arquivo específico dentro do repositório (como no antigravity-nix):
   (pkgs.callPackage "${sources.antigravity-nix}/pkgs/google-antigravity2.nix" {})
   (pkgs.callPackage "${sources.antigravity-nix}/pkgs/cli.nix" {})
   ```

---

### Cenário B: O repositório NÃO tem Nix, mas tem código-fonte (Rust, Go, Node/NPM, Python, C/C++)
Para portar um repositório do GitHub que não tem arquivos Nix, você cria uma **derivação** usando o *builder* da linguagem correspondente e a função `pkgs.fetchFromGitHub`.

> [!TIP]
> **Atalho com `nix-init`:** Você pode rodar `nix run nixpkgs#nix-init` no terminal, colar a URL do repositório do GitHub, e ele gera o arquivo `.nix` automaticamente com o hash correto!

Se quiser escrever manualmente, crie por exemplo `modules/softwares/meu-pacote.nix` ou use `pkgs.callPackage`:

````carousel
```nix
# 1. Aplicação escrita em Rust (Cargo.lock no repositório)
{ lib, rustPlatform, fetchFromGitHub }:

rustPlatform.buildRustPackage rec {
  pname = "meu-app-rust";
  version = "1.0.0";

  src = fetchFromGitHub {
    owner = "usuario";
    repo = "meu-app-rust";
    rev = "v${version}"; # ou hash do commit
    hash = lib.fakeHash; # Na 1ª compilação o Nix mostrará o sha256 correto no erro!
  };

  cargoHash = lib.fakeHash; # Substitua pelo hash que o Nix informar no erro
}
```
<!-- slide -->
```nix
# 2. Aplicação escrita em Go (go.mod no repositório)
{ lib, buildGoModule, fetchFromGitHub }:

buildGoModule rec {
  pname = "meu-app-go";
  version = "0.5.2";

  src = fetchFromGitHub {
    owner = "usuario";
    repo = "meu-app-go";
    rev = "v${version}";
    hash = lib.fakeHash;
  };

  vendorHash = lib.fakeHash; # Ou null se o repo tiver a pasta vendor/
}
```
<!-- slide -->
```nix
# 3. Aplicação em Node.js / NPM (package-lock.json no repositório)
{ lib, buildNpmPackage, fetchFromGitHub }:

buildNpmPackage rec {
  pname = "meu-app-node";
  version = "2.1.0";

  src = fetchFromGitHub {
    owner = "usuario";
    repo = "meu-app-node";
    rev = "v${version}";
    hash = lib.fakeHash;
  };

  npmDepsHash = lib.fakeHash;
  # Se não tiver script "build" no package.json:
  # dontNpmBuild = true;
}
```
<!-- slide -->
```nix
# 4. Aplicação em C / C++ (CMake ou Makefile)
{ lib, stdenv, fetchFromGitHub, cmake, pkg-config, openssl }:

stdenv.mkDerivation rec {
  pname = "meu-app-c";
  version = "1.2.0";

  src = fetchFromGitHub {
    owner = "usuario";
    repo = "meu-app-c";
    rev = "v${version}";
    hash = lib.fakeHash;
  };

  nativeBuildInputs = [ cmake pkg-config ]; # Ferramentas de compilação
  buildInputs = [ openssl ];                # Bibliotecas linkadas
}
```
````

**Como descobrir o `hash` sem esforço (`lib.fakeHash`):**
1. Coloque `hash = lib.fakeHash;` (ou `hash = "";`).
2. Rode o `rb` (`nixos-rebuild`).
3. O Nix baixará o código e exibirá um erro como:
   ```text
   error: hash mismatch in fixed-output derivation:
     specified: sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=
        got:    sha256-xYz123abc...=
   ```
4. Copie a linha `got: sha256-...` e cole no lugar de `lib.fakeHash`!

---

## 3. Como Empacotar Aplicações Não Portadas para o Nix (Binários Fechados, AppImage, `.deb`)

Muitos programas proprietários ou lançamentos do GitHub distribuem apenas um `.AppImage`, um `.deb` (Ubuntu/Debian) ou um `.tar.gz` com binário pré-compilado. No NixOS, binários comuns do Linux falham com `No such file or directory` porque procuram `/lib64/ld-linux-x86-64.so.2`. Veja como resolver cada caso:

### 3.1. Transformar um `.AppImage` em um pacote nativo do NixOS
Em vez de rodar manualmente com `appimage-run`, você pode empacotar o AppImage declarativamente com `appimageTools.wrapType2`:

```nix
{ pkgs, ... }:
let
  meuApp = pkgs.appimageTools.wrapType2 rec {
    pname = "meu-app";
    version = "1.4.0";

    src = pkgs.fetchurl {
      url = "https://github.com/autor/projeto/releases/download/v${version}/MeuApp-x86_64.AppImage";
      hash = pkgs.lib.fakeHash; # Troque pelo hash informado no primeiro build
    };

    # Se o AppImage precisar de bibliotecas extras:
    extraPkgs = pkgs: with pkgs; [ libsecret webkitgtk_4_1 ];
  };
in {
  environment.systemPackages = [ meuApp ];
}
```

### 3.2. Empacotar um Binário Pré-Compilado (`.tar.gz` ou `.deb`) com `autoPatchelfHook`
O `autoPatchelfHook` corrige automaticamente os caminhos de bibliotecas dinâmicas (`.so`) do binário para apontarem para o `/nix/store`:

```nix
{ stdenv, lib, fetchurl, autoPatchelfHook, dpkg, alsa-lib, libGL, xorg }:

stdenv.mkDerivation rec {
  pname = "programa-fechado";
  version = "1.0.0";

  src = fetchurl {
    url = "https://exemplo.com/downloads/${pname}_${version}_amd64.deb";
    hash = lib.fakeHash;
  };

  nativeBuildInputs = [
    autoPatchelfHook # Corrige o binário automaticamente!
    dpkg             # Descompacta arquivos .deb automaticamente
  ];

  # Bibliotecas que o binário exige para rodar:
  buildInputs = [
    stdenv.cc.cc.lib # libstdc++.so.6
    alsa-lib
    libGL
    xorg.libX11
  ];

  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp -r usr/* $out/
    runHook postInstall
  '';
}
```

### 3.3. Criar um ambiente FHS para programas complexos (`buildFHSEnv`)
Quando um programa fechado baixa seus próprios plugins ou binários em tempo de execução (e por isso o `autoPatchelfHook` não basta), você pode envolvê-lo num container FHS transparente com `buildFHSEnv`:

```nix
{ pkgs, ... }:
let
  meuAppFHS = pkgs.buildFHSEnv {
    name = "meu-app-fhs";
    targetPkgs = pkgs: with pkgs; [
      stdenv.cc.cc
      zlib
      openssl
      alsa-lib
      libGL
      xorg.libX11
    ];
    runScript = "/caminho/para/o/binario";
  };
in {
  environment.systemPackages = [ meuAppFHS ];
}
```

### 3.4. Rodar Qualquer Binário Linux sem Empacotar (`programs.nix-ld`)
Para binários avulsos baixados da internet, CLIs pré-compilados, extensões de editores ou pacotes do `npm`/`pip` que baixam binários dinâmicos, o **`programs.nix-ld`** já foi ativado no seu [configuration.nix](file:///home/asaph/nixos/modules/_nixos/configuration.nix#L118-L132):

```nix
programs.nix-ld = {
  enable = true;
  libraries = with pkgs; [
    stdenv.cc.cc
    zlib
    fuse3
    icu
    nss
    openssl
    curl
    expat
    libGL
    alsa-lib
  ];
};
```
Com o `nix-ld` ativo, binários comuns do Linux encontram o linker dinâmico automaticamente e rodam direto no terminal!
