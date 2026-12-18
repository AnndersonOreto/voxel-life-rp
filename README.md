# Voxel Life RP

Jogo de simulação de vida real no Roblox: profissões, dinheiro, propriedades, veículos e armas, tudo salvo. Cada servidor fixo é uma cidade, e cada mecânica é um módulo no estilo plugin, com comandos e permissões próprios.

- **Planejamento:** projeto [Voxel Life RP](https://linear.app/voxel-life/project/voxel-life-rp-5638df9b6782) no Linear (time VOX).
- **Contrato do projeto:** [Brief — Definições do projeto](https://linear.app/voxel-life/document/brief-definicoes-do-projeto-58f57a5cee72).

## Ferramentas

Todas as versões ficam fixas no `rokit.toml`. Primeira vez numa máquina, na pasta do projeto:

```powershell
rokit install
selene generate-roblox-std   # cria o roblox.yml local que o Selene usa (fica fora do git)
```

| Ferramenta | Para quê |
| --- | --- |
| Rojo | sincroniza os arquivos daqui com o Studio |
| Wally | pacotes Luau (`wally install`) |
| Selene | encontra erros no código |
| StyLua | formata o código |
| luau-lsp | tipos e autocompletar no VS Code |

Extensões recomendadas do VS Code estão em `.vscode/extensions.json`.

## Dia a dia

```powershell
# 1. Atualizar o mapa de pastas do Rojo (sempre que criar ou renomear um módulo)
.\scripts\gerar-projeto.ps1

# 2. Ligar a sincronização e, no Studio, clicar em Plugins → Rojo → Connect
rojo serve

# 3. Antes de cada commit
stylua src
selene src
.\scripts\gerar-projeto.ps1 -Check
```

## Estrutura

```
src/
  server/        → ServerScriptService.Server          (ponto de entrada do servidor)
  client/        → StarterPlayerScripts.Client         (ponto de entrada do cliente)
  shared/        → ReplicatedStorage.Shared            (código comum do núcleo)
  modules/<Nome>/
    Server/      → ServerScriptService.Modules.<Nome>
    Client/      → StarterPlayerScripts.Modules.<Nome>
    Shared/      → ReplicatedStorage.Modules.<Nome>
scripts/         → utilitários (gerar-projeto.ps1)
```

O `default.project.json` é **gerado** pelo `scripts/gerar-projeto.ps1`; não edite à mão. Detalhes dos módulos em [src/modules/README.md](src/modules/README.md).

## Convenções de código

- Nomes no código (variáveis, funções, pastas de módulos) em **inglês**; comentários em **português**.
- Textos que o jogador vê ficam nas tabelas de tradução (pt-BR e en), nunca fixos no código.
- `--!strict` em todo arquivo; o modo estrito também é o padrão pelo `.luaurc`.
- O servidor valida tudo: dinheiro, compras, dano, distâncias e tempos de espera.

## Branches

| Branch | Para quê | Recebe código de |
| --- | --- | --- |
| `main` | versão oficial publicada | `develop`, só quando o lançamento é aprovado |
| `develop` | integração; versão publicada na experiência DEV | `feature/*` por pull request |
| `feature/<modulo>-<assunto>` | trabalho em andamento (ex.: `feature/economia-banco`) | criada a partir da `develop` |
| `hotfix/<assunto>` | correção urgente na oficial | criada a partir da `main`, volta para `main` e `develop` |
