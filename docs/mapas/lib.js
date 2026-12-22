let s=7;const R=()=>{s=(s*16807)%2147483647;return s/2147483647};const J=a=>(R()-.5)*2*a;
const INK='#2e2317',RED='#8a2f1d',BLUE='#4c6470',GOLD='#a06a14';let out='';const add=t=>out+=t;
const P=(d,o={})=>add(`<path d="${d}" fill="${o.f||'none'}" stroke="${o.s||INK}" stroke-width="${o.w||2}" ${o.d?`stroke-dasharray="${o.d}"`:''} opacity="${o.o||1}" stroke-linecap="round" stroke-linejoin="round"/>`);
function curve(p){let d=`M${p[0]}`;for(let i=0;i<p.length-1;i++){const a=p[i-1]||p[i],b=p[i],c=p[i+1],e=p[i+2]||c;
 d+=`C${b[0]+(c[0]-a[0])/6},${b[1]+(c[1]-a[1])/6} ${c[0]-(e[0]-b[0])/6},${c[1]-(e[1]-b[1])/6} ${c}`}return d}
function pts(p,n=14){const r=[];for(let i=0;i<p.length-1;i++){const a=p[i-1]||p[i],b=p[i],c=p[i+1],e=p[i+2]||c;for(let k=0;k<n;k++){const t=k/n,t2=t*t,t3=t2*t;
 r.push([0,1].map(j=>.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-e[j])*t2+(3*b[j]-a[j]-3*c[j]+e[j])*t3)))}}r.push(p[p.length-1]);return r}
const near=(x,y,L,d)=>L.some(q=>Math.hypot(q[0]-x,q[1]-y)<d);
function river(p,w){P(curve(p),{w:w+7});P(curve(p),{s:'#a9b0a2',w:w});const q=pts(p,10);
 for(let i=3;i<q.length-3;i+=2){const o=J(w*.32),x=q[i][0]+o,y=q[i][1]+J(5),dx=q[i+1][0]-q[i-1][0],dy=q[i+1][1]-q[i-1][1],l=Math.hypot(dx,dy)||1;
 P(`M${x-dx/l*13},${y-dy/l*13}q${dx/l*13+4},${dy/l*13} ${dx/l*26},${dy/l*26}`,{s:BLUE,w:1.6,o:.75})}}
