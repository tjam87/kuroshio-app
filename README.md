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

**A app é só de leitura.** O bot envia o estado para o Supabase e nunca lê nada de lá. A app só lê. Ninguém com a app consegue mexer no bot.

```
MT5 (bot V4.32) --envia a cada 15 s--> Supabase --> app (entra-se com um código de acesso)
```

## Configuração (uma vez)

O projeto Supabase **Kuroshio** já está criado. Os ficheiros `supabase.sql` e `supabase_codigos.sql` já foram corridos.

1. **Token do bot.** Em Supabase → **Table Editor → bot_ingest**, copia o valor da coluna `token`. Cola-o no parâmetro **InpAppToken** do bot. Não o partilhes com ninguém.
2. **Chave publishable.** Em Supabase → **Project Settings → API Keys**, copia a chave **publishable** (`sb_publishable_…`). Cola-a em dois sítios:
   - no parâmetro **InpAppKey** do bot;
   - no ficheiro `config.js` deste repositório, entre as aspas de `key: ""`. Edita-o em https://github.com/tjam87/kuroshio-app/edit/main/config.js e carrega em *Commit changes*.

   Esta chave foi feita para ser pública e sozinha não dá acesso a nada.
   **Nunca uses a chave secret nem a service_role, nem no bot nem na app.**
3. **MT5:**
   - em Ferramentas → Opções → Expert Advisors, marca *Permitir WebRequest* e adiciona `https://siydfqthtdinlcqkskie.supabase.co`;
   - copia `USDJPY_TOP1_V4_32_APP.mq5` para `MQL5\Experts` e compila-o;
   - põe o bot no gráfico **USDJPY H1** com `USDJPY_TOP1_V4_32_RECOMENDADO.set`.

   No separador Experts deve aparecer `app=ligada`.

## Códigos de acesso (só tu os geres)

No Supabase → **SQL Editor**:

| Para… | Corre |
|---|---|
| Criar um código para uma pessoa | `select public.new_code('Nome da pessoa');` |
| Retirar o acesso a essa pessoa | `select public.revoke_code('Nome da pessoa');` |
| Ver quem tem acesso e quando entrou | `select label, created_at, last_used, revoked from public.app_codes order by created_at;` |

- O código aparece **uma única vez**. Copia-o e envia-o à pessoa.
- Na base de dados só fica uma impressão digital do código (hash), não o código em si.
- Só tu consegues criar ou retirar códigos, porque estas funções só correm no teu SQL Editor.
- A app não tem forma de as chamar.

## No telemóvel

1. Abre https://tjam87.github.io/kuroshio-app/ no Chrome.
2. Cola o código de acesso e carrega em **Entrar**.
3. No menu do Chrome (⋮), escolhe **Adicionar ao ecrã principal**.

O botão "Sair desta app" só apaga o código desse telemóvel. Para ver a app sem dados reais, carrega em **Ver com dados de exemplo**.
