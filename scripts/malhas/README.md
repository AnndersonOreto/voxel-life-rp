# Converter um carro pronto (.glb) em malha leve

Só usa o Python e o compilador C# que já vêm no Windows. Trabalhe numa pasta temporária (`T`):

1. Copie o modelo para `T/m.glb`.
2. `python -I scripts/malhas/patroller.py T`: escolhe as peças pelo número, tira logotipos, separa por cor e gira a frente para -Z. Cada carro novo precisa de um arquivo desses.
3. Copie `patroller-alvos.txt` para `T/alvos.txt` (triângulos por cor).
4. Compile `reduzir.cs` com `csc.exe /optimize+ /platform:x64 /r:System.Drawing.dll` e rode `reduzir.exe T`: tira o que não se vê, reduz e grava `T/orig.jpg` e `T/red.jpg` para comparar.
5. `python -I scripts/malhas/luau.py T src/tools/Malhas/Dados Patroller`: grava a malha para o Studio.
6. `python -I scripts/malhas/exportar.py T modelos/VordPatroller.glb`: grava o arquivo para enviar ao Roblox, uma malha por cor.

## Pôr no jogo

A malha do passo 5 só existe na sessão do Studio. Para ficar no jogo:

1. No Studio da cidade, sem Play: **Avatar** ou **Home → Import 3D** e o arquivo da pasta `modelos`. O dono faz o envio.
2. Com o modelo importado no Workspace, na barra de comando:

```lua
local M = game.ServerStorage.Ferramentas.Malhas
require(M.Preparar).carro(workspace.VordPatroller, require(M.Patroller).montar(CFrame.identity), "Patroller")
```

3. Apague o modelo importado do Workspace e salve o lugar. O carro pronto fica em `ReplicatedStorage.Veiculos`.

As pastas `Dados` e `modelos` ficam fora do git: só publique a malha depois de conferir a licença do modelo.
