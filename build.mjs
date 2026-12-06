import { cpSync, existsSync, rmSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join, dirname } from 'node:path';

const src = 'public';
const out = 'dist';

// Lê o arquivo .env (uso local). No Vercel, as variáveis vêm do painel.
if (existsSync('.env')) {
  for (const line of readFileSync('.env', 'utf8').split(/\r?\n/)) {
    const m = line.match(/^\s*([A-Z0-9_]+)\s*=\s*(.*?)\s*$/);
    if (m && !(m[1] in process.env)) process.env[m[1]] = m[2].replace(/^["']|["']$/g, '');
  }
}

const url = (process.env.SUPABASE_URL || '').trim();
const key = (process.env.SUPABASE_PUBLISHABLE_KEY || '').trim();
const onVercel = !!process.env.VERCEL;

function fail(msg) { console.error('Erro: ' + msg); process.exit(1); }

if (!existsSync(`${src}/index.html`)) fail('public/index.html não encontrado.');

if (!url || !key) {
  const msg = 'defina SUPABASE_URL e SUPABASE_PUBLISHABLE_KEY (Vercel > Settings > Environment Variables, ou arquivo .env).';
  if (onVercel) fail(msg);
  console.warn('Aviso: ' + msg + ' O site abrirá mostrando a tela de configuração pendente.');
}
if (url && !/^https:\/\//i.test(url)) fail('SUPABASE_URL precisa começar com https://');

// Segurança: nunca publicar chave secreta no frontend
if (key.startsWith('sb_secret_')) fail('essa é uma chave SECRETA do Supabase. Use somente a chave publishable (sb_publishable_...).');
const parts = key.split('.');
if (parts.length === 3) {
  try {
    const role = JSON.parse(Buffer.from(parts[1], 'base64url').toString('utf8')).role;
    if (role === 'service_role') fail('essa é a chave service_role. Use somente a chave publishable/anon.');
  } catch { /* não é um JWT legível: segue */ }
}

rmSync(out, { recursive: true, force: true });
mkdirSync(`${out}/vendor`, { recursive: true });
cpSync(src, out, { recursive: true });

// Biblioteca oficial @supabase/supabase-js (build UMD para uso em HTML puro)
const pkgPath = 'node_modules/@supabase/supabase-js/package.json';
if (!existsSync(pkgPath)) fail('@supabase/supabase-js não instalado. Rode "npm install".');
const pkg = JSON.parse(readFileSync(pkgPath, 'utf8'));
const umd = join(dirname(pkgPath), pkg.jsdelivr || pkg.unpkg || 'dist/umd/supabase.js');
if (!existsSync(umd)) fail('arquivo UMD do supabase-js não encontrado em ' + umd);
cpSync(umd, `${out}/vendor/supabase.js`);

// Configuração pública (URL + chave publishable) gerada no build
writeFileSync(`${out}/config.js`, 'window.MANIFEST_CONFIG=' + JSON.stringify({ supabaseUrl: url, supabaseKey: key }) + ';\n');

console.log(`Build concluído: ${src}/ -> ${out}/ (supabase-js ${pkg.version})`);