function pine(x,y,h){add(`<g transform="translate(${x},${y})">`);P(`M0,0V${-h*.2}`,{w:2.4});for(let k=0;k<3;k++){const b=-h*(.16+k*.25),w=h*(.30-k*.075);P(`M${-w},${b}Q0,${b+5} ${w},${b}L0,${b-h*.38}Z`,{f:k?'#5d5f47':'#53563f',w:1.5})}add('</g>')}
function wood(n,x0,y0,x1,y1,avoid,d,h=46){const t=[];let g=0;while(t.length<n&&g++<n*60){const x=x0+R()*(x1-x0),y=y0+R()*(y1-y0);if(!near(x,y,avoid,d)&&!near(x,y,t,25))t.push([x,y])}t.sort((a,b)=>a[1]-b[1]).forEach(q=>pine(q[0],q[1],h*(.8+R()*.45)))}
function cliff(p){const q=pts(p,9);P(curve(p),{w:4.5});for(let i=0;i<q.length-1;i++){const dx=q[i+1][0]-q[i][0],dy=q[i+1][1]-q[i][1],l=Math.hypot(dx,dy)||1,h=24+R()*26;P(`M${q[i]}l${-dy/l*h+J(4)},${dx/l*h+J(4)}`,{w:1.7,o:.8});P(`M${q[i][0]+dx/2},${q[i][1]+dy/2}l${-dy/l*h*.5},${dx/l*h*.5}`,{w:1.2,o:.65})}}
function house(x,y,w,h,a=0,f='#8d7a5c'){add(`<g transform="translate(${x},${y}) rotate(${a})">`);P(`M${-w/2},${-h/2}h${w}v${h}h${-w}Z`,{f,w:3});P(`M${-w/2},0H${w/2}`,{w:2.4});for(let i=1;i<w/11;i++){P(`M${-w/2+i*11},${-h/2}V0`,{w:1,o:.55});P(`M${-w/2+i*11+4},0V${h/2}`,{w:1,o:.4})}P(`M${-w/2},0h${w}v${h/2}h${-w}Z`,{f:'rgba(46,35,23,.22)',w:.1});add('</g>')}
function wheel(x,y,l,w,a=0){add(`<g transform="translate(${x},${y}) rotate(${a})">`);P(`M${-l/2},${-w/2}h${l}v${w}h${-l}Z`,{f:'#6d5a40',w:3});for(let i=1;i<l/10;i++)P(`M${-l/2+i*10},${-w/2-5}v${w+10}`,{w:2});add('</g>')}
function stone(x,y,r){add(`<circle cx="${x}" cy="${y}" r="${r+9}" fill="#e2b04a" opacity=".35"/><circle cx="${x}" cy="${y}" r="${r}" fill="#c3b492" stroke="${INK}" stroke-width="3"/><circle cx="${x}" cy="${y}" r="${r*.24}" fill="${INK}"/>`);for(let i=0;i<8;i++){const a=i*.785;P(`M${x+Math.cos(a)*r*.4},${y+Math.sin(a)*r*.4}L${x+Math.cos(a+.2)*r*.86},${y+Math.sin(a+.2)*r*.86}`,{w:1.5,s:GOLD})}}
function bridge(x,y,l,w,a){add(`<g transform="translate(${x},${y}) rotate(${a})">`);P(`M${-l/2},${-w/2}h${l}v${w}h${-l}Z`,{f:'#b8a888',w:3.2});for(let i=1;i<l/13;i++)P(`M${-l/2+i*13},${-w/2}v${w}`,{w:1.2,o:.6});add('</g>')}
let top_='';const T=(x,y,t,o={})=>top_+=`<text x="${x}" y="${y}" font-size="${o.z||27}" text-anchor="${o.a||'middle'}" fill="${o.c||INK}" ${o.i?'font-style="italic"':''} paint-order="stroke" stroke="#d9c7a0" stroke-width="7" stroke-linejoin="round">${t}</text>`;
const N=(x,y,n,c=RED)=>top_+=`<circle cx="${x}" cy="${y}" r="23" fill="${c}" stroke="#f0dfb8" stroke-width="3"/><text x="${x}" y="${y+9.5}" font-size="29" font-weight="500" text-anchor="middle" fill="#f7ead0">${n}</text>`;
const chest=(x,y)=>top_+=`<g transform="translate(${x},${y})"><path d="M-15,-3Q-15,-14 0,-14T15,-3V11H-15Z" fill="#a0742c" stroke="${INK}" stroke-width="2.6"/><path d="M-15,-2H15M0,-4v7" stroke="${INK}" stroke-width="2.6"/></g>`;
function page(W,H,extra=''){document.body.innerHTML=`<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" style="display:block;font-family:'EB Garamond'"><defs>
<filter id="wob" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".022" numOctaves="2" seed="4"/><feDisplacementMap in="SourceGraphic" scale="5"/></filter>
<filter id="pap" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".006 .008" numOctaves="5" seed="11"/><feColorMatrix values="0 0 0 0 .36  0 0 0 0 .25  0 0 0 0 .12  1.5 0 0 0 -.55"/></filter>
<filter id="gr" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".7" numOctaves="2"/><feColorMatrix values="0 0 0 0 .2  0 0 0 0 .13  0 0 0 0 .06  0 .5 0 0 -.17"/></filter>
<radialGradient id="vig" r=".75"><stop offset=".55" stop-color="#2a1a0a" stop-opacity="0"/><stop offset="1" stop-color="#2a1a0a" stop-opacity=".62"/></radialGradient></defs>
<rect width="100%" height="100%" fill="#d6c39a"/><rect width="100%" height="100%" filter="url(#pap)" opacity=".75"/><g filter="url(#wob)">${out}</g><rect width="100%" height="100%" filter="url(#gr)" opacity=".5"/><rect width="100%" height="100%" fill="url(#vig)"/>
<rect x="22" y="22" width="${W-44}" height="${H-44}" fill="none" stroke="${INK}" stroke-width="3" opacity=".7"/>${top_}${extra}</svg>`}

function band(a,W,t){top_+=`<rect x="0" y="1200" width="${W}" height="130" fill="#2a2118"/><text x="${W/2}" y="1236" font-size="25" font-style="italic" text-anchor="middle" fill="#cdb98c">${t}</text>`;
const w=(W-70)/a.length;a.forEach((q,i)=>{const x=60+i*w;N(x,1283,q[0]);top_+=`<text x="${x+33}" y="1292" font-size="27" fill="#eadcb8">${q[1]}</text>`;if(i<a.length-1)top_+=`<path d="M${x+w-44},1274l9,9l-9,9" fill="none" stroke="#cdb98c" stroke-width="3" stroke-linecap="round"/>`})}
