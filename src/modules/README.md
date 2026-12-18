# Módulos

Cada mecânica do jogo é um **módulo no estilo plugin**: uma pasta só, aqui em `src/modules/<Nome>`, dona da sua funcionalidade, com comandos, permissões, textos, configuração e dados próprios.

## Partes de um módulo

| Pasta | Vai para (no Studio) | Quem vê |
| --- | --- | --- |
| `Server/` | `ServerScriptService.Modules.<Nome>` | só o servidor |
| `Client/` | `StarterPlayer.StarterPlayerScripts.Modules.<Nome>` | só o cliente |
| `Shared/` | `ReplicatedStorage.Modules.<Nome>` | servidor e cliente |

Um módulo pode ter só as partes de que precisa. A lógica de jogo que roda com **Server Authority** (previsão no cliente) fica em `Shared/`, porque o servidor e o cliente carregam o mesmo código.

## Regras

- Nome da pasta em **PascalCase, em inglês**, sem acentos (ex.: `Economy`, `Police`, `Properties`).
- Depois de criar, renomear ou apagar um módulo (ou uma das partes), rode `.\scripts\gerar-projeto.ps1` para atualizar o `default.project.json`.
- Um módulo nunca mexe direto nos dados de outro: usa a API pública e os eventos dele.
- O formato completo de um módulo (API, comandos, permissões, configuração, textos, esquema de dados, dependências) é definido pelo núcleo de módulos no VOX-4.
