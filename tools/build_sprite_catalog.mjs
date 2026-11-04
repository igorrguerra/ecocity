/** Catálogo das sprites efetivamente usadas no jogo.
 * PLAYWRIGHT_MODULE=/caminho/playwright/index.mjs CHROMIUM_PATH=/caminho/chromium node tools/build_sprite_catalog.mjs
 */
import fs from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {createHash} from 'node:crypto';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const {chromium}=await import(process.env.PLAYWRIGHT_MODULE||'playwright');
const escape=s=>String(s).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;');
const definitions=[
 ['jogador_spritesheet_96x192.png','Jogador','sprite','Ativa no jogo'],
 ['lia_spritesheet_96x192.png','Lia','sprite','Ativa no jogo'],
 ['jogador_spritesheet_raw.png','Jogador — original','source','Original preservada'],
 ['lia_spritesheet_raw.png','Lia — original','source','Original preservada'],
 ['lia_feliz.png','Lia — feliz','portrait','Diálogos'],
 ['lia_preocupada.png','Lia — preocupada','portrait','Diálogos'],
 ['lia_pensativa.png','Lia — pensativa','portrait','Diálogos'],
 ['carlos_feliz.png','Carlos — feliz','portrait','Diálogos e teste aprovado'],
 ['carlos_preocupado.png','Carlos — preocupado','portrait','Abertura e teste reprovado'],
 ['carlos_pensativo.png','Carlos — pensativo','portrait','Planejamento'],
];
const assets=[];
for(const [name,title,kind,use]of definitions){
 const file='assets/art/raw/'+name;
 const data=await fs.readFile(path.join(root,file));
 assets.push({file,name,title,kind,use,width:data.readUInt32BE(16),height:data.readUInt32BE(20),sha256:createHash('sha256').update(data).digest('hex'),bytes:data.length,uri:'data:image/png;base64,'+data.toString('base64')});
}
const sprites=assets.filter(a=>a.kind==='sprite');
for(const sprite of sprites)if(sprite.width!==96||sprite.height!==192)throw new Error('Grade inesperada: '+sprite.file);
async function uri(file,type='image/png'){return `data:${type};base64,${(await fs.readFile(path.join(root,file))).toString('base64')}`;}
const font=await uri('assets/fonts/Outfit.ttf','font/ttf');
const screens={menu:await uri('docs/previews/menu.png'),world:await uri('docs/previews/exploracao.png'),task:await uri('docs/previews/primeira-tarefa.png')};
const footer=n=>`<footer><span>EcoCity · Sprites integradas ao jogo</span><span>${String(n).padStart(2,'0')}</span></footer>`;
const header=(kicker,title)=>`<div class="rule"></div><div class="kicker">${kicker}</div><h2>${title}</h2>`;
const css=`@font-face{font-family:Outfit;src:url('${font}');font-weight:100 900}@page{size:A4;margin:0}*{box-sizing:border-box}body{margin:0;background:#f4f1df;color:#244b39;font-family:Outfit,Arial,sans-serif;-webkit-print-color-adjust:exact;print-color-adjust:exact}.page{width:210mm;height:297mm;padding:17mm 18mm;position:relative;break-after:page;overflow:hidden}.page:last-child{break-after:auto}h1{font-size:62pt;font-weight:600;letter-spacing:-2px;line-height:1;margin:12mm 0 5mm}h2{font-size:30pt;line-height:1.08;font-weight:550;margin:5mm 0 5mm}h3{font-size:15pt;font-weight:550;margin:3mm 0}p{font-size:11pt;line-height:1.5;margin:0 0 4mm}.kicker{font-size:10pt;color:#6e8063}.rule{height:2px;background:#426b49;margin-bottom:6mm}footer{position:absolute;bottom:12mm;left:18mm;right:18mm;display:flex;justify-content:space-between;border-top:1px solid #c5d1b8;padding-top:3mm;font-size:8pt;color:#738269}.cover{background:#173f35;color:#f4f1df}.cover .kicker,.cover footer{color:#c5d3b5}.cover footer{border-color:#557559}.cover-shot{width:174mm;height:98mm;object-fit:contain;border-radius:4mm;margin:9mm 0 10mm}.lead{font-size:17pt;line-height:1.35}.stamp{color:#e8ca76;font-size:12pt;margin-top:8mm}.sheet-layout{display:grid;grid-template-columns:90mm 1fr;gap:8mm;margin-top:7mm}.sheet{position:relative;width:90mm;height:180mm;background-color:white;background-image:conic-gradient(#e5e9dc 25%,white 0 50%,#e5e9dc 0 75%,white 0);background-size:5mm 5mm;border:1px solid #c7d0bd}.sheet img{width:100%;height:100%;image-rendering:pixelated}.grid-overlay{position:absolute;inset:0;background:linear-gradient(to right,transparent calc(100% - 1px),#a6b79b 0),linear-gradient(to bottom,transparent calc(100% - 1px),#a6b79b 0);background-size:33.333333% 25%;pointer-events:none}.row-label{font-size:11pt;line-height:1.5;margin-bottom:4mm}.legend{display:grid;grid-template-rows:repeat(4,45mm)}.legend>div{padding-top:7mm}.legend small{display:block;font-size:9pt;color:#718368;margin-top:2mm}.path{font-size:8pt;overflow-wrap:anywhere;margin-top:5mm}.note{font-size:9pt;color:#718368;line-height:1.5}.raw-pair{display:grid;grid-template-columns:1fr 1fr;gap:7mm;margin-top:7mm}.raw-pair img{width:100%;height:145mm;object-fit:contain;background:white;border:1px solid #c7d0bd}.portrait-grid{display:grid;grid-template-columns:repeat(3,1fr);gap:5mm;margin:10mm 0}.portrait-card img{width:100%;height:78mm;object-fit:contain;background:white;border:1px solid #d4dccb;border-radius:3mm}.portrait-card h3{font-size:12pt}.portrait-card code{display:block;font:8pt Outfit,sans-serif;overflow-wrap:anywhere;color:#6f8265}.poses{display:flex;justify-content:space-around;margin-top:10mm}.pose-wrap{text-align:center}.pose{width:96px;height:144px;background-repeat:no-repeat;image-rendering:pixelated;margin-bottom:2mm}.pose-wrap small{font-size:9pt}.screen{width:174mm;height:98mm;object-fit:contain;border-radius:3mm;background:#244b39;display:block;margin-top:5mm}.caption{font-size:9pt;margin-top:2mm;margin-bottom:5mm}.files{width:100%;border-collapse:collapse;margin-top:8mm}.files th,.files td{font-size:8pt;text-align:left;vertical-align:top;border-bottom:1px solid #d2dbc8;padding:3mm 1mm;overflow-wrap:anywhere}.files th{font-size:9pt}.hash{font-size:7pt;color:#728467}`;
let html=`<!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><title>EcoCity — Sprites corretas</title><style>${css}</style></head><body>`;
html+=`<section class="page cover"><div class="kicker">Personagens e animações · Novembro de 2026</div><h1>EcoCity</h1><p style="font-size:26pt">Sprites do jogo</p><img class="cover-shot" src="${screens.menu}" alt="Menu atualizado"><p class="lead">Jogador e Lia, no mesmo estilo.<br>As artes deste catálogo correspondem à versão integrada ao jogo.</p><p>Folhas de caminhada, expressões de diálogo, originais preservados e prévias reais da exploração.</p><p class="stamp">2 spritesheets ativas · 6 retratos · 4 direções</p>${footer(1)}</section>`;
const directions=['Baixo','Esquerda','Direita','Cima'];
for(const [i,a]of sprites.entries()){
 html+=`<section class="page">${header('Spritesheet ativa · 96 × 192 pixels',a.title)}<p>Grade 3 × 4 · Células de 32 × 48 pixels · Fundo transparente.<br>Colunas: passo esquerdo, parada e passo direito.</p><div class="sheet-layout"><div class="sheet"><img src="${a.uri}" alt="${a.title}: spritesheet correta"><div class="grid-overlay"></div></div><div class="legend">${directions.map((d,j)=>`<div class="row-label">Linha ${j+1}<h3>${d}</h3><small>${j*48} a ${j*48+47} px</small></div>`).join('')}</div></div><p class="path">${escape(a.file)}</p><p class="note">Pés na linha y = 46 de cada célula. Âncora usada pelo jogo: (16, 47). A prévia foi ampliada com pixels nítidos; o arquivo original não foi alterado.</p>${footer(i+2)}</section>`;
}
html+=`<section class="page">${header('Arquivos de produção','Originais preservados')}<p>As folhas maiores permanecem no repositório como fonte. O jogo usa as versões normalizadas mostradas nas páginas anteriores.</p><div class="raw-pair">${assets.filter(a=>a.kind==='source').map(a=>`<div><h3>${escape(a.title)}</h3><img src="${a.uri}" alt="${escape(a.title)}"><p class="path">${escape(a.name)}</p><p class="note">${a.width} × ${a.height} pixels</p></div>`).join('')}</div><p class="note">Recortes, espaçamentos e dimensões do arquivo de produção não definem a grade em execução. A grade regular, os pés alinhados e a escala são verificados nas versões 96 × 192.</p>${footer(4)}</section>`;
for(const [index,character]of ['lia','carlos'].entries()){
 const portraits=assets.filter(a=>a.kind==='portrait'&&a.name.startsWith(character+'_'));
 const sprite=sprites.find(a=>a.title.toLowerCase()===character);
 html+=`<section class="page">${header('Retratos de diálogo',character==='lia'?'Lia · engenheira ambiental':'Carlos · prefeito de VerdeVale')}<p>${character==='lia'?'Apresenta o problema, orienta o planejamento e comemora a recuperação.':'Apresenta a missão pelo rádio e reage à avaliação do projeto.'}</p><div class="portrait-grid">${portraits.map(a=>`<div class="portrait-card"><img src="${a.uri}" alt="${escape(a.title)}"><h3>${escape(a.title.split(' — ')[1])}</h3><code>${escape(a.name)}</code><p class="note">${escape(a.use)}</p></div>`).join('')}</div>${sprite?`<h3>A Lia no mapa</h3><p>As expressões acima são retratos de conversa. A exploração usa os quadros direcionais da spritesheet, mantendo a mesma identidade.</p><div class="poses">${directions.map((d,row)=>`<div class="pose-wrap"><div class="pose" style="background-image:url('${sprite.uri}');background-size:288px 576px;background-position:-96px -${row*144}px"></div><small>${d}</small></div>`).join('')}</div>`:`<h3>Reações durante o teste</h3><p>Pensativo enquanto o jogador planeja; preocupado quando o caminho corta árvores ou falha; feliz quando o carrinho chega ao viveiro.</p><p class="note">Carlos participa por retratos e pelo rádio. Esta versão não usa uma spritesheet de caminhada para ele.</p>`}${footer(index+5)}</section>`;
}
html+=`<section class="page">${header('Prévias renderizadas pelo Godot','Os mesmos arquivos, no jogo')}<img class="screen" src="${screens.world}" alt="Exploração com jogador e Lia novos"><p class="caption">Exploração: o jogador novo substitui o boneco procedural. A Lia usa a folha normalizada.</p><img class="screen" src="${screens.task}" alt="Planejador e retrato de Carlos"><p class="caption">Primeira tarefa: o retrato do Carlos reage ao planejamento e ao teste do carrinho.</p>${footer(7)}</section>`;
html+=`<section class="page">${header('Rastreabilidade dos arquivos','O que foi integrado')}<p>Referências do jogo: <b>scripts/exploration/character_art.gd</b> e <b>scripts/exploration/exploration.gd</b>. Os dois personagens usam células iguais e a mesma âncora dos pés.</p><table class="files"><thead><tr><th>Arquivo em assets/art/raw/</th><th>Dimensões</th><th>Uso</th></tr></thead><tbody>${assets.map(a=>`<tr><td>${escape(a.name)}<div class="hash">SHA-256: ${a.sha256.slice(0,16)}…</div></td><td>${a.width} × ${a.height}</td><td>${escape(a.use)}</td></tr>`).join('')}</tbody></table><p class="note" style="margin-top:7mm">O manifesto completo está em docs/sprites-manifest.json, com os hashes completos de cada arquivo. Os PNGs originais são preservados. Grade, transparência, margens, direção dos quadros e alinhamento dos pés são verificados pelos testes do projeto.</p>${footer(8)}</section></body></html>`;
const browser=await chromium.launch({headless:true,...(process.env.CHROMIUM_PATH?{executablePath:process.env.CHROMIUM_PATH}:{})});
try{
 const page=await browser.newPage({viewport:{width:794,height:1123}});
 await page.setContent(html,{waitUntil:'load'});
 await page.evaluate(()=>document.fonts.ready);
 const broken=await page.evaluate(()=>Array.from(document.images).filter(i=>!i.complete||!i.naturalWidth).map(i=>i.alt));
 if(broken.length)throw new Error('Imagens não carregadas: '+broken);
 const errors=await page.evaluate(()=>Array.from(document.querySelectorAll('.page')).map((p,i)=>({page:i+1,overflow:p.scrollHeight>p.clientHeight+1,footer:p.querySelector('footer').previousElementSibling.getBoundingClientRect().bottom>p.querySelector('footer').getBoundingClientRect().top})).filter(p=>p.overflow||p.footer));
 if(errors.length)throw new Error('Layout: '+JSON.stringify(errors));
 await page.pdf({path:path.join(root,'docs/EcoCity-Sprites.pdf'),format:'A4',preferCSSPageSize:true,printBackground:true});
 await fs.writeFile(path.join(root,'docs/sprites-manifest.json'),JSON.stringify({title:'EcoCity — Sprites do jogo',pages:8,grid:{columns:3,rows:4,cell:[32,48],directions:['down','left','right','up'],columns_order:['left_step','idle','right_step'],feet_y:46,foot_anchor:[16,47]},assets:assets.map(({uri,...metadata})=>metadata)},null,2)+'\n');
 await fs.writeFile('/tmp/ecocity-sprites-catalog.html',html);
 for(const i of [0,1,4,6])await page.locator('.page').nth(i).screenshot({path:`/tmp/ecocity-sprite-catalog-${i+1}.png`});
 console.log(JSON.stringify({pdf:'docs/EcoCity-Sprites.pdf',pages:8,assets:assets.length,loadedImages:await page.locator('img').count()},null,2));
}finally{await browser.close();}
