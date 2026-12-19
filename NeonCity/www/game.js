(() => {
"use strict";
const canvas=document.getElementById("game"),mini=document.getElementById("miniMap"),mctx=mini.getContext("2d");
const $=id=>document.getElementById(id);
const gl=canvas.getContext("webgl",{alpha:false,antialias:true,powerPreference:"high-performance"});
if(!gl){$("toast").textContent="Este navegador não oferece WebGL."; $("toast").classList.add("show"); return;}
const WORLD=2600,CELL=520,ROAD=92,HALF=WORLD/2;
let W=innerWidth,H=innerHeight,dpr=1,last=0,elapsed=0,running=false,dayTime=0.28,night=0;
let money=1200,reputation=0,wanted=0,wantedTimer=0,weather=0,toastTimer=0,joyPointer=null;
const joy={x:0,y:0},keys=Object.create(null),controls={accel:false,brake:false,sprint:false};
const player={x:400,z:520,yaw:0,car:null,step:0,character:0};
const camera={x:400,y:8,z:534};
const characters=[{name:"DAVI",shirt:[0.11,0.68,0.60],pants:[0.08,0.15,0.21],skin:[0.72,0.48,0.32],hair:[0.10,0.08,0.07]},{name:"LIA",shirt:[0.86,0.38,0.29],pants:[0.13,0.18,0.28],skin:[0.83,0.62,0.46],hair:[0.16,0.09,0.06]}];
const missions=[
{name:"Entrega na Marina",x:2280,z:2350,reward:250,desc:"Leve a encomenda até o ponto dourado na costa."},
{name:"Volta pelo Centro",x:2250,z:480,reward:350,desc:"Encontre o próximo ponto na região central."},
{name:"Passeio no Mirante",x:1300,z:1320,reward:500,desc:"Chegue ao mirante e conclua o percurso."},
{name:"Parque da Cidade",x:350,z:2150,reward:650,desc:"Atravesse a cidade até o parque."}
];
let missionIndex=0,mission=missions[0];
const buildings=[],trees=[],lamps=[],pedestrians=[],cars=[],traffic=[];
let police=null,policeFlash=0;

function resize(){
 W=innerWidth;H=innerHeight;dpr=Math.min(devicePixelRatio||1,1.5);
 canvas.width=Math.max(1,Math.floor(W*dpr));canvas.height=Math.max(1,Math.floor(H*dpr));
 gl.viewport(0,0,canvas.width,canvas.height);
}
addEventListener("resize",resize);resize();

const vs=`attribute vec3 aPosition;attribute vec3 aNormal;uniform mat4 uMVP;uniform mat4 uModel;varying vec3 vNormal;varying vec3 vWorld;void main(){vec4 p=uModel*vec4(aPosition,1.0);vWorld=p.xyz;vNormal=normalize(mat3(uModel)*aNormal);gl_Position=uMVP*vec4(aPosition,1.0);}`;
const fs=`precision mediump float;uniform vec3 uColor;uniform vec3 uLightDir;uniform vec3 uCamera;uniform vec3 uFog;uniform float uNight;uniform float uRain;varying vec3 vNormal;varying vec3 vWorld;void main(){float diffuse=max(dot(normalize(vNormal),normalize(-uLightDir)),0.0);float light=0.30+diffuse*0.72;light*=mix(1.0,0.66,uNight);light*=mix(1.0,0.78,uRain);vec3 color=uColor*light;float fog=clamp((distance(vWorld,uCamera)-65.0)/560.0,0.0,0.72);color=mix(color,uFog,fog);gl_FragColor=vec4(color,1.0);}`;
function shader(type,source){const s=gl.createShader(type);gl.shaderSource(s,source);gl.compileShader(s);if(!gl.getShaderParameter(s,gl.COMPILE_STATUS))throw new Error(gl.getShaderInfoLog(s));return s}
const program=gl.createProgram();gl.attachShader(program,shader(gl.VERTEX_SHADER,vs));gl.attachShader(program,shader(gl.FRAGMENT_SHADER,fs));gl.linkProgram(program);
if(!gl.getProgramParameter(program,gl.LINK_STATUS))throw new Error(gl.getProgramInfoLog(program));
gl.useProgram(program);
const loc={pos:gl.getAttribLocation(program,"aPosition"),normal:gl.getAttribLocation(program,"aNormal"),mvp:gl.getUniformLocation(program,"uMVP"),model:gl.getUniformLocation(program,"uModel"),color:gl.getUniformLocation(program,"uColor"),light:gl.getUniformLocation(program,"uLightDir"),camera:gl.getUniformLocation(program,"uCamera"),fog:gl.getUniformLocation(program,"uFog"),night:gl.getUniformLocation(program,"uNight"),rain:gl.getUniformLocation(program,"uRain")};

function mesh(data){
 const b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(data),gl.STATIC_DRAW);
 return {buffer:b,count:data.length/6};
}
function face(out,a,b,c,d,n){
 const v=[...a,...n,...b,...n,...c,...n,...a,...n,...c,...n,...d,...n];out.push(...v);
}
function makeBox(){
 const o=[];
 face(o,[-.5,-.5,.5],[.5,-.5,.5],[.5,.5,.5],[-.5,.5,.5],[0,0,1]);
 face(o,[.5,-.5,-.5],[-.5,-.5,-.5],[-.5,.5,-.5],[.5,.5,-.5],[0,0,-1]);
 face(o,[-.5,-.5,-.5],[-.5,-.5,.5],[-.5,.5,.5],[-.5,.5,-.5],[-1,0,0]);
 face(o,[.5,-.5,.5],[.5,-.5,-.5],[.5,.5,-.5],[.5,.5,.5],[1,0,0]);
 face(o,[-.5,.5,.5],[.5,.5,.5],[.5,.5,-.5],[-.5,.5,-.5],[0,1,0]);
 face(o,[-.5,-.5,-.5],[.5,-.5,-.5],[.5,-.5,.5],[-.5,-.5,.5],[0,-1,0]);
 return mesh(o);
}
function makeSphere(segments=12,rings=8){
 const o=[];
 for(let y=0;y<rings;y++){const v0=y/rings,v1=(y+1)/rings,th0=v0*Math.PI,th1=v1*Math.PI;
  for(let x=0;x<segments;x++){const u0=x/segments,u1=(x+1)/segments,p0=u0*Math.PI*2,p1=u1*Math.PI*2;
   const point=(t,p)=>[Math.sin(t)*Math.cos(p),Math.cos(t),Math.sin(t)*Math.sin(p)];
   const a=point(th0,p0),b=point(th0,p1),c=point(th1,p1),d=point(th1,p0);
   face(o,a,b,c,d,a);
  }
 }
 return mesh(o);
}
function makeCylinder(segments=12){
 const o=[];
 for(let i=0;i<segments;i++){
  const a=i/segments*Math.PI*2,b=(i+1)/segments*Math.PI*2;
  const p=[Math.cos(a),-.5,Math.sin(a)],q=[Math.cos(b),-.5,Math.sin(b)];
  const r=[Math.cos(b),.5,Math.sin(b)],s=[Math.cos(a),.5,Math.sin(a)];
  const na=[Math.cos(a),0,Math.sin(a)],nb=[Math.cos(b),0,Math.sin(b)];
  o.push(...p,...na,...q,...nb,...r,...nb,...p,...na,...r,...nb,...s,...na);
  o.push(0,-.5,0,0,-1,0,...q,0,-1,0,...p);
  o.push(0,.5,0,0,1,0,...s,0,1,0,...r);
 }
 return mesh(o);
}
const box=makeBox(),sphere=makeSphere(),cylinder=makeCylinder();
function ident(){return new Float32Array([1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1])}
function mul(a,b){
 const o=new Float32Array(16);
 for(let c=0;c<4;c++)for(let r=0;r<4;r++)o[c*4+r]=a[r]*b[c*4]+a[4+r]*b[c*4+1]+a[8+r]*b[c*4+2]+a[12+r]*b[c*4+3];
 return o;
}
function trans(x,y,z){const m=ident();m[12]=x;m[13]=y;m[14]=z;return m}
function scale(x,y,z){const m=ident();m[0]=x;m[5]=y;m[10]=z;return m}
function rotY(a){const c=Math.cos(a),s=Math.sin(a);return new Float32Array([c,0,-s,0,0,1,0,0,s,0,c,0,0,0,0,1])}
function perspective(fovy,aspect,near,far){
 const f=1/Math.tan(fovy/2),nf=1/(near-far),o=new Float32Array(16);
 o[0]=f/aspect;o[5]=f;o[10]=(far+near)*nf;o[11]=-1;o[14]=2*far*near*nf;return o;
}
function norm(v){const l=Math.hypot(v[0],v[1],v[2])||1;return [v[0]/l,v[1]/l,v[2]/l]}
function cross(a,b){return [a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]}
function dot(a,b){return a[0]*b[0]+a[1]*b[1]+a[2]*b[2]}
function lookAt(eye,center,up){
 const z=norm([eye[0]-center[0],eye[1]-center[1],eye[2]-center[2]]),x=norm(cross(up,z)),y=cross(z,x);
 return new Float32Array([x[0],y[0],z[0],0,x[1],y[1],z[1],0,x[2],y[2],z[2],0,-dot(x,eye),-dot(y,eye),-dot(z,eye),1]);
}
let vp=ident(),cameraPos=[0,8,18],fogColor=[.49,.69,.76];
function draw(m,x,y,z,sx,sy,sz,color,yaw=0){
 const model=mul(mul(trans(x,y,z),rotY(yaw)),scale(sx,sy,sz));
 gl.uniformMatrix4fv(loc.model,false,model);gl.uniformMatrix4fv(loc.mvp,false,mul(vp,model));
 gl.uniform3fv(loc.color,color);gl.bindBuffer(gl.ARRAY_BUFFER,m.buffer);
 gl.enableVertexAttribArray(loc.pos);gl.vertexAttribPointer(loc.pos,3,gl.FLOAT,false,24,0);
 gl.enableVertexAttribArray(loc.normal);gl.vertexAttribPointer(loc.normal,3,gl.FLOAT,false,24,12);
 gl.drawArrays(gl.TRIANGLES,0,m.count);
}
const C={
 grass:[.22,.39,.29],asphalt:[.12,.15,.18],sidewalk:[.47,.49,.45],line:[.82,.78,.57],
 water:[.07,.36,.43],sand:[.65,.56,.39],white:[.82,.85,.83],dark:[.055,.075,.09],
 glass:[.11,.24,.29],window:[.24,.44,.52],tree:[.14,.37,.23],leaf:[.23,.49,.29],
 gold:[1,.69,.20],yellow:[.94,.74,.25],police:[.12,.22,.34]
};
const buildingColors=[[.56,.39,.31],[.69,.56,.42],[.35,.49,.54],[.48,.43,.56],[.65,.60,.47],[.30,.46,.42],[.62,.38,.36]];
const rand=n=>{const x=Math.sin(n*127.1+311.7)*43758.5453;return x-Math.floor(x)};
for(let gz=0;gz<5;gz++)for(let gx=0;gx<5;gx++){
 const baseX=gx*CELL+CELL/2,baseZ=gz*CELL+CELL/2;
 for(let k=0;k<3;k++){
  const rw=rand(gx*81+gz*17+k*12),rz=rand(gx*25+gz*91+k*13);
  const w=78+rw*105,d=72+rz*105,h=18+rand(gx*18+gz*55+k*5)*80;
  const x=baseX+(k-1)*135+(rand(gx*15+gz*31+k)*28),z=baseZ+(rand(gx*35+gz*14+k*5)-.5)*230;
  buildings.push({x,z,w,d,h,c:buildingColors[Math.floor(rand(gx*8+gz*21+k)*buildingColors.length)]});
 }
 for(let t=0;t<3;t++)trees.push({x:baseX+(rand(gx*35+gz*21+t)*220-110),z:baseZ+(rand(gx*19+gz*44+t*2)*220-110)});
}
for(let i=0;i<22;i++)pedestrians.push({x:100+rand(i+2)*2400,z:100+rand(i+21)*2400,yaw:rand(i+33)*Math.PI*2,speed:1.1+rand(i+9)*1.3,turn:rand(i+42)*3,originX:0,originZ:0});
const carColors=[[.79,.21,.16],[.12,.48,.61],[.84,.62,.22],[.63,.68,.68],[.24,.31,.55],[.72,.31,.49],[.19,.48,.37]];
for(let i=0;i<10;i++){
 const x=260+rand(i+88)*2150,z=250+rand(i+99)*2150;
 cars.push({x,z,yaw:rand(i+100)*Math.PI*2,speed:0,color:carColors[i%carColors.length],type:i%3===0?"suv":i%3===1?"compact":"sport",parked:true,stolen:false});
}
cars.push({x:455,z:520,yaw:0,speed:0,color:[.86,.57,.18],type:"compact",parked:true,stolen:false});
for(let i=0;i<14;i++)traffic.push({vertical:i%2===0,lane:Math.floor(rand(i+140)*5)*CELL+(rand(i+150)>.5?31:-31),pos:rand(i+160)*WORLD,dir:rand(i+170)>.5?1:-1,speed:8+rand(i+180)*8,color:carColors[i%carColors.length]});
for(let i=0;i<20;i++)lamps.push({x:Math.floor(rand(i+250)*5)*CELL+(rand(i+260)>.5?62:-62),z:Math.floor(rand(i+270)*5)*CELL+(rand(i+280)>.5?62:-62)});
function toast(text){const e=$("toast");e.textContent=text;e.classList.add("show");toastTimer=2.2}
function dist2(a,b){return Math.hypot(a.x-b.x,a.z-b.z)}
function clamp(v,a,b){return Math.max(a,Math.min(b,v))}
function angleDiff(a,b){let d=(b-a+Math.PI*3)%(Math.PI*2)-Math.PI;return d}
function nearestCar(){let found=null,best=4.8;for(const c of cars){const d=Math.hypot(player.x-c.x,player.z-c.z);if(c.parked&&d<best){found=c;best=d}}return found}
function setWanted(n){wanted=clamp(n,0,3);wantedTimer=55;updateUI()}
function interact(){
 if(player.car){
  const c=player.car;player.x=c.x+Math.sin(c.yaw+Math.PI/2)*2.3;player.z=c.z-Math.cos(c.yaw+Math.PI/2)*2.3;c.speed=0;player.car=null;
  toast("Você saiu do veículo.");
 }else{
  const c=nearestCar();if(!c){toast("Aproxime-se de um carro estacionado.");return}
  player.car=c;c.parked=false;player.x=c.x;player.z=c.z;c.speed=0;
  if(!c.stolen){c.stolen=true;setWanted(Math.max(1,wanted));toast("Veículo levado: atenção à ronda policial!")}
  else toast("Você entrou no veículo.");
 }
 updateUI();
}
function updateUI(){
 $("money").textContent="R$ "+money.toLocaleString("pt-BR");$("characterName").textContent=characters[player.character].name;
 $("wanted").textContent="★".repeat(wanted)+"☆".repeat(3-wanted);
 $("missionName").textContent=mission.name;$("missionText").textContent=mission.desc;$("missionReward").textContent="PAGAMENTO R$ "+mission.reward;
 $("interact").innerHTML=player.car?"SAIR<br><b>↙</b>":"ENTRAR<br><b>↗</b>";
}
function finishMission(){money+=mission.reward;reputation+=10;toast("Atividade concluída! +R$ "+mission.reward);missionIndex=(missionIndex+1)%missions.length;mission=missions[missionIndex];updateUI()}
function hitBuilding(x,z){
 for(const b of buildings)if(Math.abs(x-b.x)<b.w*.5+1.1&&Math.abs(z-b.z)<b.d*.5+1.7)return true;
 return false;
}
function update(dt){
 elapsed+=dt;dayTime=(dayTime+dt/420)%1;night=clamp((Math.sin(dayTime*Math.PI*2-Math.PI/2)+1)*.5,0,1);
 const px=joy.x+(keys.ArrowRight||keys.d?1:0)-(keys.ArrowLeft||keys.a?1:0);
 const py=joy.y+(keys.ArrowDown||keys.s?1:0)-(keys.ArrowUp||keys.w?1:0);
 for(const p of pedestrians){
  p.x+=Math.sin(p.yaw)*p.speed*dt;p.z-=Math.cos(p.yaw)*p.speed*dt;p.turn-=dt;
  if(p.turn<0){p.yaw+=(rand((p.x*5|0)+elapsed|0)-.5)*1.3;p.turn=1.5+rand(p.z|0)*3}
  if(p.x<25||p.x>WORLD-25||p.z<25||p.z>WORLD-25)p.yaw+=Math.PI;
 }
 for(const t of traffic){t.pos+=t.dir*t.speed*dt;if(t.pos<0)t.pos=WORLD;if(t.pos>WORLD)t.pos=0}
 if(player.car){
  const c=player.car,steer=clamp(px,-1,1),oldX=c.x,oldZ=c.z;
  if(controls.accel||keys.w||keys.ArrowUp)c.speed=Math.min(c.type==="sport"?42:c.type==="suv"?31:34,c.speed+(c.type==="sport"?23:18)*dt);
  else c.speed*=Math.pow(.94,dt*60);
  if(controls.brake||keys.s||keys.ArrowDown)c.speed=Math.max(-10,c.speed-30*dt);
  const factor=c.speed>=0?1:-1;c.yaw+=steer*(.65+Math.min(Math.abs(c.speed)/18,1.4))*dt*factor;
  c.x=clamp(c.x+Math.sin(c.yaw)*c.speed*dt,15,WORLD-15);c.z=clamp(c.z-Math.cos(c.yaw)*c.speed*dt,15,WORLD-15);
  if(hitBuilding(c.x,c.z)){c.x=oldX;c.z=oldZ;c.speed*=-.22;toast("Cuidado com os prédios!")}
  player.x=c.x;player.z=c.z;player.yaw=c.yaw;
 }else{
  player.yaw+=clamp(px,-1,1)*dt*2.5;
  const speed=controls.sprint||keys.Shift?9.2:5.6,step=-py;
  if(Math.abs(step)>.12){player.x+=Math.sin(player.yaw)*step*speed*dt;player.z-=Math.cos(player.yaw)*step*speed*dt;player.step+=dt*10}
  player.x=clamp(player.x,12,WORLD-12);player.z=clamp(player.z,12,WORLD-12);
 }
 if(dist2(player,mission)<13){finishMission()}
 if(wanted>0){
  wantedTimer-=dt;
  if(!police){police={x:clamp(player.x+35,30,WORLD-30),z:clamp(player.z+40,30,WORLD-30),yaw:Math.PI,speed:0,color:[.10,.22,.37],type:"suv",police:true}}
  const p=police,dx=player.x-p.x,dz=player.z-p.z,target=Math.atan2(dx,-dz);
  p.yaw+=clamp(angleDiff(p.yaw,target),-dt*1.2,dt*1.2);p.speed=Math.min(19,p.speed+9*dt);
  p.x+=Math.sin(p.yaw)*p.speed*dt;p.z-=Math.cos(p.yaw)*p.speed*dt;
  policeFlash+=dt*9;
  if(dist2(player,p)<5.5&&!player.car){player.x=400;player.z=520;player.yaw=0;money=Math.max(0,money-50);wanted=0;police=null;toast("A ronda encerrou a perseguição. Você voltou ao centro.");updateUI()}
  else if(wantedTimer<=0&&dist2(player,p)>48){wanted=Math.max(0,wanted-1);wantedTimer=35;if(!wanted){police=null;toast("A cidade voltou à tranquilidade.")}updateUI()}
 }else police=null;
 const f=[Math.sin(player.yaw),0,-Math.cos(player.yaw)];
 const desired=[player.x-f[0]*10,player.car?6.4:5.6,player.z-f[2]*10];
 camera.x+=(desired[0]-camera.x)*Math.min(1,dt*3.4);camera.y+=(desired[1]-camera.y)*Math.min(1,dt*3.4);camera.z+=(desired[2]-camera.z)*Math.min(1,dt*3.4);
 if(toastTimer>0){toastTimer-=dt;if(toastTimer<=0)$("toast").classList.remove("show")}
 $("missionDistance").textContent=Math.round(dist2(player,mission)*1.1)+" m";
 $("locationLabel").textContent=player.z>2150?"MARINA · ORLA":player.x<600&&player.z<600?"BAIRRO ANTIGO":"CENTRO · NEON CITY";
}
function drawPerson(x,z,yaw,colors,step=0,isMain=false){
 const stride=Math.sin(step)*.12;
 draw(box,x,.88,z,.52,.78,.30,colors.shirt,yaw);
 draw(sphere,x,1.48,z,.34,.34,.34,colors.skin,yaw);
 draw(box,x,1.65,z,.38,.13,.37,colors.hair,yaw);
 draw(box,x-.34,.88+stride,z,.20,.67,.22,colors.pants,yaw);
 draw(box,x+.34,.88-stride,z,.20,.67,.22,colors.pants,yaw);
 draw(box,x-.39,1.02,z,.17,.57,.19,colors.shirt,yaw);
 draw(box,x+.39,1.02,z,.17,.57,.19,colors.shirt,yaw);
 draw(sphere,x,1.08,z,.12,.12,.12,colors.skin,yaw);
}
function drawVehicle(c){
 const yaw=c.yaw||0,bodyColor=c.police?C.police:c.color;
 const size=c.type==="suv"?[2.5,1.12,4.4]:c.type==="sport"?[2.18,.78,4.1]:[2.15,.92,3.7];
 const [w,h,l]=size;
 draw(box,c.x,.64,c.z,w,h,l,bodyColor,yaw);
 draw(box,c.x,1.25,c.z-.12,w*.75,.72,l*.48,c.police?[.75,.81,.83]:[.12,.23,.28],yaw);
 draw(box,c.x,1.28,c.z-.15,w*.63,.53,l*.37,c.police?[.18,.33,.42]:[.24,.42,.48],yaw);
 const wheelColor=[.035,.045,.052];
 for(const side of [-1,1])for(const front of [-1,1])draw(cylinder,c.x+Math.cos(yaw)*side*w*.48+Math.sin(yaw)*front*l*.31,.36,c.z-Math.sin(yaw)*side*w*.48-Math.cos(yaw)*front*l*.31,.24,.52,.52,wheelColor,yaw);
 draw(box,c.x, .82,c.z-l*.47,.42,.14,.08,[.98,.85,.55],yaw);
 draw(box,c.x,.82,c.z+l*.47,.42,.14,.08,[.72,.12,.08],yaw);
 if(c.police){const flash=Math.sin(policeFlash)>0;draw(box,c.x,1.68,c.z-.15,.65,.13,.28,flash?[.95,.12,.12]:[.13,.38,.95],yaw)}
}
function render(){
 const aspect=W/Math.max(1,H),eye=[camera.x,camera.y,camera.z],forward=[player.x+Math.sin(player.yaw)*3,1.1,player.z-Math.cos(player.yaw)*3];
 vp=mul(perspective(60*Math.PI/180,aspect,.1,1300),lookAt(eye,forward,[0,1,0]));
 cameraPos=eye;
 const sky=[.41*(1-night*.75),.67*(1-night*.7),.78*(1-night*.58)];
 fogColor=weather?[.37,.46,.52]:[.50*(1-night*.55),.70*(1-night*.7),.79*(1-night*.6)];
 gl.clearColor(...sky,1);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);gl.enable(gl.DEPTH_TEST);gl.enable(gl.CULL_FACE);gl.cullFace(gl.BACK);
 gl.uniform3fv(loc.light,[-.35,-.9,.3]);gl.uniform3fv(loc.camera,cameraPos);gl.uniform3fv(loc.fog,fogColor);gl.uniform1f(loc.night,night);gl.uniform1f(loc.rain,weather?1:0);
 draw(box,HALF,-.42,HALF,WORLD,.7,WORLD, C.grass);
 // Areia e água no litoral sul.
 draw(box,HALF,-.02,2555,WORLD,.12,100,C.sand);
 draw(box,HALF,-.08,2705,WORLD,.12,180,C.water);
 // Grade de ruas e calçadas.
 for(let i=0;i<=5;i++){
  const v=i*CELL;
  draw(box,v,.01,HALF,ROAD,.13,WORLD,C.asphalt);
  draw(box,HALF,.012,v,WORLD,.13,ROAD,C.asphalt);
  draw(box,v-ROAD*.59,.05,HALF,11,.20,WORLD,C.sidewalk);
  draw(box,v+ROAD*.59,.05,HALF,11,.20,WORLD,C.sidewalk);
  draw(box,HALF,.05,v-ROAD*.59,WORLD,.20,11,C.sidewalk);
  draw(box,HALF,.05,v+ROAD*.59,WORLD,.20,11,C.sidewalk);
  for(let j=0;j<7;j++){
   const p=j*CELL+90;
   draw(box,v,.09,p, .12,.04,25,C.line);
   draw(box,p,.09,v,25,.04,.12,C.line);
  }
 }
 // Quarteirões, fachadas e janelas.
 for(const b of buildings){
  draw(box,b.x,b.h/2,b.z,b.w,b.h,b.d,b.c);
  draw(box,b.x,b.h+.16,b.z,b.w+1,.32,b.d+1,[.25,.29,.30]);
  for(let row=0;row<Math.min(4,Math.floor(b.h/16));row++){
   draw(box,b.x,b.h*.25+row*12,b.z+b.d*.505,b.w*.72,3,.09,C.window);
  }
  draw(box,b.x,b.h*.28,b.z-b.d*.505,b.w*.72,3,.09,C.window);
  if(b.h>60)draw(box,b.x,b.h+2,b.z,.45,.4,.45,C.gold);
 }
 // Árvores, postes e vegetação.
 for(const t of trees){
  draw(cylinder,t.x,.85,t.z,.28,1.7,.28,[.29,.20,.12]);
  draw(sphere,t.x,2.3,t.z,2.05,2.35,2.05,C.tree);
  draw(sphere,t.x-.35,2.8,t.z-.28,1.35,1.35,1.35,C.leaf);
 }
 for(const l of lamps){
  draw(box,l.x,2.1,l.z,.13,4.2,.13,[.20,.22,.22]);
  draw(box,l.x,4.15,l.z,.72,.12,.30,[.86,.78,.52]);
  if(night>.45)draw(sphere,l.x,4.0,l.z,.35,.25,.35,[1,.77,.38]);
 }
 // Trânsito de avenida.
 for(const t of traffic){
  const x=t.vertical?t.lane:t.pos,z=t.vertical?t.pos:t.lane;
  drawVehicle({x,z,yaw:t.vertical?0:Math.PI/2,color:t.color,type:"compact"});
 }
 for(const c of cars)drawVehicle(c);
 if(police)drawVehicle(police);
 // Pedestres com roupas e pequenas animações.
 for(let i=0;i<pedestrians.length;i++){
  const p=pedestrians[i],shirt=carColors[i%carColors.length],palette={shirt,pants:[.12,.16,.20],skin:[.68,.48,.35],hair:[.10,.08,.07]};
  drawPerson(p.x,p.z,p.yaw,palette,elapsed*5+i);
 }
 // Marcador 3D do próximo objetivo.
 const pulse=1+Math.sin(elapsed*3)*.12;
 draw(cylinder,mission.x,.30,mission.z,1.8,.6,1.8,C.gold);
 draw(cylinder,mission.x,1.35,mission.z,.20,2.1,.20,[1,.82,.35]);
 draw(sphere,mission.x,2.55,mission.z,.65,.65,.65,[1,.82,.37]);
 draw(sphere,mission.x,2.55+pulse*.14,mission.z,.28,.28,.28,[1,.97,.75]);
 // Personagem principal em terceira pessoa.
 if(!player.car)drawPerson(player.x,player.z,player.yaw,characters[player.character],player.step,true);
 // Queda de chuva leve desenhada em espaço do mundo.
 if(weather){for(let i=0;i<42;i++){const x=player.x+(rand(i+elapsed*70)-.5)*32,z=player.z+(rand(i+elapsed*31)-.5)*32;draw(box,x,4+rand(i)*4-elapsed%1,z,.025,1.6,.025,[.48,.65,.74])}}
}
function drawMini(){
 const s=mini.width/WORLD;mctx.fillStyle="#183b3c";mctx.fillRect(0,0,mini.width,mini.height);
 mctx.fillStyle="#b6a87f";mctx.fillRect(0,2550*s,mini.width,50*s);mctx.fillStyle="#266e7a";mctx.fillRect(0,2600*s,mini.width,mini.height-2600*s);
 mctx.fillStyle="#3c454a";for(let i=0;i<=5;i++){mctx.fillRect((i*CELL-ROAD/2)*s,0,ROAD*s,mini.height);mctx.fillRect(0,(i*CELL-ROAD/2)*s,mini.width,ROAD*s)}
 mctx.fillStyle="#9b7d68";for(const b of buildings)mctx.fillRect((b.x-b.w/2)*s,(b.z-b.d/2)*s,b.w*s,b.d*s);
 mctx.fillStyle="#ffcc62";mctx.beginPath();mctx.arc(mission.x*s,mission.z*s,4,0,Math.PI*2);mctx.fill();
 mctx.fillStyle="#56f0d5";mctx.beginPath();mctx.arc(player.x*s,player.z*s,4.5,0,Math.PI*2);mctx.fill();
 if(police){mctx.fillStyle="#f16c68";mctx.beginPath();mctx.arc(police.x*s,police.z*s,3.5,0,Math.PI*2);mctx.fill()}
}
function frame(ts){if(!running)return;const dt=Math.min((ts-last)/1000||0,.04);last=ts;update(dt);render();drawMini();requestAnimationFrame(frame)}
$("startBtn").addEventListener("click",()=>{
 $("startScreen").classList.add("hidden");
 if(screen.orientation&&screen.orientation.lock)screen.orientation.lock("landscape").catch(()=>{});
 running=true;last=performance.now();toast("Bem-vindo! Explore a cidade 3D.");requestAnimationFrame(frame);
});
$("interact").addEventListener("pointerdown",e=>{e.preventDefault();interact()});
$("missionBtn").addEventListener("pointerdown",e=>{e.preventDefault();$("missionPanel").classList.remove("hidden");$("garagePanel").classList.add("hidden")});
$("closePanel").addEventListener("click",()=>$("missionPanel").classList.add("hidden"));
$("garageBtn").addEventListener("pointerdown",e=>{e.preventDefault();$("garagePanel").classList.remove("hidden");$("missionPanel").classList.add("hidden")});
$("closeGarage").addEventListener("click",()=>$("garagePanel").classList.add("hidden"));
document.querySelectorAll(".car-option").forEach(btn=>btn.addEventListener("click",()=>{
 const type=btn.dataset.car,price=type==="sport"?600:type==="suv"?900:0;
 if(money<price){$("garageMessage").textContent="Dinheiro insuficiente para esse veículo.";return}
 money-=price;
 if(player.car){player.car.speed=0;player.car.parked=true;player.car=null}
 const color=type==="sport"?[.12,.55,.67]:type==="suv"?[.26,.35,.47]:[.82,.55,.18];
 const c={x:player.x+Math.sin(player.yaw+Math.PI/2)*4,z:player.z-Math.cos(player.yaw+Math.PI/2)*4,yaw:player.yaw,speed:0,color,type,parked:false,stolen:false};
 cars.push(c);player.car=c;player.x=c.x;player.z=c.z;$("garagePanel").classList.add("hidden");$("garageMessage").textContent="Veículo selecionado.";updateUI();toast("Novo veículo pronto para dirigir!");
}));
$("switchBtn").addEventListener("pointerdown",e=>{e.preventDefault();player.character=(player.character+1)%characters.length;updateUI();toast("Personagem: "+characters[player.character].name)});
$("weatherBtn").addEventListener("pointerdown",e=>{e.preventDefault();weather=1-weather;$("weatherBtn").textContent=weather?"SOL":"CLIMA";toast(weather?"Chuva leve ativada.":"Tempo aberto ativado.")});
$("accelerate").addEventListener("pointerdown",e=>{e.preventDefault();controls.accel=true});
$("brake").addEventListener("pointerdown",e=>{e.preventDefault();controls.brake=true});
$("sprint").addEventListener("pointerdown",e=>{e.preventDefault();controls.sprint=true});
function release(){controls.accel=false;controls.brake=false;controls.sprint=false;if(joyPointer!==null){joyPointer=null;joy.x=0;joy.y=0;$("stick").style.transform="translate(0,0)"}}
addEventListener("pointerup",release);addEventListener("pointercancel",release);
const joyEl=$("joystick"),stick=$("stick");
joyEl.addEventListener("pointerdown",e=>{e.preventDefault();joyPointer=e.pointerId;joyEl.setPointerCapture(e.pointerId);moveJoy(e)});
joyEl.addEventListener("pointermove",e=>{if(e.pointerId===joyPointer)moveJoy(e)});
function moveJoy(e){const r=joyEl.getBoundingClientRect(),cx=r.left+r.width/2,cy=r.top+r.height/2,max=r.width*.34;let dx=e.clientX-cx,dy=e.clientY-cy,len=Math.hypot(dx,dy);if(len>max){dx=dx/len*max;dy=dy/len*max}joy.x=dx/max;joy.y=dy/max;stick.style.transform="translate("+dx+"px,"+dy+"px)"}
addEventListener("keydown",e=>{keys[e.key]=true;if(e.key==="e"&&!e.repeat)interact();if(e.key==="m")$("missionPanel").classList.toggle("hidden");if(e.key==="c")player.character=(player.character+1)%characters.length});
addEventListener("keyup",e=>{keys[e.key]=false});
document.addEventListener("visibilitychange",()=>{if(document.hidden)release()});
gl.enable(gl.DEPTH_TEST);gl.clearColor(.4,.65,.76,1);updateUI();
})();