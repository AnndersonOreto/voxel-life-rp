# Textos do jogo (painel de Configs)

<!-- Arquivo gerado pelo Text.markdown (src/shared/Core/Text.luau). Não edite à mão. -->

Todos os textos que o jogador vê, em uma chave JSON por idioma no painel de Configs. Para mudar um texto, edite só o texto entre aspas e publique. Mantenha as `{variáveis}` iguais às do texto original: um texto com variáveis diferentes é ignorado e aparece no console.

Onde: [Creator Hub](https://create.roblox.com/dashboard/creations) → a experiência → **Configs**. Faça nas duas experiências (DEV e oficial).

## TextosPtBr (pt-br)

- **Chave:** `TextosPtBr`
- **Tipo:** JSON
- **Descrição:** Textos do jogo em pt-br. Mantenha as {variáveis} do texto original.

```json
{
  "hello.cmd.hello": "Diz olá para alguém",
  "hello.greeting": "Olá, {name}!",
  "hello.language": "Idioma: português",
  "hello.perm.admin": "Administrar o módulo Hello",
  "hello.perm.use": "Usar o /hello",
  "hello.seen.one": "Você já recebeu {count} cumprimento",
  "hello.seen.other": "Você já recebeu {count} cumprimentos"
}
```

## TextosEn (en)

- **Chave:** `TextosEn`
- **Tipo:** JSON
- **Descrição:** Textos do jogo em en. Mantenha as {variáveis} do texto original.

```json
{
  "hello.cmd.hello": "Says hello to someone",
  "hello.greeting": "Hello, {name}!",
  "hello.language": "Language: English",
  "hello.perm.admin": "Manage the Hello module",
  "hello.perm.use": "Use /hello",
  "hello.seen.one": "You have received {count} greeting",
  "hello.seen.other": "You have received {count} greetings"
}
```

## Todos os textos

| Chave | Módulo | pt-br | en |
| --- | --- | --- | --- |
| `hello.cmd.hello` | Hello | Diz olá para alguém | Says hello to someone |
| `hello.greeting` | Hello | Olá, {name}! | Hello, {name}! |
| `hello.language` | Hello | Idioma: português | Language: English |
| `hello.perm.admin` | Hello | Administrar o módulo Hello | Manage the Hello module |
| `hello.perm.use` | Hello | Usar o /hello | Use /hello |
| `hello.seen.one` | Hello | Você já recebeu {count} cumprimento | You have received {count} greeting |
| `hello.seen.other` | Hello | Você já recebeu {count} cumprimentos | You have received {count} greetings |
