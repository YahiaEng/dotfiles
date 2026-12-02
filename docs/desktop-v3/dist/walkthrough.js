(() => {
  const lab = document.querySelector('#walkthrough');
  const el = id => document.getElementById(id);
  const buttons = [...lab.querySelectorAll('[data-lab]')];
  const reduced = matchMedia('(prefers-reduced-motion: reduce)');
  const orbit = lab.querySelector('.orbit');
  const slots = [0,3,6,9,12,15,18,21];
  const temperatures = [[13,12,14,17,21,22,19,16],[14,13,15,19,23,24,21,17],[14,14,16,18,20,21,19,17]];
  const conditions = ['Clear','Clear','Cloudy','Partly cloudy','Sunny','Sunny','Partly cloudy','Clear'];
  const symbols = ['☾','☾','☁','⛅','☀','☀','⛅','☾'];
  let active = 'weather', day = 0, selected = 3, position = 3, raf = 0, timer = 0, rotating = false, inView = true, unmountAudio;
  const hourText = i => String(slots[i]).padStart(2,'0') + ':00';
  const pills = slots.map((_, i) => {
    const button = document.createElement('button');
    button.className = 'hour-card';
    button.innerHTML = '<span></span><b aria-hidden="true"></b><strong></strong>';
    button.onclick = () => { setRotation(false); moveTo(i); };
    lab.querySelector('.orbit-pills').append(button);
    return button;
  });
  function paintOrbit() {
    const rx = orbit.clientWidth * .365, ry = orbit.clientHeight * .25;
    pills.forEach((button,i) => {
      const angle = (i - position) * Math.PI / 4 + Math.PI / 2;
      const depth = (1 + Math.sin(angle)) / 2;
      button.style.transform = 'translate(' + Math.cos(angle)*rx + 'px,' + Math.sin(angle)*ry + 'px) scale(' + (.67 + .38*depth) + ')';
      button.style.zIndex = Math.round(depth*50) + 1;
      button.style.opacity = .61 + .39*depth;
    });
  }
  function reportHour() {
    pills.forEach((button,i) => {
      button.firstElementChild.textContent = hourText(i);
      button.children[1].textContent = symbols[i];
      button.lastElementChild.textContent = temperatures[day][i]+'°';
      button.setAttribute('aria-pressed', i === selected);
      button.setAttribute('aria-label',hourText(i)+', '+temperatures[day][i]+' degrees, '+conditions[i]);
    });
    lab.querySelector('.day-report').textContent = hourText(selected)+' · '+temperatures[day][selected]+'°C · '+conditions[selected];
  }
  function moveTo(index) {
    selected = (index + slots.length) % slots.length;
    reportHour();cancelAnimationFrame(raf);
    const offset = ((selected - position + 12) % 8 + 8) % 8 - 4;
    const from = position, started = performance.now();
    function step(now) {
      const t = reduced.matches ? 1 : Math.min(1,(now-started)/520);
      position = from + offset*(1-(1-t)**3);paintOrbit();
      if(t<1) raf=requestAnimationFrame(step);
      else position=selected;
    }
    raf=requestAnimationFrame(step);
  }
  function setRotation(on) {
    clearInterval(timer);rotating=on;
    el('orbit-play').setAttribute('aria-pressed',on);
    el('orbit-play').textContent = on ? 'Pause rotation' : 'Rotate cards';
    if(on && active==='weather' && inView && !document.hidden) timer=setInterval(()=>moveTo(selected+1),1800);
  }
  el('orbit-play').onclick=()=>setRotation(!rotating);
  el('hour-prev').onclick=()=>{setRotation(false);moveTo(selected-1)};
  el('hour-next').onclick=()=>{setRotation(false);moveTo(selected+1)};
  lab.querySelectorAll('[data-day]').forEach(button=>button.onclick=()=>{
    day=Number(button.dataset.day);
    lab.querySelectorAll('[data-day]').forEach(b=>b.setAttribute('aria-pressed',b===button));
    setRotation(false);moveTo(day===0?3:4);
  });
  orbit.addEventListener('keydown',e=>{
    if(!['ArrowLeft','ArrowRight'].includes(e.key))return;
    e.preventDefault();setRotation(false);moveTo(selected+(e.key==='ArrowRight'?1:-1));pills[selected].focus();
  });
  let startX;
  orbit.addEventListener('pointerdown',e=>{startX=e.clientX});
  orbit.addEventListener('pointercancel',()=>{startX=undefined});
  orbit.addEventListener('pointerup',e=>{
    if(startX!==undefined && Math.abs(e.clientX-startX)>32){setRotation(false);moveTo(selected+(e.clientX<startX?1:-1))}
    startX=undefined;
  });
  new ResizeObserver(paintOrbit).observe(orbit);
  new IntersectionObserver(([entry])=>{inView=entry.isIntersecting;if(!inView)setRotation(false)}).observe(orbit);
  document.addEventListener('visibilitychange',()=>{if(document.hidden)setRotation(false)});
  reportHour();paintOrbit();

  const pages=[
    {name:'Appearance',group:'Personalization',label:'Accent color',options:['Sage','Amber','Sky'],keywords:'theme palette colours'},
    {name:'Bar & dock',group:'Personalization',label:'Bar density',options:['Compact','Comfortable','Spacious'],keywords:'spacing icons rail'},
    {name:'Motion',group:'Desktop',label:'Motion preset',options:['Serpantinum','Smooth','Elastic'],keywords:'animation window workspace'},
    {name:'Quick controls',group:'System',label:'Notifications',options:['Deliver','Do not disturb'],keywords:'dnd silence quiet notifications'}
  ];
  const values=['Sage','Comfortable','Serpantinum','Deliver'];
  let pageIndex=0;
  function drawSettingsNav() {
    const q=el('set-search').value.trim().toLowerCase();
    const nav=el('set-nav');nav.replaceChildren();let previous='';
    pages.forEach((p,i)=>{
      if(q && !(p.name+' '+p.label+' '+p.options.join(' ')+' '+p.keywords).toLowerCase().includes(q))return;
      if(previous!==p.group){const g=document.createElement('p');g.className='kicker';g.textContent=p.group;nav.append(g);previous=p.group}
      const b=document.createElement('button');b.textContent=p.name;b.setAttribute('aria-pressed',i===pageIndex);nav.append(b);
      b.onclick=()=>{pageIndex=i;drawSettingsNav();drawSettingsBody();nav.querySelector('[aria-pressed="true"]').focus()};
    });
    if(!nav.children.length)nav.textContent='No matching controls.';
  }
  function drawSettingsBody() {
    const p=pages[pageIndex];el('set-parent').textContent=p.group+' / '+p.name;el('set-title').textContent=p.label;
    el('set-controls').replaceChildren();
    p.options.forEach(option=>{
      const b=document.createElement('button');b.textContent=option;b.setAttribute('aria-pressed',values[pageIndex]===option);
      el('set-controls').append(b);
      b.onclick=()=>{
        values[pageIndex]=option;
        if(pageIndex===2){el('motion-preset').value=option;applyMotionPreset()}
        drawSettingsBody();el('set-controls').querySelector('[aria-pressed="true"]').focus();
      };
    });
    lab.querySelector('.settings-demo').style.setProperty('--accent',{Sage:'#b2d9a3',Amber:'#edc07e',Sky:'#aed5ed'}[values[0]]);
    lab.querySelector('.mini-rail').style.gap={Compact:'3px',Comfortable:'8px',Spacious:'15px'}[values[1]];
    lab.querySelector('.settings-sample>span').textContent=values[3]==='Deliver'?'Notifications on':'Do not disturb';
    el('set-result').textContent=p.label+' · '+values[pageIndex];
  }
  el('set-search').oninput=drawSettingsNav;
  drawSettingsNav();drawSettingsBody();

  const strip=lab.querySelector('.motion-strip'), first=lab.querySelector('.motion-space');
  let second=false, wide=false, closed=false;
  function applyMotionPreset(){
    const name=el('motion-preset').value;
    const [duration,curve]={Serpantinum:[500,'cubic-bezier(.05,.9,.1,1.05)'],Smooth:[330,'cubic-bezier(.22,.67,.18,1)'],Elastic:[500,'cubic-bezier(.18,.88,.26,1.12)']}[name];
    strip.style.setProperty('--dur',reduced.matches?'0ms':duration+'ms');strip.style.setProperty('--ease',curve);
  }
  function showMotion(){
    strip.style.transform=second?'translateX(-50%)':'translateX(0)';
    first.classList.toggle('wide',wide);first.classList.toggle('files-closed',closed);
    el('map-window').textContent=closed?'Open Files':'Close Files';
    el('split-space').disabled=closed||second;el('map-window').disabled=second;
    el('motion-state').textContent=second?'Workspace 2 · Music':closed?'Workspace 1 · Terminal expanded':wide?'Workspace 1 · Terminal takes the larger share':'Workspace 1 · Even split';
  }
  el('motion-preset').onchange=()=>{values[2]=el('motion-preset').value;applyMotionPreset();drawSettingsBody()};
  reduced.addEventListener('change',applyMotionPreset);
  el('switch-space').onclick=()=>{second=!second;showMotion()};
  el('map-window').onclick=()=>{closed=!closed;showMotion()};
  el('split-space').onclick=()=>{wide=!wide;showMotion()};applyMotionPreset();showMotion();

  function openLab(name){
    if(unmountAudio){unmountAudio();unmountAudio=undefined}
    setRotation(false);cancelAnimationFrame(raf);position=selected;active=name;
    buttons.forEach(b=>b.setAttribute('aria-pressed',b.dataset.lab===name));
    lab.querySelectorAll('[data-pane]').forEach(p=>p.hidden=p.dataset.pane!==name);
    if(name==='audio')unmountAudio=window.mountStudyPlayer(el('study-player'));
    if(name==='weather')paintOrbit();
  }
  buttons.forEach(b=>b.onclick=()=>openLab(b.dataset.lab));
  document.querySelectorAll('[data-open-lab]').forEach(b=>b.onclick=()=>{
    const dialog=b.closest('dialog[open]');if(dialog)dialog.close();
    openLab(b.dataset.openLab);lab.scrollIntoView();lab.querySelector('[data-lab="'+active+'"]').focus({preventScroll:true})
  });
})();
