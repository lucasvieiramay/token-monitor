# Token Monitor

App de barra superior do macOS que mostra quanto você já usou dos limites do
Claude (janela de 5h e semana), para quantas contas do Claude Code você quiser.

- Na barra: um anel de progresso + `%` da métrica escolhida (**5h** ou
  **Semana**) da conta escolhida. Fica laranja a partir de 80% e vermelho a
  partir de 95%.
- Clicando: um cartão por conta com 5h, semana e limites semanais por modelo,
  cada um com quando reseta.

## Requisitos

- macOS 14 ou mais novo
- Command Line Tools (`xcode-select --install`), sem precisar do Xcode
- Claude Code logado em cada conta que você quer acompanhar

## Uso

```sh
make test   # roda os testes
make run    # compila, monta TokenMonitor.app, instala em ~/Applications e abre
```

Outros alvos: `make app` (só monta `build/TokenMonitor.app`), `make install`,
`make clean`.

## Contas

As contas são cadastradas à mão, no próprio app: clique no anel →
**Contas** (ou o convite que aparece quando não há nenhuma) → dê um nome e
aponte para a pasta de config do Claude Code daquela conta:

| Conta    | Pasta                  |
|----------|------------------------|
| padrão   | `~/.claude`            |
| outras   | o `CLAUDE_CONFIG_DIR` que você usa, ex.: `~/.claude-trabalho` |

Dá para renomear, reordenar e remover. Tudo fica salvo nas preferências do app.

## Como o token é lido

O Claude Code guarda o login no Keychain, com um nome derivado da pasta de
config (`Claude Code-credentials` para `~/.claude`, e
`Claude Code-credentials-<8 primeiros hex do sha256 do caminho>` para as
outras). O app lê esse item com `/usr/bin/security find-generic-password`,
pega o access token e chama `GET https://api.anthropic.com/api/oauth/usage`.

- É **só leitura**: o app nunca renova o token (renovar trocaria o refresh
  token e poderia deslogar o Claude Code).
- O token só fica em memória durante a requisição; nunca é salvo nem logado.
- Atualiza a cada 5 min, ao abrir o popover se o dado tiver mais de 1 min, e
  no botão de atualizar. Se a API responder 429, espera o `Retry-After` (ou
  5 min) para aquela conta.

### "Token expirado"

Quer dizer que o access token daquela conta venceu (ou a API respondeu 401).
Abra o Claude Code nessa conta e mande qualquer mensagem: ele renova o token
sozinho, e o app volta a mostrar o uso no próximo ciclo.

### "Credencial não encontrada"

Não existe item no Keychain para aquela pasta: confira o caminho ou faça
`/login` no Claude Code usando essa pasta.

## Nota sobre as Command Line Tools

No SDK do macOS 27, `@State` do SwiftUI virou uma macro cujo plugin só vem
com o Xcode, então o app não usa `@State` (o estado de UI fica no
`UsageStore`). Pelo mesmo motivo, `make test` passa o caminho do plugin do
swift-testing explicitamente.
