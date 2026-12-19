(() => {
  "use strict";
  const canvas=document.getElementById("game"),ctx=canvas.getContext("2d",{alpha:false});
  const mini=document.getElementById("miniMap"),mctx=mini.getContext("2d");
  const $=id=>document.getElementById(id);
  const WORLD=3600,CELL=600,ROAD=124;
  let W=innerWidth,H=innerHeight,dpr=1,last=0,elapsed=0,running=false,worldClock=0;
  let money=1200,reputation=0,toastTimer=0,joyPointer=null;
  let joy={x:0,y:0};
  const keys=Object.create(null),controls={accel:false,brake:false};
  const player={x:690,y:760,angle:0,car:null,walkBob:0};
  const camera={x:player.x,y:player.y};
  const missions=[
    {name:"Entrega no Farol",x:2850,y:2850,reward:250,desc:"Leve a encomenda até o farol."},
    {name:"Passeio pela Orla",x:3150,y:650,reward:350,desc:"Chegue ao ponto de encontro na orla."},
    {name:"Circuito do Centro",x:1810,y:1780,reward:500,desc:"Visite o ponto de controle no centro."},
    {name:"Viagem ao Parque",x:520,y:2700,reward:650,desc:"Atravesse a cidade até o parque."}
  ];
  let missionIndex=0,mission=missions[0];
  const buildings=[],trees=[],pedestrians=[],vehicles=[],traffic=[];
  const colors=["#b66c55","#d1a06b","#627f91","#8d789c","#c1b47d","#577e78","#a56e77"];
  const rand=n=>{const x=Math.sin(n*127.1+311.7)*43758.5453;return x-Math.floor(x)};
  function resize(){W=innerWidth;H=innerHeight;dpr=Math.min(devicePixelRatio||1,1.7);canvas.width=Math.floor(W*dpr);canvas.height=Math.floor(H*dpr);ctx.setTransform(dpr,0,0,dpr,0,0)}
  addEventListener("resize",resize);resize();

  // Quarteirões, fachadas e árvores gerados sem imagens ou marcas de terceiros.
  for(let gy=0;gy<6;gy++)for(let gx=0;gx<6;gx++){
    const bx=gx*CELL+ROAD/2+35,by=gy*CELL+ROAD/2+35;
    if(!(gx===0&&gy===4))for(let k=0;k<2;k++){
      const rx=rand(gx*90+gy*13+k*7),ry=rand(gx*71+gy*21+k*17);
      const bw=135+rx*105,bh=125+ry*130;
      buildings.push({x:bx+35+k*185+rx*18,y:by+45+(1-k)*150+ry*20,w:bw,h:bh,c:colors[Math.floor(rand(gx*40+gy*20+k*9)*colors.length)]});
    }
    for(let t=0;t<5;t++)trees.push({x:bx+rand(gx*40+gy*19+t)*420,y:by+rand(gx*12+gy*70+t*4)*390});
  }
  for(let i=0;i<22;i++)pedestrians.push({x:150+rand(i+2)*3300,y:150+rand(i+21)*3300,angle:rand(i+33)*Math.PI*2,speed:12+rand(i+9)*19,turn:rand(i+42)*3});
  for(let i=0;i<11;i++)vehicles.push({x:260+rand(i+88)*3100,y:220+rand(i+99)*3100,angle:rand(i+100)*Math.PI*2,speed:0,color:["#e5a84f","#4fa3ae","#dc6b60","#d7dce0","#6575aa"][i%5],parked:true});
  // Um carro fica perto do ponto inicial para o jogador testar a direção logo no começo.
  vehicles.push({x:770,y:760,angle:0,speed:0,color:"#e5a84f",parked:true});
  for(let i=0;i<12;i++)traffic.push({vertical:i%2===0,lane:Math.floor(rand(i+140)*6)*CELL+(rand(i+150)>.5?27:-27),pos:rand(i+160)*WORLD,dir:rand(i+170)>.5?1:-1,speed:45+rand(i+180)*40,color:["#e2c16d","#72a8b4","#d67c68","#d5d8dc"][i%4]});

  const dist=(a,b)=>Math.hypot(a.x-b.x,a.y-b.y),clamp=(v,a,b)=>Math.max(a,Math.min(b,v));
  function toast(text){const el=$("toast");el.textContent=text;el.classList.add("show");toastTimer=2.1}
  function nearestCar(){let found=null,best=115;for(const car of vehicles){const d=dist(player,car);if(d<best){found=car;best=d}}return found}
  function interact(){
    if(player.car){const car=player.car;player.x=car.x+Math.cos(car.angle+Math.PI/2)*45;player.y=car.y+Math.sin(car.angle+Math.PI/2)*45;car.speed=0;player.car=null;toast("Você saiu do veículo")}
    else{const car=nearestCar();if(!car){toast("Chegue perto de um carro estacionado");return}player.car=car;car.parked=false;car.speed=0;player.x=car.x;player.y=car.y;toast("Você entrou no veículo!")}
    updateUI();
  }
  function updateUI(){
    $("money").textContent="R$ "+money.toLocaleString("pt-BR");$("rep").textContent=String(reputation);
    $("missionName").textContent=mission.name;$("missionText").textContent=mission.desc;
    $("missionReward").textContent="RECOMPENSA R$ "+mission.reward;
    $("interact").innerHTML=player.car?"SAIR<br><b>↙</b>":"ENTRAR<br><b>↗</b>";
  }
  function finishMission(){money+=mission.reward;reputation+=10;toast("Entrega concluída! +R$ "+mission.reward);missionIndex=(missionIndex+1)%missions.length;mission=missions[missionIndex];updateUI()}
  function update(dt){
    elapsed+=dt;worldClock+=dt*.018;
    for(const p of pedestrians){p.x+=Math.cos(p.angle)*p.speed*dt;p.y+=Math.sin(p.angle)*p.speed*dt;p.turn-=dt;
      if(p.turn<0){p.angle+=(rand((Math.floor(elapsed*3)+p.x)|0)-.5)*1.8;p.turn=1.1+rand(p.y|0)*2.7}
      if(p.x<40||p.x>WORLD-40||p.y<40||p.y>WORLD-40)p.angle+=Math.PI;
    }
    for(const t of traffic){t.pos+=t.dir*t.speed*dt;if(t.pos<0)t.pos=WORLD;if(t.pos>WORLD)t.pos=0}
    const ix=clamp(joy.x+(keys.ArrowRight||keys.d?1:0)-(keys.ArrowLeft||keys.a?1:0),-1,1);
    const iy=clamp(joy.y+(keys.ArrowDown||keys.s?1:0)-(keys.ArrowUp||keys.w?1:0),-1,1);
    if(player.car){
      const car=player.car;
      if(controls.accel||keys.w||keys.ArrowUp)car.speed=Math.min(390,car.speed+250*dt);else car.speed*=Math.pow(.91,dt*60);
      if(controls.brake||keys.s||keys.ArrowDown)car.speed=Math.max(-100,car.speed-350*dt);
      car.angle+=ix*(.8+Math.min(Math.abs(car.speed)/210,1))*dt*(car.speed>=0?1:-1);
      car.x=clamp(car.x+Math.cos(car.angle)*car.speed*dt,35,WORLD-35);
      car.y=clamp(car.y+Math.sin(car.angle)*car.speed*dt,35,WORLD-35);
      player.x=car.x;player.y=car.y;
    }else{
      const mag=Math.hypot(ix,iy);
      if(mag>.08){player.angle=Math.atan2(iy,ix);const speed=keys.Shift?235:170;player.x+=ix/mag*speed*dt;player.y+=iy/mag*speed*dt;player.walkBob+=dt*10}
      player.x=clamp(player.x,25,WORLD-25);player.y=clamp(player.y,25,WORLD-25);
    }
    if(dist(player,mission)<95)finishMission();
    camera.x+=(player.x-camera.x)*Math.min(1,dt*5);camera.y+=(player.y-camera.y)*Math.min(1,dt*5);
    if(toastTimer>0){toastTimer-=dt;if(toastTimer<=0)$("toast").classList.remove("show")}
    $("missionDistance").textContent=Math.round(dist(player,mission)/10)+" m";
  }
  function rr(c,x,y,w,h,r,fill,stroke){c.beginPath();c.roundRect(x,y,w,h,r);if(fill){c.fillStyle=fill;c.fill()}if(stroke){c.strokeStyle=stroke;c.stroke()}}
  function drawCar(c,x,y,angle,color,w=58,h=31){
    c.save();c.translate(x,y);c.rotate(angle);c.fillStyle="#0007";c.beginPath();c.ellipse(2,5,w*.57,h*.68,0,0,Math.PI*2);c.fill();
    rr(c,-w/2,-h/2,w,h,8,color,"#15232b");rr(c,-w*.17,-h*.36,w*.37,h*.72,5,"#193846","#b5d1d7");
    c.fillStyle="#19252b";c.fillRect(-w*.42,-h*.42,8,5);c.fillRect(w*.31,-h*.42,8,5);
    c.fillStyle="#f5d58a";c.fillRect(-w*.47,h*.24,6,4);c.fillRect(w*.4,h*.24,6,4);c.restore();
  }
  function drawWorld(){
    const left=camera.x-W/2,top=camera.y-H/2;
    ctx.fillStyle="#477b62";ctx.fillRect(0,0,W,H);ctx.save();ctx.translate(W/2-camera.x,H/2-camera.y);
    ctx.fillStyle="#b9a875";ctx.fillRect(0,3180,WORLD,420);ctx.fillStyle="#49a4a0";ctx.fillRect(0,3340,WORLD,260);
    ctx.fillStyle="#2b7e87";for(let i=0;i<35;i++){ctx.globalAlpha=.22;ctx.fillRect(i*120,3360+(i%3)*31,60,3)}ctx.globalAlpha=1;
    for(let i=0;i<=6;i++){const p=i*CELL;ctx.fillStyle="#9a9c8c";ctx.fillRect(p-ROAD/2-8,0,ROAD+16,WORLD);ctx.fillRect(0,p-ROAD/2-8,WORLD,ROAD+16);
      ctx.fillStyle="#343b42";ctx.fillRect(p-ROAD/2,0,ROAD,WORLD);ctx.fillRect(0,p-ROAD/2,WORLD,ROAD);
      ctx.strokeStyle="#e9d9a0";ctx.lineWidth=3;ctx.setLineDash([24,27]);ctx.beginPath();ctx.moveTo(p,0);ctx.lineTo(p,WORLD);ctx.moveTo(0,p);ctx.lineTo(WORLD,p);ctx.stroke();ctx.setLineDash([]);
      ctx.fillStyle="#e4e3d5";ctx.fillRect(p-ROAD/2+5,0,3,WORLD);ctx.fillRect(p+ROAD/2-8,0,3,WORLD);ctx.fillRect(0,p-ROAD/2+5,WORLD,3);ctx.fillRect(0,p+ROAD/2-8,WORLD,3);
    }
    ctx.fillStyle="#e4e5df";for(let gx=1;gx<6;gx++)for(let gy=1;gy<6;gy++){const x=gx*CELL,y=gy*CELL;for(let k=-3;k<=3;k++){ctx.fillRect(x+k*13-3,y-75,6,22);ctx.fillRect(x-75,y+k*13-3,22,6)}}
    for(const b of buildings){if(b.x<left-400||b.x>left+W+400||b.y<top-400||b.y>top+H+400)continue;
      ctx.fillStyle="#172a2d55";ctx.fillRect(b.x+13,b.y+17,b.w,b.h);ctx.fillStyle="#d2c2a0";ctx.fillRect(b.x-5,b.y-5,b.w+10,b.h+10);
      ctx.fillStyle=b.c;ctx.fillRect(b.x,b.y,b.w,b.h);ctx.fillStyle="#ffffff19";ctx.fillRect(b.x+9,b.y+8,b.w-18,8);
      ctx.fillStyle="#1f3940";ctx.fillRect(b.x+b.w*.18,b.y+b.h*.18,b.w*.64,b.h*.46);
      ctx.strokeStyle="#ffffff22";ctx.lineWidth=2;ctx.strokeRect(b.x+2,b.y+2,b.w-4,b.h-4);
      ctx.fillStyle="#e7cb93";ctx.fillRect(b.x+b.w*.4,b.y+b.h-12,16,12);ctx.fillStyle="#ffffff28";for(let n=0;n<Math.floor(b.w/36);n++)ctx.fillRect(b.x+14+n*32,b.y+b.h*.72,15,9);
    }
    for(const t of trees){if(t.x<left-50||t.x>left+W+50||t.y<top-50||t.y>top+H+50)continue;
      ctx.fillStyle="#1c3331";ctx.beginPath();ctx.arc(t.x+3,t.y+5,17,0,Math.PI*2);ctx.fill();ctx.fillStyle="#397f60";ctx.beginPath();ctx.arc(t.x,t.y,16,0,Math.PI*2);ctx.fill();ctx.fillStyle="#71a977";ctx.beginPath();ctx.arc(t.x-5,t.y-5,7,0,Math.PI*2);ctx.fill();
    }
    for(const t of traffic)drawCar(ctx,t.vertical?t.lane:t.pos,t.vertical?t.pos:t.lane,t.vertical?Math.PI/2:0,t.color,47,25);
    for(const car of vehicles)drawCar(ctx,car.x,car.y,car.angle,car.color);
    for(const p of pedestrians){ctx.save();ctx.translate(p.x,p.y);ctx.rotate(p.angle);ctx.fillStyle="#142a33";ctx.beginPath();ctx.arc(0,3,7,0,Math.PI*2);ctx.fill();ctx.fillStyle="#f0c8a0";ctx.beginPath();ctx.arc(0,-6,5,0,Math.PI*2);ctx.fill();ctx.fillStyle="#5ed4c4";ctx.fillRect(-4,-2,8,10);ctx.restore()}
    const pulse=1+Math.sin(elapsed*4)*.15;ctx.strokeStyle="#ffcf67";ctx.lineWidth=5;ctx.beginPath();ctx.arc(mission.x,mission.y,31*pulse,0,Math.PI*2);ctx.stroke();ctx.fillStyle="#ffc85d55";ctx.beginPath();ctx.arc(mission.x,mission.y,22*pulse,0,Math.PI*2);ctx.fill();ctx.fillStyle="#fff1b9";ctx.beginPath();ctx.arc(mission.x,mission.y,8,0,Math.PI*2);ctx.fill();
    if(!player.car){ctx.save();ctx.translate(player.x,player.y);ctx.rotate(player.angle);ctx.fillStyle="#0008";ctx.beginPath();ctx.ellipse(0,8,12,7,0,0,Math.PI*2);ctx.fill();ctx.fillStyle="#42d9c4";ctx.beginPath();ctx.roundRect(-7,-7,14,18,5);ctx.fill();ctx.fillStyle="#f2c69e";ctx.beginPath();ctx.arc(0,-10,6,0,Math.PI*2);ctx.fill();ctx.fillStyle="#172833";ctx.fillRect(1,-14,6,3);ctx.restore()}
    else drawCar(ctx,player.car.x,player.car.y,player.car.angle,player.car.color);
    ctx.restore();const night=(Math.sin(worldClock)+1)/2;ctx.fillStyle="rgba(7,18,35,"+(night*.22)+")";ctx.fillRect(0,0,W,H);
  }
  function drawMini(){
    const mw=mini.width,mh=mini.height,s=mw/WORLD;mctx.fillStyle="#183b3c";mctx.fillRect(0,0,mw,mh);mctx.fillStyle="#b6a87f";mctx.fillRect(0,3180*s,mw,420*s);mctx.fillStyle="#394047";
    for(let i=0;i<=6;i++){mctx.fillRect((i*CELL-ROAD/2)*s,0,ROAD*s,mh);mctx.fillRect(0,(i*CELL-ROAD/2)*s,mw,ROAD*s)}
    mctx.fillStyle="#9c7d69";for(const b of buildings)mctx.fillRect(b.x*s,b.y*s,b.w*s,b.h*s);
    mctx.fillStyle="#ffcb64";mctx.beginPath();mctx.arc(mission.x*s,mission.y*s,4,0,Math.PI*2);mctx.fill();
    mctx.fillStyle="#56f0d5";mctx.beginPath();mctx.arc(player.x*s,player.y*s,4.5,0,Math.PI*2);mctx.fill();
    mctx.strokeStyle="#b8fff2";mctx.lineWidth=1;mctx.strokeRect((camera.x-W/2)*s,(camera.y-H/2)*s,W*s,H*s);
  }
  function frame(ts){if(!running)return;const dt=Math.min((ts-last)/1000||0,.04);last=ts;update(dt);drawWorld();drawMini();requestAnimationFrame(frame)}
  $("startBtn").addEventListener("click",()=>{$("startScreen").classList.add("hidden");running=true;last=performance.now();toast("Explore a cidade e encontre o carro!");requestAnimationFrame(frame)});
  $("interact").addEventListener("pointerdown",e=>{e.preventDefault();interact()});
  $("missionBtn").addEventListener("pointerdown",e=>{e.preventDefault();$("missionPanel").classList.remove("hidden")});
  $("closePanel").addEventListener("click",()=>$("missionPanel").classList.add("hidden"));
  $("accelerate").addEventListener("pointerdown",e=>{e.preventDefault();controls.accel=true});
  $("brake").addEventListener("pointerdown",e=>{e.preventDefault();controls.brake=true});
  addEventListener("pointerup",()=>{controls.accel=false;controls.brake=false;if(joyPointer!==null){joyPointer=null;joy={x:0,y:0};$("stick").style.transform="translate(0,0)"}});
  const joyEl=$("joystick"),stick=$("stick");
  joyEl.addEventListener("pointerdown",e=>{e.preventDefault();joyPointer=e.pointerId;joyEl.setPointerCapture(e.pointerId);moveJoy(e)});
  joyEl.addEventListener("pointermove",e=>{if(e.pointerId===joyPointer)moveJoy(e)});
  function moveJoy(e){const r=joyEl.getBoundingClientRect(),cx=r.left+r.width/2,cy=r.top+r.height/2,max=r.width*.34;let dx=e.clientX-cx,dy=e.clientY-cy,len=Math.hypot(dx,dy);if(len>max){dx=dx/len*max;dy=dy/len*max}joy={x:dx/max,y:dy/max};stick.style.transform="translate("+dx+"px,"+dy+"px)"}
  addEventListener("keydown",e=>{keys[e.key]=true;if(e.key==="e"&&!e.repeat)interact();if(e.key==="m")$("missionPanel").classList.toggle("hidden")});
  addEventListener("keyup",e=>{keys[e.key]=false});
  document.addEventListener("visibilitychange",()=>{if(document.hidden){controls.accel=false;controls.brake=false;joy={x:0,y:0}}});
  updateUI();
})();