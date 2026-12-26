// SPDX-License-Identifier: Apache-2.0
/**
 * Generate the site as ordinary multi-page HTML. All paths stay relative.
 * No package manager, server, tracking script, or bundler required.
 */
import {readFileSync,writeFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {guides} from './guides.mjs';
const read = name => readFileSync(new URL(name, import.meta.url),'utf8');
const write = (file,html) => writeFileSync(new URL('../site/'+file,import.meta.url),html+'\n');
const project='https://github.com/codling-app/codling', burrow='https://github.com/codling-app/burrow', x='https://x.com/CodlingApp', developer='https://x.com/kik_kamal', ultraTeam='https://x.com/nexusrepo';
const images='assets/images/';
const glyphs={
 github:'<path stroke="none" fill="currentColor" d="M12 .7a11.56 11.56 0 0 0-3.66 22.52c.58.11.79-.25.79-.56l-.01-2.16c-3.22.7-3.9-1.36-3.9-1.36-.53-1.34-1.29-1.7-1.29-1.7-1.06-.72.08-.71.08-.71 1.17.08 1.78 1.2 1.78 1.2 1.04 1.78 2.73 1.27 3.4.98.1-.75.41-1.26.74-1.55-2.56-.29-5.26-1.28-5.26-5.71 0-1.26.45-2.29 1.19-3.1-.12-.29-.52-1.47.12-3.06 0 0 .98-.32 3.2 1.19a11.1 11.1 0 0 1 5.8 0c2.22-1.51 3.2-1.19 3.2-1.19.64 1.59.24 2.77.12 3.06.74.81 1.19 1.84 1.19 3.1 0 4.44-2.71 5.41-5.29 5.7.42.36.79 1.06.79 2.14v3.17c0 .31.21.68.8.56A11.56 11.56 0 0 0 12 .7Z"/>',
 box:'<path d="M2 7 12 2l10 5-10 5L2 7Zm2 1v9l8 5 8-5V8"/>',
 plus:'<path d="M5 12h14M12 5v14"/>',
 lock:'<rect x="4" y="10" width="16" height="12" rx="3"/><path d="M7 10V7a5 5 0 0 1 10 0v3M12 15v2"/>',
 alert:'<path d="M10 4a2.3 2.3 0 0 1 4 0l8 14a2.1 2.1 0 0 1-2 3H4a2.1 2.1 0 0 1-2-3Z M12 9v5M12 17h.01"/>',
 error:'<rect x="2" y="4" width="20" height="15" rx="4"/><path d="m6 9 3 3-3 3m7 0h4"/>',
 activity:'<path d="M2 12h5l3-8 4 16 3-8h5"/>',
 card:'<rect x="2" y="4" width="20" height="16" rx="3"/><path d="M2 10h20M6 15h4"/>',
 update:'<path d="M3 10a9 9 0 0 1 16-4l2 3m0-6v6h-6M21 14a9 9 0 0 1-16 4l-2-3m0 6v-6h6"/>',
 page:'<rect x="4" y="2" width="16" height="20" rx="3"/><path d="M8 7h8m-8 5h8m-8 5h5"/>',
 phone:'<rect x="6" y="2" width="12" height="20" rx="3"/><path d="M11 18h2"/>',
 tablet:'<rect x="3" y="2" width="18" height="20" rx="3"/><path d="M11 18h2"/>',
 shield:'<path d="M12 2 3.5 5v6c0 6 6 10.2 8.5 11 2.5-.8 8.5-5 8.5-11V5Zm-4 10 3 3 5-6"/>',
 code:'<path d="m7 7-5 5 5 5 M17 7l5 5-5 5 M14 3l-4 18"/>',
 stack:'<path d="m2 7 10-5 10 5-10 5Zm0 5 10 5 10-5M2 17l10 5 10-5"/>',
 copy:'<rect x="8" y="8" width="13" height="13" rx="3"/><path d="M16 5a2 2 0 0 0-2-2H6a3 3 0 0 0-3 3v8a2 2 0 0 0 2 2"/>',
 back:'<path d="m15 6-6 6 6 6"/>',
 undo:'<path d="m9 3-6 6 6 6M3 9h11a6 6 0 1 1 0 12h-3"/>',
 x:'<path stroke="none" fill="currentColor" d="M18.24 2.25h3.31l-7.23 8.26 8.5 11.24h-6.65l-5.21-6.82-5.97 6.82H1.68l7.73-8.84L1.25 2.25h6.83l4.71 6.23Zm-1.16 17.52h1.83L7.08 4.13H5.12Z"/>'
};
const icon = key => `<svg class="glyph" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.85" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${glyphs[key]}</svg>`;
const home = (here=false)=>here?'':'index.html';
const brand=href=>`<a class="brand" href="${href}" aria-label="Codling home"><span class="brand-art" aria-hidden="true"></span>Codling</a>`;
function header(here) {
 const url=home(here);
 const dots=Array.from({length:9},(_,j)=>Array.from({length:9},(_,i)=>{
   const r=Math.hypot(i-4,j-4);
   if(r>4.05||r>3.05&&i!==4&&j!==4&&Math.abs(i-4)!==Math.abs(j-4))return '';
   return `<circle cx="${2+i*3}" cy="${2+j*3}" r="${r>3?.8:1.08}"/>`;
 }).join('')).join('');
 return `<a class="skip" href="#main">Skip to content</a>
<div class="ambient" aria-hidden="true"><i></i><i></i></div>
<header class="mast wrap">
  <div class="nav-glass glass">
    ${brand(url+'#main')}
    <button class="menu-trigger glass" aria-expanded="false" aria-controls="links" aria-label="Menu"><i></i><i></i></button>
    <nav class="nav-links" id="links" aria-label="Main">
      <a href="${url}#features">Features</a>
      <a href="${url}#devices">Devices</a>
      <a href="${url}#docs">Docs</a>
      <a class="gh glass" href="${project}">${icon('github')} GitHub</a>
    </nav>
  </div>
  <button class="cord" aria-label="Switch to dark mode" title="Pull or click to change appearance">
    <span class="wire"></span><span class="switch"><svg viewBox="0 0 28 28" aria-hidden="true">${dots}</svg></span>
  </button>
</header>`
}
function footer(here) {
 const url=home(here);
 return `<footer class="wrap">
 <div class="footnav">${brand(url+'#main')}<nav aria-label="Footer">
 <a href="${url}#inside">Screenshots</a><a href="${url}#devices">Devices</a><a href="${url}#docs">Guides</a><a href="reporting.html">Security</a><a href="${project}/blob/main/LICENSE">License</a><a href="${x}">X</a><a href="#main">Back to top</a>
 </nav></div>
 <p>Made by <strong>Ultra Team</strong>, developed by <a href="${developer}">@kik_kamal</a>. Codling uses the <a href="${project}/blob/main/LICENSE">Apache 2.0 license</a>. Codling and Burrow names and logos are excluded.</p>
 <p>Burrow and Codling are funded by <a href="${ultraTeam}">Ultra Team</a>. No donations, no ads, no tracking. Ultra Team is committed to maintaining them for at least ten years.</p>
 <p>Independent of SaurikIT, Cydia, Sileo and Zebra. For security concerns, read the <a href="${project}/blob/main/SECURITY.md">reporting policy</a>.</p>
 <p>No cookies or trackers. Your theme preference stays in this browser.</p>
</footer>`
}
function page(title,description,content,here=false) {
 return `<!doctype html>
<!-- SPDX-License-Identifier: Apache-2.0 -->
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<meta name="robots" content="noindex,nofollow">
<meta name="referrer" content="no-referrer">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'self'; style-src 'self'; img-src 'self'; font-src 'self'; base-uri 'none'; form-action 'none'">
<meta name="theme-color" content="#dfedff">
<meta name="description" content="${description}">
<title>${title}</title>
<link rel="icon" href="${images}favicon.png" type="image/png">
<link rel="apple-touch-icon" href="${images}apple-touch-icon.png">
<link rel="preload" href="assets/type/inter.woff2" as="font" type="font/woff2" crossorigin>
<script src="theme.js"></script>
<link rel="stylesheet" href="style.css">
${here?'<link rel="stylesheet" href="gallery.css">':''}
<script defer src="site.js"></script>
${here?'<script defer src="gallery.js"></script>':''}
</head>
<body>
${header(here)}
<main id="main">
${content}
</main>
${footer(here)}
</body>
</html>`
}
const overview=[
 ['undo','Undo changes','Restore your previous packages.','undo'],
 ['safe','Safe Mode','Isolate a crashing tweak with Burrow.','safe-mode'],
 ['device','Compatibility','Check iOS support before installing.','compatibility']
];
const facts=[
 ['lock','Signed sources','Codling checks a repository’s signature before installation. When a source is unsigned, you see a warning and decide whether to proceed.','security'],
 ['alert','Piracy warnings','Codling flags repositories cited in published reports of unauthorized distribution. The lookup happens on your device. You still choose which sources to use.','source-warnings'],
 ['error','Errors in plain words','If an operation stops partway through, Codling explains what interrupted it and offers to finish the remaining work.'],
 ['activity','System check','Check that the helper has the required privileges and that installed packages have their dependencies. Both checks leave the device unchanged.'],
 ['card','Paid packages','Sign in with a repository’s payment provider to purchase a package or retrieve one you already own. The payment interface also works with participating providers used by other package managers.','repositories'],
 ['update','Updates','Look for the update count on the app icon or the Installed tab. Choose Upgrade All to apply the available updates together.'],
 ['page','Package pages','Codling renders native descriptions with your system fonts and colors. Web descriptions open inside the app.','repositories']
];
const titles={security:'Security review',repositories:'For repository owners',developers:'For tweak developers'};
const homeContent=`
<section class="wrap hero" aria-labelledby="headline">
 <div class="copy">
   <a class="testing" href="#get">In testing</a>
   <h1 id="headline">Install with<br><em>a way back.</em></h1>
   <p>An open-source package manager for jailbroken iPhones and iPads. Undo your last change if something goes wrong.</p>
   <div class="actions"><a class="cta glass blue" href="#get">${icon('box')} Get Codling</a>
     <a class="cta glass" href="${project}">${icon('github')} View source</a></div>
 </div>
 <div class="hero-art" role="img" aria-label="A floating blue glass lid above the Codling box, encircled by an undo arrow"></div>
</section>
<section class="wrap features" id="features" aria-labelledby="feature-title">
 <h2 class="rule" id="feature-title">Features</h2>
 <div class="cards">${overview.map(([art,title,caption,key])=>`<a class="feature glass lift" href="${key}.html">
 <span class="emblem ${art}" aria-hidden="true"></span>
 <div><h3>${title}</h3><p>${caption}</p></div></a>`).join('\n')}</div>
</section>
${read('gallery.html')}
<section class="wrap split band" id="packages">
 <div class="side">
  <h2 class="headline">Know what <em>you’re installing.</em></h2>
  <p>Check the source, review the package and follow the changes on your device.</p>
 </div>
 <div class="faq">${facts.map(([glyph,title,body,file],i)=>`<details class="glass"${i===0?' open':''}>
  <summary>${icon(glyph)}<span>${title}</span>${icon('plus')}</summary>
  <p>${body}${file?' <a href="'+file+'.html">'+guides[file].link+'</a>':''}</p>
 </details>`).join('\n')}</div>
</section>
<section class="wrap band split ios" id="ios">
 <div class="side">
  <h2 class="headline">Made for <em>iOS.</em></h2>
  <p>Codling uses Swift and SwiftUI with apt and dpkg. Browse your saved packages while sources refresh in the background.</p>
  <p>It follows your appearance and text size, works with VoiceOver and respects Reduce Motion.</p>
 </div>
 <div class="glass results">
  <h3>Refreshing 14 sources</h3>
  <p>Average time on one iPhone 14 Pro Max over 5G.</p>
  <div class="measure"><span>Codling</span><strong>2.2 s</strong></div><div class="rail"><i></i></div>
  <div class="measure"><span>Sileo</span><strong>4.0 s</strong></div><div class="rail second"><i></i></div>
  <a href="performance.html">See how the team measured it</a>
 </div>
</section>
<section id="devices" class="wrap band" aria-labelledby="devices-title">
 <h2 class="rule" id="devices-title">Devices</h2>
 <div class="split">
  <div class="side">
   <h3 class="headline">Check your <em>device.</em></h3>
   <p>You’ll need iOS or iPadOS 15 or later and a supported Dopamine jailbreak. Rootful support is outside the plan for 1.0.</p>
   <a class="read" href="compatibility.html">Review package compatibility</a>
  </div>
  <div class="glass support">
   <div class="spec">${icon('phone')}<strong>iPhone</strong><span>XS, XR or newer</span></div>
   <div class="spec">${icon('tablet')}<strong>iPad</strong><span>A12 chip or newer</span></div>
   <h4>Choose your jailbreak</h4>
   <div class="segment glass" role="group" aria-label="Jailbreak type">
    <button type="button" data-build="rootless" aria-pressed="true">Rootless</button>
    <button type="button" data-build="roothide" aria-pressed="false">RootHide</button>
   </div>
   <div aria-live="polite" class="build-notes"><p id="rootless">Dopamine <code>iphoneos-arm64</code></p>
   <p id="roothide">Dopamine (RootHide) <code>iphoneos-arm64e</code></p></div>
   <details><summary>Tested devices${icon('plus')}</summary>
    <ul class="tests"><li>iPhone 14 Pro Max · iOS 16.3.1 · Rootless</li><li>iPad (8th generation) · iPadOS 17.5.1 · Rootless</li><li>iPhone 11 Pro Max · iOS 26.0 · Rootless</li><li>iPhone XS Max · iOS 18.1.1 · RootHide</li></ul>
   </details>
  </div>
 </div>
</section>
<section id="docs" class="wrap band">
 <h2 class="rule">Docs</h2>
 <h3 class="headline">Read how <em>it works.</em></h3>
 <div class="cards docs-grid">${Object.entries(titles).map(([key,title])=>`<a href="${key}.html" class="glass lift doc-tile">
 <div class="medal">${icon(guides[key].icon)}</div>
 <h4>${title}</h4><p>${guides[key].small}</p><strong>Read guide</strong></a>`).join('\n')}</div>
 <nav aria-label="More reading" class="chips">${['migration','accuracy','source-warnings','performance','reporting'].map(key=>`<a class="glass lift chip" href="${key}.html">${guides[key].link}</a>`).join('\n')}</nav>
</section>
<section class="wrap split band open" id="open">
 <div class="side"><h2 class="headline">Neutral <em>and open.</em></h2>
 <p>Ultra Team funds Codling and <a href="${burrow}">Burrow</a>. The project has no advertising, paid rankings, tracking or donations.</p>
 <p><a href="https://nexusjb.com">Nexus</a> comes preconfigured. You can remove it just like any other source.</p></div>
 <div class="glass verify">
  <h3>Verify a build</h3>
  <p>Codling’s GitHub Actions builds include provenance attestations. Replace the example filename with the package you have.</p>
  <div class="segment glass" role="group" aria-label="Build repository">
   <button data-repo="current" aria-pressed="true">Current</button>
   <button data-repo="earlier" aria-pressed="false">Through rc.8</button>
  </div>
  <div class="command"><code id="command">gh attestation verify com.nexusjb.codling_&lt;version&gt;_iphoneos-arm64.deb --repo codling-app/codling</code>
   <button id="copy-code" aria-label="Copy verification command">${icon('copy')}</button>
  </div>
  <span id="feedback" role="status"></span>
  <p class="note">For packages built before December 21, 2026, through 0.1.0~rc.8, use <code>--repo Nexus-jb/codling</code>.</p>
 </div>
</section>
<section id="get" class="wrap">
 <div class="glass get-panel">
  <img src="${images}codling-icon.webp" alt="" width="512" height="512" loading="lazy">
  <div><h2 class="headline">Get <em>Codling.</em></h2>
  <p>The app is still in testing. It isn’t ready for everyday use. Follow development and release candidates on GitHub until version 1.0.</p>
  <div class="actions"><a class="cta glass blue" href="${project}">${icon('github')} Follow Codling</a>
   <a class="cta glass" href="${burrow}">${icon('github')} Follow Burrow</a>
   <a class="cta glass" href="${x}">${icon('x')} Follow on X</a></div></div>
 </div>
</section>
<section id="developer" class="wrap" aria-labelledby="developer-title">
 <div class="glass developer-card">
  <img src="${images}kik-kamal.webp" alt="Kik Kamal" width="480" height="480" loading="lazy">
  <h2 id="developer-title">Kik Kamal</h2>
  <p>Developer · Ultra Team</p>
  <a class="cta glass blue" href="${developer}">${icon('x')} Follow @kik_kamal</a>
 </div>
</section>`;
write('index.html',page('Codling · Install with a way back.','Open-source package management for jailbroken iPhones and iPads, with a way to undo the last change.',homeContent,true));

for(const [key,g] of Object.entries(guides)){
 const isFeature=['undo','safe-mode','compatibility'].includes(key);
 const backTo=isFeature?'features':'docs';
 const action=g.url?`<a class="cta glass blue" href="${g.url}">${icon('github')}${g.btn||'Read the full guide'}</a>`:'<a class="cta glass blue" href="index.html#inside">See the app</a>';
 const contents=`
 <article class="wrap detail">
  <nav class="crumb" aria-label="Breadcrumb"><a href="index.html#${backTo}">${icon('back')}${isFeature?'Features':'Docs'}</a></nav>
  <div class="detail-grid">
   <div class="intro">
    ${isFeature?'<span class="emblem '+overview.find(a=>a[3]===key)[0]+'" aria-hidden="true"></span>':'<div class="medal">'+icon(g.icon)+'</div>'}
    <h1>${g.title}</h1>
    <p>${g.lead}</p>
    ${action}
   </div>
   <div class="article-body">
   ${g.blocks.map(([heading,body])=>`<section class="glass"><h2>${heading}</h2>${body}</section>`).join('\n')}
   </div>
  </div>
  <aside class="related"><h2 class="rule">Related</h2>
   <div class="chips">${g.related.map(id=>`<a href="${id}.html" class="glass chip lift">${guides[id].link}</a>`).join('')}<a href="index.html#get" class="glass chip lift">Get Codling</a></div>
  </aside>
 </article>`;
 write(key+'.html',page(g.link+' · Codling',g.small||g.lead,contents));
}
console.log('Built',Object.keys(guides).length+1,'pages in',fileURLToPath(new URL('../site/',import.meta.url)));
