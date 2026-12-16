function loadWizGLB(){if(!THREE.GLTFLoader)return;const sc=document.createElement('script');sc.src='models/mago.js';sc.onload=()=>{const bs=atob(window.MAGO_GLB||''),u=new Uint8Array(bs.length);for(let i=0;i<bs.length;i++)u[i]=bs.charCodeAt(i);new THREE.GLTFLoader().parse(u.buffer,'',gl=>{try{buildWizGLB(gl)}catch(e){console.warn('mago.glb',e)}},e=>console.warn('mago.glb falhou',e))};sc.onerror=()=>console.warn('mago.js falhou');document.head.appendChild(sc)}
function skinOutline(m,t){const ol=new THREE.MeshBasicMaterial({color:'#1c1008',side:THREE.BackSide,skinning:true});ol.onBeforeCompile=sh=>{sh.vertexShader=sh.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\ntransformed += normal * '+t.toFixed(3)+';')};
 const o=new THREE.SkinnedMesh(m.geometry,ol);o.bind(m.skeleton,m.bindMatrix);o.frustumCulled=false;o.userData.noOL=1;m.parent.add(o);o.position.copy(m.position);o.quaternion.copy(m.quaternion);o.scale.copy(m.scale);return o}
function buildWizGLB(gl){const g=new THREE.Group(),r=gl.scene;g.add(r);const cache={},sk=[];
 r.traverse(o=>{if(!o.isMesh)return;sk.push(o);o.frustumCulled=false;const mats=Array.isArray(o.material)?o.material:[o.material];
  const nm=mats.map(m=>{const n=m.name;if(!cache[n]){const c=m.color.clone().convertLinearToSRGB();const hs={};c.getHSL(hs);if(!/^(Hair|HairDark|Eye|Skin|SkinDark)$/.test(n))c.setHSL(hs.h,Math.min(1,hs.s*1.2),hs.l*.82);const op={skinning:!!o.isSkinnedMesh};
   if(n==='Orb'||n==='Gem')Object.assign(op,{emissive:c,emissiveIntensity:n==='Orb'?1.2:.8});else if(n==='Trim'||n==='Gold')Object.assign(op,{emissive:'#5a3d00',emissiveIntensity:.35});
   cache[n]=mat(c,op)}return cache[n]});o.material=Array.isArray(o.material)?nm:nm[0]});
 for(const m of sk)if(m.isSkinnedMesh&&m.name!=='Orb')skinOutline(m,.022);
 const orbBone=r.getObjectByName('orb'),orbMesh=r.getObjectByName('Orb');if(orbMesh)orbMesh.visible=false;
 const orb=mesh(new THREE.IcosahedronGeometry(.13,1),new THREE.MeshToonMaterial({color:'#ffd35c',emissive:'#ffd35c',emissiveIntensity:1.3,gradientMap:grad()}));orb.userData.noOL=1;orbBone.add(orb);
 const halo=spr('#ffd35c',1.1,.7);orb.add(halo);const light=new THREE.PointLight('#ffd35c',1.6,10);orb.add(light);
 const mixer=new THREE.AnimationMixer(r),acts={};for(const c of gl.animations){const a=mixer.clipAction(c);acts[c.name]=a;if(c.name==='cast'||c.name==='hit'||c.name==='die'){a.setLoop(THREE.LoopOnce);a.clampWhenFinished=c.name==='die'}}
 if(acts.idle)acts.idle.play();g.add(blob(.85));
 g.userData={glb:1,orb,light,halo,mixer,acts,cur:'idle',castT:0,castOn:0,body:new THREE.Object3D(),cape:new THREE.Object3D(),hatTip:new THREE.Object3D(),rarm:new THREE.Object3D(),staff:new THREE.Object3D(),hatBase:0};
 mixer.addEventListener('finished',e=>{const u=g.userData;if(e.action===acts.cast||e.action===acts.hit){e.action.fadeOut(.15);u.oneShot=null}});
 const old=player;g.position.copy(old.position);g.rotation.copy(old.rotation);scene.remove(old);scene.add(g);player=g;
 const oc=old.userData.orb.material.color;setOrb('#'+oc.getHexString())}
function wizPlay(name){const u=player.userData,a=u.acts[name];if(!a||u.cur===name)return;const prev=u.acts[u.cur];a.reset().setEffectiveWeight(1).fadeIn(.2).play();if(prev)prev.fadeOut(.2);u.cur=name}
function wizShot(name){const u=player.userData,a=u.acts[name];if(!a)return;a.reset().setEffectiveWeight(1).fadeIn(.06).play();u.oneShot=name}

// início do wizAnim:
function wizAnim(dt,spd){const u=player.userData;if(u.glb){u.mixer.update(dt);wizPlay(spd>1.2?'walk':'idle');if(u.acts.walk)u.acts.walk.timeScale=clamp(spd/5,.6,1.6);
