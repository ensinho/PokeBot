# PokeBot

Bot para Discord desenvolvido em Elixir com Nostrum para a disciplina de Programacao Funcional.

## Resumo

O projeto implementa os grupos de comandos requisitados, usa persistencia em JSON com GenServer, faz o despacho por pattern matching no consumer e mantem o token fora do codigo.

## Arquitetura principal

- `PokeBot.Application`: inicia a supervisao da aplicacao.
- `PokeBot.Consumer`: recebe os eventos do discord e despacha comandos por pattern matching.
- `PokeBot.Commands`: implementa a regra de negocio dos comandos.
- `PokeBot.Store`: le e grava o JSON.
- `PokeBot.ApiClient`: requisicoes HTTP e decode de JSON.
- `PokeBot.PokeApi`: integracao especifica com a PokeAPI.

## Comandos entregues

| Comando | Categoria | API |
| --- | --- | --- |
| `!ping` | sem parametro | Advice Slip |
| `!pokedex <pokemon>` | um parametro | PokeAPI |
| `!carta <pokemon>` | um parametro | Pokemon TCG API |
| `!cambio <valor> <de> <para>` | dois ou mais parametros | Frankfurter |
| `!postal <pais> <codigo>` | dois ou mais parametros | Zippopotam.us |
| `!lembrar [texto]` e `!lembretes` | persistencia | TimeAPI + JSON local |
| `!curiosidade <cidade>` | combinando duas APIs | Nominatim + Open-Meteo |

## Persistencia

Os lembretes sao armazenados em `data/notes.json` por usuario do Discord. O arquivo e carregado na inicializacao pelo `PokeBot.Store` e regravado a cada escrita.

## Configuracao e execucao

1. Tem que conter o `.env` com `BOT_TOKEN`, `DISCORD_APPLICATION_ID` e `DISCORD_PUBLIC_KEY`.
2. `mix deps.get`.
3. `mix run --no-halt`.
4. Use o !help para ver os comandos na hora

## Validacao

- `mix test`
- testes manuais dos comandos no Discord
