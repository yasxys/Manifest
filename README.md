# Manifest

Site estático (HTML, CSS e JavaScript puro) com contas e dados na nuvem pelo Supabase.

## Estrutura

```
manifest-vercel/
├── public/index.html       # o aplicativo completo
├── scripts/build.mjs       # gera dist/: copia o site, a biblioteca supabase-js e config.js
├── supabase/schema.sql     # tabelas, RLS, gatilhos e função de excluir conta
├── package.json  vercel.json  .env.example  .gitignore
```

## Variáveis de ambiente (Vercel)

| Nome | Valor |
|---|---|
| `SUPABASE_URL` | Project URL, ex.: `https://xxxx.supabase.co` |
| `SUPABASE_PUBLISHABLE_KEY` | chave **publishable** (`sb_publishable_...`) ou a anon legada |

Nunca use a chave `secret`/`service_role`: o build recusa essas chaves.

## Passo a passo

1. **Supabase > SQL Editor > New query**: cole todo o conteúdo de `supabase/schema.sql` e clique em *Run*.
2. **Supabase > Project Settings > API Keys**: copie a *Project URL* e a chave *publishable*.
3. **Supabase > Authentication > URL Configuration**: em *Site URL* coloque o endereço do seu site no Vercel (ex.: `https://seu-site.vercel.app`) e, em *Redirect URLs*, adicione o mesmo endereço (e `http://localhost:3000` para testes locais). Sem isso, os links de confirmação e de redefinição de senha não voltam para o site.
4. **Vercel > seu projeto > Settings > Environment Variables**: crie `SUPABASE_URL` e `SUPABASE_PUBLISHABLE_KEY` (Production, Preview e Development).
5. Envie estes arquivos para o GitHub (substituindo os atuais). O Vercel faz o deploy sozinho. Se já estava publicado, use *Deployments > Redeploy*.

Opcional: em *Authentication > Providers > Email*, a confirmação de e-mail vem ligada por padrão. O site funciona com ela ligada ou desligada.

## Rodar localmente

```
cp .env.example .env     # preencha os dois valores
npm install
npm run dev              # http://localhost:3000
```

## Como os dados são salvos

Cada alteração é enviada ao Supabase poucos segundos depois (e ao sair da aba). Ao abrir em outro aparelho, os dados são carregados da conta. Todas as tabelas têm RLS: cada pessoa só lê, cria, edita e exclui as próprias linhas.

| Área do app | Tabela |
|---|---|
| Perfil (nome, foto) | `profiles` |
| Afirmações favoritas, lidas, rotina e criadas | `affirmations` |
| Diário e Cartas ao Universo (`kind = 'carta'`) | `diary_entries` |
| Objetivos, textos e imagens de Minha Realidade | `goals`, `reality` |
| Manifestações (desejos) | `manifestations` |
| Vision board | `vision_boards` |
| Técnicas | `technique_progress` |
| Histórico, progresso e humor | `activity_days`, `mood_logs` |
| Autoconceito | `self_concept` |

Quem já tinha dados salvos no navegador (versão anterior) e cria a conta com o **mesmo e-mail** tem esses dados enviados à nuvem automaticamente no primeiro login.

## Observações

- Se dois aparelhos editarem o mesmo item ao mesmo tempo, vale a última alteração.
- O chat com IA e o ditado dependem do ambiente do Claude e continuam desativados fora dele.
