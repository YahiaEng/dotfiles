const shapes = {
  brand:'<path d="m2 8 10-5 10 5-10 5z" fill="currentColor" stroke="none"/><path d="m2 12 10 5 10-5M2 16l10 5 10-5"/>',
  monitor:'<rect x="2" y="4" width="20" height="14" rx="2"/><path d="M8 21h8m-4-3v3"/>',
  book:'<path d="M3 4q6-1 9 2 3-3 9-2v15q-6-1-9 2-3-3-9-2zM12 6v15"/>',
  expand:'<path d="M4 9V4h5m6 0h5v5M4 15v5h5m6 0h5v-5"/>',
  close:'<path d="m5 5 14 14M19 5 5 19"/>',
  arch:'<path d="m12 2 9 19-7-4-2-6-2 6-7 4z" fill="currentColor" stroke="none"/>',
  wifi:'<path d="M2 8a16 16 0 0 1 20 0M5 12a11 11 0 0 1 14 0m-11 4a6 6 0 0 1 8 0"/><circle cx="12" cy="20" r="1"/>',
  volume:'<path d="M3 9h4l5-4v14l-5-4H3zM16 8q4 4 0 8m3-11q6 7 0 14"/>',
  battery:'<rect x="2" y="6" width="18" height="12" rx="2"/><path d="M22 10v4M5 9h10v6H5z" fill="currentColor"/>',
  partly:'<circle cx="15" cy="9" r="4" fill="#e1d29b" stroke="#e1d29b"/><path d="M15 1v1m5 2 1-1m0 6h2M9 3l1 1" stroke="#eddb97"/><path d="M4 19a3.4 3.4 0 0 1 .5-6.8 5.3 5.3 0 0 1 10-.5 3.7 3.7 0 1 1 1 7.3z" fill="#d2e1d5" stroke="#d2e1d5"/>',
  play:'<path d="m8 5 11 7-11 7z" fill="currentColor" stroke="none"/>', pause:'<path d="M8 5v14M16 5v14" stroke-width="4"/>',
  levels:'<path d="M3 10v4m4-9v14m5-17v20m5-15v10m4-8v6"/>',grid:'<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/>',
  terminal:'<rect x="2" y="4" width="20" height="16" rx="3"/><path d="m6 9 3 3-3 3m6 0h5"/>',folder:'<path d="M3 6h7l2 2h9v11H3z"/>',
  globe:'<circle cx="12" cy="12" r="9"/><ellipse cx="12" cy="12" rx="4" ry="9"/><path d="M3 12h18"/>',music:'<path d="M8 17V6l12-3v12M8 9l12-3"/><ellipse cx="5.5" cy="18" rx="2.5" ry="2"/><ellipse cx="17.5" cy="16" rx="2.5" ry="2"/>',
  sliders:'<path d="M5 3v7m0 4v7m7-18v12m0 4v2m7-18v3m0 4v11M2 12h6m1 5h6m1-9h6"/>',user:'<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>',
  image:'<rect x="3" y="3" width="18" height="18" rx="2"/><circle cx="8" cy="8" r="1.5"/><path d="m3 18 6-6 3 3 4-5 5 5"/>',
  bell:'<path d="M4 17h16c-3-2-3-5-3-8a5 5 0 1 0-10 0c0 3 0 6-3 8Zm6 3q2 3 4 0"/>',layers:'<path d="m2 8 10-5 10 5-10 5zM2 12l10 5 10-5M2 16l10 5 10-5"/>',
  cloud:'<path d="M6 19a5 5 0 0 1-.5-10 7 7 0 0 1 13-1 5.5 5.5 0 0 1-.5 11z"/>',layout:'<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M7 4v16M7 8h14"/>',panel:'<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M3 15h18"/>',plus:'<path d="M12 4v16M4 12h16"/>'
};
function icon(name){return '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">'+shapes[name]+'</svg>'}
document.querySelectorAll('[data-i]').forEach(el=>el.outerHTML=icon(el.dataset.i));
const $=s=>document.querySelector(s), all=s=>Array.from(document.querySelectorAll(s));
const papers=[['Aurora Ridge','hero'],['Mistline','alternate1'],['Afterglow','alternate2'],['Dark Orbit','alternate3'],['Jade Valley','alternate4']];
const desktop=$('#desktop'), feedback=$('#feedback'), player=$('#play');
let scene='shell',committed=0,selected=0,workspace=0,playing=false;
function setPaper(index){desktop.style.setProperty('--paper','url("assets/'+papers[index][1]+'.webp")')}
function selectPaper(index){
  selected=index;setPaper(index);$('#paper-name').textContent=papers[index][0];
  all('.slanted-list button').forEach((button,i)=>button.setAttribute('aria-pressed',i===index));
}
papers.forEach(([name,file],i)=>{
  const b=document.createElement('button');b.setAttribute('aria-label','Preview '+name);b.style.setProperty('--thumb','url("assets/'+file+'.webp")');b.addEventListener('click',()=>selectPaper(i));$('.slanted-list').append(b)
});
const workspaceCard=document.createElement('div');
workspaceCard.className='workspace-card glass';$('.shell-scene').append(workspaceCard);
const workspaces=[null,['terminal','Terminal','~  /  dotfiles','❯ git status --short'],['folder','Files','Pictures  /  Wallpapers','Aurora Ridge   ·   Mistline   ·   Afterglow']];
function switchWorkspace(index){
  workspace=index;all('.ws-btns button').forEach((b,i)=>b.setAttribute('aria-pressed',i===index));
  workspaceCard.hidden=index===0;$('.music').hidden=index!==0;
  if(index){const [symbol,title,path,body]=workspaces[index]; workspaceCard.innerHTML='<b>'+icon(symbol)+title+'</b><small>'+path+'</small><p>'+body+'</p>'}
  if(index) setPlaying(false);
  if(!matchMedia('(prefers-reduced-motion: reduce)').matches){
    const panel=index ? workspaceCard : $('.music');
    panel.animate([{opacity:.2,transform:'translateX(18px)'},{opacity:1,transform:'translateX(0)'}],{duration:180,easing:'ease-out'});
  }
}
workspaces.forEach((_,i)=>{const b=document.createElement('button');b.setAttribute('aria-label','Workspace '+(i+1));b.addEventListener('click',()=>switchWorkspace(i));$('.ws-btns').append(b)});
function setPlaying(value){
  playing=value;player.innerHTML=icon(playing?'pause':'play');player.setAttribute('aria-label',(playing?'Pause':'Play')+' spectrum animation');$('#spectrum').classList.toggle('playing',playing)
}
player.addEventListener('click',()=>setPlaying(!playing));
for(let i=0;i<46;i++){
  const bar=document.createElement('i');
  bar.style.setProperty('--level',(13+Math.abs(Math.sin(i*.31)*Math.sin(i*2.73)+Math.cos(i*.71)*.24)*65)+'%');
  bar.style.setProperty('--delay',(-i*.157)+'s');$('#spectrum').append(bar)
}
const sceneNotes={shell:['Shell concept','Select a workspace or play the spectrum.'],picker:['Wallpaper gallery','Choose a wallpaper, then apply or cancel.'],login:['Native greeter concept','Preview the Hyprland and Niri session choices.']};
function showScene(value){
  scene=value;desktop.dataset.view=value;
  all('[data-scene]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.scene===value));
  Object.keys(sceneNotes).forEach(key=>$('.'+key+'-scene').hidden=key!==value);
  $('.osbar').hidden=value!=='shell';if(value!=='shell')setPlaying(false);
  if(value==='picker')selectPaper(committed);else setPaper(committed);
  $('#scene-label').textContent=sceneNotes[value][0];$('#scene-hint').textContent=sceneNotes[value][1];
}
all('[data-scene]').forEach(b=>b.addEventListener('click',()=>showScene(b.dataset.scene)));
function leavePicker(apply){
  if(apply)committed=selected;showScene('shell');$('[data-scene="shell"]').focus({preventScroll:true});
  feedback.textContent=apply?'Applied '+papers[committed][0]+' to the desktop preview.':'Wallpaper preview canceled.'
}
$('#signin-demo').onclick=()=>{
  const session=$('#session').value;
  showScene('shell');switchWorkspace(0);$('[data-scene="shell"]').focus({preventScroll:true});
  $('#scene-hint').textContent=session+' session preview opened.';feedback.textContent=$('#scene-hint').textContent;
};
$('#apply-paper').onclick=()=>leavePicker(true);$('#cancel-paper').onclick=()=>leavePicker(false);
$('.slanted-list').addEventListener('keydown',e=>{
  if(!['ArrowLeft','ArrowRight','Enter'].includes(e.key))return;
  e.preventDefault();if(e.key==='Enter'){leavePicker(true);return} const next=(selected+(e.key==='ArrowRight'?1:-1)+papers.length)%papers.length;
  selectPaper(next);all('.slanted-list button')[next].focus();
});
all('[data-jump]').forEach(b=>b.onclick=()=>{showScene(b.dataset.jump);$('#showcase').scrollIntoView({block:'center'});$('[data-scene="picker"]').focus({preventScroll:true})});
const figure=$('#showcase'), expand=$('.expand'), modal=document.createElement('dialog');
modal.className='preview-dialog';modal.setAttribute('aria-label','Expanded desktop preview');document.body.append(modal);
const home=figure.parentNode;
expand.onclick=()=>{
  if(modal.open){modal.close();return}
  modal.append(figure);modal.showModal();expand.innerHTML=icon('close');expand.setAttribute('aria-label','Close expanded preview');expand.focus();
};
modal.addEventListener('close',()=>{home.append(figure);expand.innerHTML=icon('expand');expand.setAttribute('aria-label','Expand desktop preview');expand.focus()});
document.addEventListener('keydown',e=>{if(e.key==='Escape'&&scene==='picker'&&(modal.open||figure.contains(document.activeElement))){e.preventDefault();leavePicker(false)}});
$('#motion-toggle').onclick=()=>{
  const b=$('#motion-toggle'),open=b.getAttribute('aria-expanded')!=='true';
  b.setAttribute('aria-expanded',open);$('.notif-demo').classList.toggle('open',open);
  $('#notif-detail').textContent=open?'Download complete · Open file':'One notification';b.innerHTML=(open?'Collapse notification ':'Expand notification ')+icon('layers')
};
['60','250','1k','4k','16k'].forEach((freq,i)=>{
  const label=document.createElement('label'),range=document.createElement('input');range.type='range';range.min=-12;range.max=12;range.value=[4,1,-3,2,5][i];
  range.setAttribute('aria-label',freq+' Hz visual equalizer');const update=()=>{range.setAttribute('aria-valuetext',range.value+' decibels');range.title=range.value+' dB'};update();range.oninput=update;
  label.append(range,document.createTextNode(freq));$('.bands').append(label);
});
const layouts={rails:'A continuous frame keeps status and workspaces close to the tiled windows.',taskbar:'One reserved bottom edge groups running windows beside pinned apps and the system tray.',dock:'A centered floating dock groups pinned and running applications at the bottom edge.'};
function setLayout(name){all('[data-layout]').forEach(b=>b.setAttribute('aria-pressed',b.dataset.layout===name));$('.layout-canvas').dataset.layoutView=name;$('.layout-canvas').setAttribute('aria-label',$('[data-layout="'+name+'"]').textContent+' layout preview');$('#layout-desc').textContent=layouts[name]}
all('[data-layout]').forEach(b=>b.onclick=()=>setLayout(b.dataset.layout));
const navLinks=all('nav a');
function updateNav(){const index=navLinks.map(a=>$(a.hash).getBoundingClientRect().top).filter(y=>y<innerHeight*.4).length-1;navLinks.forEach((a,i)=>{if(i===Math.max(0,index))a.setAttribute('aria-current','location');else a.removeAttribute('aria-current')})}
window.addEventListener('scroll',updateNav,{passive:true});switchWorkspace(0);setLayout('rails');showScene('shell');updateNav();
