# Converter um carro pronto (.glb) em malha leve

Só usa o Python e o compilador C# que já vêm no Windows. Trabalhe numa pasta temporária (`T`):

1. Copie o modelo para `T/m.glb`.
2. `python -I scripts/malhas/patroller.py T`: escolhe as peças pelo número, tira logotipos, separa por cor e gira a frente para -Z. Cada carro novo precisa de um arquivo desses.
3. Copie `patroller-alvos.txt` para `T/alvos.txt` (triângulos por cor).
4. Compile `reduzir.cs` com `csc.exe /optimize+ /platform:x64 /r:System.Drawing.dll` e rode `reduzir.exe T`: tira o que não se vê, reduz e grava `T/orig.jpg` e `T/red.jpg` para comparar.
5. `python -I scripts/malhas/luau.py T src/tools/Malhas/Dados Patroller`: grava a malha para o Studio.

A pasta `Dados` fica fora do git: só publique a malha depois de conferir a licença do modelo.
