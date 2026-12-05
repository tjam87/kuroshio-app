# Kuroshio: app no telemóvel

Mostra no telemóvel o que o bot Kuroshio (TOP1 V4.32) está a fazer:
- se está a correr;
- a conta, a margem e a queda desde o máximo;
- o resultado de hoje, da semana, do mês e do ano;
- o estado e as condições de entrada de cada mercado;
- as posições abertas;
- o gráfico do capital;
- os últimos negócios;
- o registo do bot.

Funciona assim:

```
MT5 no PC (bot V4.32) --a cada 15 s--> Supabase --> app no Chrome do Android
```

A app só lê os dados: não consegue abrir, fechar nem alterar posições.

## 1. Supabase (projeto Kuroshio, já criado)

O `supabase.sql` já foi corrido e os registos novos estão desligados. Falta isto:

1. **O teu utilizador da app:** em **Authentication → Users → Add user → Create new user**, põe o teu email e uma palavra-passe, e marca **Auto Confirm User**.
2. **O token do bot:** em **Table Editor → bot_ingest**, copia o valor da coluna `token`. Vai para o parâmetro `InpAppToken` do bot. Não o partilhes.
3. **A chave da app:** em **Project Settings → API Keys**, copia a **chave publishable**. Vai para `InpAppKey` e para o ecrã de entrada da app.

O endereço do projeto é `https://siydfqthtdinlcqkskie.supabase.co` e já está no set.

**Nunca uses a chave secret nem a service_role, nem no bot nem na app.**

## 2. GitHub Pages (uma vez)

1. Cria um repositório público, por exemplo `kuroshio-app`, e envia para lá os ficheiros desta pasta.
   - Nenhum ficheiro tem chaves ou palavras-passe.
2. Ativa o Pages em **Settings → Pages → Build and deployment**: escolhe *Deploy from a branch*, depois `main` e `/ (root)`.
3. O endereço da app fica `https://<o-teu-utilizador>.github.io/kuroshio-app/`.

## 3. MT5 no PC que serve de VPS

1. Copia `USDJPY_TOP1_V4_32_APP.mq5` para `MQL5\Experts` e compila-o.
2. Autoriza o Supabase em **Ferramentas → Opções → Expert Advisors**:
   - marca **Permitir WebRequest para os URL listados**;
   - adiciona o endereço do projeto Supabase.
3. Põe o bot no gráfico **USDJPY H1** e carrega `USDJPY_TOP1_V4_32_RECOMENDADO.set`.
4. No separador **Parâmetros**, preenche estes campos:
   - `InpAppUrl`: o endereço do projeto;
   - `InpAppKey`: a chave publishable;
   - `InpAppToken`: o mesmo token que puseste no SQL.
   - `InpAppBotId` fica `Kuroshio` (tem de ser igual ao nome no SQL e na app).
5. No separador **Experts** deve aparecer `app=ligada`. Se o envio falhar, o motivo aparece lá e na própria app.

## 4. Telemóvel

1. Abre o endereço do GitHub Pages no Chrome.
2. Preenche o endereço do projeto, a chave, o email e a palavra-passe.
3. No menu do Chrome (⋮), escolhe **Adicionar ao ecrã principal**.

Para ver a app sem Supabase, carrega em **Ver com dados de exemplo**.
