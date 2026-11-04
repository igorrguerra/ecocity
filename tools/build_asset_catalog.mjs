/** Gera catálogo PDF. Requer Playwright e Chromium; não modifica os assets.
 * PLAYWRIGHT_MODULE=/caminho/playwright/index.mjs CHROMIUM_PATH=/caminho/chromium node tools/build_asset_catalog.mjs
 */
import fs from 'node:fs/promises';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath } from 'node:url';
import { createHash } from 'node:crypto';
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const { chromium } = await import(process.env.PLAYWRIGHT_MODULE || 'playwright');
const escape = s => String(s).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;');
const info = {
 'casas_sustentavel.svg': ['Casas sustentáveis', 'Construções', 'Ilustração de bairros residenciais. Usada no novo menu.', 'Acervo original'],
 'lia_feliz.png': ['Lia — feliz', 'Personagem', 'Retrato da engenheira ambiental e guia do tutorial. Usado na interface da Fase 1.', 'Acervo original'],
 'parque_sustentavel.svg': ['Parque sustentável', 'Construções', 'Área verde com árvores e mobiliário urbano. Usada no novo menu.', 'Acervo original'],
 'predios_v1.png': ['Prédios — versão 1', 'Estudo de construções', 'Primeira variante de prédios do acervo. Preservada para composição de mapas.', 'Acervo original'],
 'predios_v2.png': ['Prédios — versão 2', 'Estudo de construções', 'Segunda variante de prédios. Mantida como asset independente da versão 1.', 'Acervo original'],
 'reciclagem_sustentavel.svg': ['Centro de reciclagem', 'Construções', 'Construção que representa o destino das rotas de coleta. Usada no novo menu.', 'Acervo original'],
 'usina_sustentavel.svg': ['Usina sustentável', 'Construções', 'Construção do sistema de energia. Arte do acervo para fases futuras.', 'Acervo original'],
 'jardineiro.png': ['Jardineiro', 'Personagem de apoio', 'Personagem gerado em pose estática com canal alfa. Entregue como arte de apoio; não aparece na Fase 1.', 'Arte gerada'],
 'praca-tutorial.png': ['Praça do tutorial', 'Cenário', 'Cenário ilustrado de bairro brasileiro. Utilizado no fundo do menu e no mapa da Fase 1.', 'Arte gerada'],
 'icon.svg': ['Ícone do projeto', 'Identidade', 'Ícone configurado no projeto Godot. Incluído para completar o inventário visual.', 'Acervo do projeto']
};
async function walk(dir) {
 const entries = await fs.readdir(path.join(root, dir), {withFileTypes:true});
 const result = [];
 for (const entry of entries) {
  const name = path.posix.join(dir, entry.name);
  if (entry.isDirectory()) result.push(...await walk(name));
  else if (/\.(png|svg|jpe?g|webp|ttf|otf)$/i.test(name)) result.push(name);
 }
 return result;
}
const files = [...await walk('assets'), 'icon.svg'].sort();
const manifest = [];
for (const name of files) {
 const buffer = await fs.readFile(path.join(root, name));
 const ext = path.extname(name).slice(1).toLowerCase();
 let dimensions = '';
 if (ext === 'png') dimensions = `${buffer.readUInt32BE(16)} × ${buffer.readUInt32BE(20)} px`;
 if (ext === 'svg') {
  const tag = buffer.toString().match(/<svg\b[^>]*>/)?.[0] || '';
  dimensions = `${tag.match(/\bwidth="([^"]+)"/)?.[1] || 'vetorial'} × ${tag.match(/\bheight="([^"]+)"/)?.[1] || 'vetorial'} · SVG`;
 }
 const [title, category, usage, source] = info[path.basename(name)] || [path.basename(name), 'Tipografia', 'Fonte Outfit utilizada na interface e neste catálogo. Licença SIL Open Font License 1.1 em assets/fonts/OFL.txt.', 'Google Fonts / Outfit'];
 manifest.push({file:name,title,category,usage,source,format:ext,dimensions,bytes:buffer.length,sha256:createHash('sha256').update(buffer).digest('hex')});
}
const pictures = manifest.filter(a => !['ttf','otf'].includes(a.format));
const fonts = manifest.filter(a => ['ttf','otf'].includes(a.format));
async function dataUri(file) {
 const ext = path.extname(file).slice(1);
 const mime = {svg:'image/svg+xml',png:'image/png',ttf:'font/ttf',otf:'font/otf',jpg:'image/jpeg',jpeg:'image/jpeg',webp:'image/webp'}[ext];
 return `data:${mime};base64,${(await fs.readFile(path.join(root,file))).toString('base64')}`;
}
const sources = new Map();for(const item of manifest) sources.set(item.file, await dataUri(item.file));
const footer = page => `<footer><span>EcoCity · Acervo visual do projeto</span><span>${String(page).padStart(2,'0')}</span></footer>`;
const picture = (a,extra='') => `<img ${extra} src="${sources.get(a.file)}" alt="${escape(a.title)}">`;
const fontUri = sources.get('assets/fonts/Outfit.ttf');
const style = `
@font-face{font-family:Outfit;src:url('${fontUri}');font-weight:100 900}
@page{size:A4;margin:0}*{box-sizing:border-box}body{margin:0;color:#234434;background:#f5f5e9;font-family:Outfit,Arial,sans-serif;font-weight:400;-webkit-print-color-adjust:exact;print-color-adjust:exact}.page{width:210mm;height:297mm;padding:17mm 18mm;position:relative;break-after:page;overflow:hidden}.page:last-child{break-after:auto}h1{font-size:54pt;line-height:1;margin:12mm 0 8mm;font-weight:600;letter-spacing:-2px}h2{font-size:28pt;line-height:1.12;margin:5mm 0 3mm;font-weight:550}p{font-size:11pt;line-height:1.55;margin:0 0 4mm}.kicker{font-size:10pt;color:#698066}.rule{height:2px;background:#2e5a42;margin:0 0 7mm}.cover{background:#173f35;color:#f5f5e9}.cover .kicker{color:#c4d2b7}.cover h1{font-size:66pt}.cover .hero{width:174mm;height:101mm;object-fit:cover;border-radius:6mm;margin:5mm 0 9mm}.cover .summary{font-size:14pt;max-width:159mm}.cover .counts{font-size:11pt;color:#e8cb72;margin-top:7mm}footer{position:absolute;bottom:12mm;left:18mm;right:18mm;display:flex;justify-content:space-between;font-size:8pt;color:#7b8974;border-top:1px solid #cfd8c5;padding-top:3mm}.cover footer{color:#c4d2b7;border-color:#52715c}.grid{display:grid;grid-template-columns:1fr 1fr;gap:3mm 7mm;margin-top:6mm}.thumb{margin:0;display:grid;grid-template-columns:26mm 1fr;gap:3mm;align-items:center;height:32mm;padding:2mm;border:1px solid #d9dfce;border-radius:3mm}.thumb img{width:26mm;height:26mm;object-fit:contain;background:white}.thumb figcaption{font-size:9pt;line-height:1.3}.thumb small{display:block;font-size:7pt;color:#6e8067;margin-top:2mm}.image-frame{width:174mm;height:185mm;background-color:white;background-image:linear-gradient(45deg,#eff1e8 25%,transparent 25%),linear-gradient(-45deg,#eff1e8 25%,transparent 25%),linear-gradient(45deg,transparent 75%,#eff1e8 75%),linear-gradient(-45deg,transparent 75%,#eff1e8 75%);background-size:8mm 8mm;background-position:0 0,0 4mm,4mm -4mm,-4mm 0;border:1px solid #d8dfcf;border-radius:4mm;margin:6mm 0 4mm;padding:5mm;display:flex;align-items:center;justify-content:center}.image-frame img{max-width:100%;max-height:100%;object-fit:contain}.meta{display:flex;justify-content:space-between;font-size:9pt;color:#61755b}.path{font-size:8.5pt;overflow-wrap:anywhere;margin-top:4mm}.usage{font-size:10pt}.font-sample{font-size:70pt;line-height:1.1;margin:20mm 0 10mm}.font-line{font-size:23pt;line-height:1.8;word-break:break-all}.note{font-size:9pt;color:#6b7e62;margin-top:5mm}`;
let html=`<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><title>EcoCity — Catálogo de Assets</title><style>${style}</style></head><body>`;
html+=`<section class="page cover"><div class="kicker">Acervo visual · Novembro de 2026</div><h1>EcoCity</h1><p style="font-size:23pt">Catálogo de assets</p><img class="hero" src="${sources.get('assets/praca-tutorial.png')}" alt="Praça de VerdeVale"><p class="summary">VerdeVale cresceu sem planejamento. Você assume o projeto EcoCity para recuperar a cidade com recursos limitados e decisões sustentáveis.</p><p>Na primeira fase, Lia ensina a organizar rotas eficientes de coleta entre os bairros e o centro de reciclagem.</p><div class="counts">${pictures.length} imagens + ${fonts.length} fonte · Arquivos originais preservados</div>${footer(1)}</section>`;
html+=`<section class="page"><div class="rule"></div><div class="kicker">Inventário do repositório</div><h2>Todo o acervo, em um lugar.</h2><p>Construções, personagens, cenário e ícone. Cada arquivo tem uma página própria, com imagem, formato e indicação de uso.</p><div class="grid">${pictures.map((a,i)=>`<figure class="thumb">${picture(a)}<figcaption>${String(i+1).padStart(2,'0')} · ${escape(a.title)}<small>${escape(a.category)} · p. ${i+3}</small></figcaption></figure>`).join('')}</div><p class="note">As versões 1 e 2 dos prédios são mantidas separadamente. O catálogo inclui o acervo original e as imagens geradas que foram adicionadas ao projeto. A fonte e sua licença estão identificadas na última página.</p>${footer(2)}</section>`;
let pageNumber=3;
for (const asset of pictures) {
 html+=`<section class="page"><div class="rule"></div><div class="kicker">${escape(asset.category)} · ${escape(asset.source)}</div><h2>${escape(asset.title)}</h2><div class="image-frame">${picture(asset)}</div><div class="meta"><span>${escape(asset.dimensions)}</span><span>${asset.format.toUpperCase()} · ${(asset.bytes/1024).toFixed(0)} KB</span></div><p class="path">${escape(asset.file)}</p><p class="usage">${escape(asset.usage)}</p>${footer(pageNumber++)}</section>`;
}
for (const asset of fonts) {
 html+=`<section class="page"><div class="rule"></div><div class="kicker">Tipografia · ${escape(asset.source)}</div><h2>Outfit</h2><p>Fonte local da interface. Funciona sem conexão com a internet.</p><div class="font-sample">Planejar<br>é cuidar.</div><div class="font-line">ABCDEFGHIJKLMNOPQRSTUVWXYZ<br>abcdefghijklmnopqrstuvwxyz<br>0123456789<br>Á É Í Ó Ú Ã Õ Ç<br>á é í ó ú ã õ ç</div><p class="path">${escape(asset.file)}</p><p>${escape(asset.usage)}</p><p class="note">Elementos desenhados diretamente pelo Godot, como ruas, indicadores e casas simplificadas do mapa, são código e não possuem arquivos de imagem independentes. Metadados .import, arquivos .gitkeep e documentos de planejamento não são imagens e não entram na galeria.</p>${footer(pageNumber++)}</section>`;
}
html+='</body></html>';
const browser=await chromium.launch({headless:true,...(process.env.CHROMIUM_PATH?{executablePath:process.env.CHROMIUM_PATH}:{})});
try {
 const page=await browser.newPage({viewport:{width:794,height:1123}});
 const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.setContent(html,{waitUntil:'load'});
 await page.evaluate(()=>document.fonts.ready);
 const images=await page.evaluate(()=>Array.from(document.images).map(i=>({title:i.alt,loaded:i.complete&&i.naturalWidth>0})));
 if(images.some(i=>!i.loaded)||errors.length)throw new Error(JSON.stringify({images,errors}));
 const overflow=await page.evaluate(()=>Array.from(document.querySelectorAll('.page')).map((p,i)=>({page:i+1,overflow:p.scrollHeight>p.clientHeight+1})).filter(p=>p.overflow));
 if(overflow.length)throw new Error('Overflow: '+JSON.stringify(overflow));
 const collisions=await page.evaluate(()=>Array.from(document.querySelectorAll('footer')).map((f,i)=>({page:i+1,overlap:f.previousElementSibling.getBoundingClientRect().bottom>f.getBoundingClientRect().top})).filter(p=>p.overlap));
 if(collisions.length)throw new Error('Footer overlap: '+JSON.stringify(collisions));
 const pdf=path.join(root,'docs/EcoCity-Catalogo-de-Assets.pdf');
 await page.pdf({path:pdf,format:'A4',printBackground:true,preferCSSPageSize:true});
 await fs.writeFile(path.join(root,'docs/assets-manifest.json'),JSON.stringify({title:'EcoCity — Catálogo de Assets',images:pictures.length,fonts:fonts.length,pages:pageNumber-1,assets:manifest},null,2)+'\n');
 await fs.writeFile(path.join(os.tmpdir(),'ecocity-assets-catalog.html'),html);
 await page.screenshot({path:'/tmp/ecocity-assets-cover.png'});
 await page.locator('.page').nth(1).screenshot({path:'/tmp/ecocity-assets-index.png'});
 console.log(JSON.stringify({pdf,pages:pageNumber-1,images:pictures.length,fonts:fonts.length,imagesLoaded:images.length},null,2));
} finally {await browser.close();}
