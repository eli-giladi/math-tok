'use strict';
const $=q=>document.querySelector(q), all=q=>[...document.querySelectorAll(q)], feed=$('#feed'), dialog=$('dialog'), body=$('#body');
const V=document.createElement('video'), courses=['הכול','חדו״א א׳','דיסקרטית'];
const state={saved:[],liked:[],seen:[],correct:[],missed:[],hits:0,tries:0,speed:1,current:1,course:0};
try{Object.assign(state,JSON.parse(localStorage.getItem('mt1')||'{}'))}catch{}
const save=()=>{try{localStorage.setItem('mt1',JSON.stringify(state))}catch{}};
let lessons=[],list=[],idx=-1,tab=0,filter=0,paused=false,lastTap=0,hold,held=false,progress=0,prior=0,deferred,timeout,tap,flashTimer;
V.loop=true;V.muted=true;V.defaultMuted=true;V.playsInline=true;V.setAttribute('playsinline','');V.preload='auto';
const lesson=()=>list[idx],has=(key,id)=>state[key].includes(id),color=id=>id%2?'var(--mint)':'var(--purple)';
function include(key,id,on=true){state[key]=state[key].filter(v=>v!==id);if(on)state[key].push(id);save()}
function toggle(key){include(key,lesson().id,!has(key,lesson().id));buttons()}
function toast(msg){const n=$('#toast');n.textContent=msg;n.hidden=false;clearTimeout(timeout);timeout=setTimeout(()=>n.hidden=true,2400)}
function showSignal(html,ms=0){clearTimeout(flashTimer);const n=$('#signal');n.className=html===glyph.Heart?'love':'';n.innerHTML=html;n.hidden=!html;if(ms)flashTimer=setTimeout(()=>showSignal(paused?glyph.Play:''),ms)}
function play(){
 if(tab||paused||document.hidden||dialog.open||!V.src)return;
 const src=V.src;
 V.play().catch(e=>{if(src===V.src&&e.name!=='AbortError'&&!dialog.open&&!tab&&!document.hidden){paused=true;showSignal(glyph.Play)}});
}
function pause(){V.pause();paused=true;showSignal(glyph.Play)}
function show(title,html){V.pause();$('#heading').textContent=title;body.innerHTML=html;if(!dialog.open)dialog.showModal();dialog.scrollTop=0}
$('#close').innerHTML=glyph.X;$('#close').onclick=()=>dialog.close();
dialog.onclose=()=>{buttons();if(tab===3)renderPage();play()};
dialog.onclick=e=>{if(e.target===dialog&&e.clientY<dialog.getBoundingClientRect().top)dialog.close()};
document.addEventListener('visibilitychange',()=>document.hidden?V.pause():play());
window.addEventListener('pagehide',()=>V.pause());window.addEventListener('pageshow',play);
function buttons(){
 if(!lesson())return;
 const id=lesson().id;
 document.documentElement.style.setProperty('--a',color(id));
 for(const [key,button] of [['saved','#save'],['liked','#like']]){
  $(button).classList.toggle('active',has(key,id));$(button).setAttribute('aria-pressed',has(key,id))
 }
 $('#quiz').innerHTML=(has('correct',id)&&!has('missed',id)?glyph.CircleCheck:glyph.Zap)+'תרגול קצר';
 $('#audio').innerHTML=V.muted?glyph.VolumeX:glyph.Volume2;
 $('#audio').setAttribute('aria-label',V.muted?'הפעלת שמע':'השתקה');$('#rate').textContent=state.speed+'×';
}
function select(i){
 if(i===idx||!list[i])return;
 V.pause();idx=i;const l=lesson();state.current=l.id;save();
 paused=false;progress=prior=0;clearTimeout(tap);lastTap=0;showSignal('');
 feed.children[i].appendChild(V);
 V.poster='Media/'+l.id+'.jpg';V.src='Media/'+l.id+'.mp4';
 V.playbackRate=state.speed;buttons();play()
}
function start(filter,id){
 state.course=filter;list=lessons.filter(l=>!filter||(l.id%2?1:2)===filter);
 all('#courses button').forEach((b,i)=>{b.classList.toggle('active',i===filter);b.setAttribute('aria-pressed',i===filter)});
 const n=Math.max(0,list.findIndex(l=>l.id===id));
 V.pause();idx=-1;feed.innerHTML=list.map(l=>'<div class="slide" aria-label="'+l.topic+'"><img alt="" loading="lazy" src="Media/'+l.id+'.jpg"></div>').join('');
 feed.scrollTop=n*feed.clientHeight;select(n)
}
feed.onscroll=()=>{if(!tab&&feed.clientHeight)select(Math.round(feed.scrollTop/feed.clientHeight))};
new ResizeObserver(()=>{if(!tab&&idx>=0)feed.scrollTop=idx*feed.clientHeight}).observe(feed);
V.onloadedmetadata=()=>{V.playbackRate=state.speed};
V.ontimeupdate=()=>{
 const t=V.currentTime;
 if(t>prior&&t-prior<1&&!V.seeking)progress+=t-prior;
 prior=t;
 if(lesson()&&progress>=17&&!has('seen',lesson().id))include('seen',lesson().id);
 $('#elapsed').textContent='0:'+String(Math.floor(t)).padStart(2,'0');$('#seek').value=t
};
V.onerror=()=>{if(!tab){pause();toast('הסרטון לא נטען. בדקו את החיבור ונסו שוב')}};
$('#seek').oninput=e=>{if(V.readyState)V.currentTime=Number(e.target.value)};
$('#audio').onclick=()=>{V.muted=!V.muted;buttons();if(paused){paused=false;showSignal('')}play()};
$('#rate').onclick=()=>{show('מהירות ניגון',[.75,1,1.25,1.5,2].map(r=>'<button class="option" data-rate="'+r+'">'+(state.speed===r?glyph.Check:'')+'<bdi dir="ltr">'+r+'×</bdi></button>').join(''));
 all('[data-rate]').forEach(b=>b.onclick=()=>{V.playbackRate=state.speed=Number(b.dataset.rate);save();dialog.close()})};
$('#like').innerHTML=glyph.Heart;$('#save').innerHTML=glyph.Bookmark;$('#share').innerHTML=glyph.Share;
$('#save').onclick=()=>toggle('saved');$('#like').onclick=()=>toggle('liked');
$('#share').onclick=async()=>{
 const u=new URL('./',location.href);u.searchParams.set('v',lesson().id);
 try{if(navigator.share)await navigator.share({title:'MathTok',text:lesson().title,url:u.href});
 else {await navigator.clipboard.writeText(u.href);toast('הקישור הועתק')}}catch(e){if(e.name!=='AbortError')show('שיתוף שיעור','<p dir="ltr">'+u.href+'</p>')}
};
feed.onpointerdown=()=>{held=false;hold=setTimeout(()=>{V.playbackRate=2;held=true;showSignal('2×')},440)};
feed.onpointerup=feed.onpointercancel=feed.onpointerleave=()=>{clearTimeout(hold);if(held){V.playbackRate=state.speed;showSignal(paused?glyph.Play:'')}};
feed.oncontextmenu=e=>e.preventDefault();
function togglePlay(){if(paused||V.paused){if(V.error)V.load();paused=false;showSignal('');play()}else pause()}
feed.onclick=()=>{
 if(held)return;
 if(paused){togglePlay();return}
 if(Date.now()-lastTap<280){clearTimeout(tap);include('liked',lesson().id);buttons();showSignal(glyph.Heart,600);lastTap=0}
 else{lastTap=Date.now();tap=setTimeout(togglePlay,280)}
};
document.onkeydown=e=>{
 if(tab||dialog.open||e.target.matches('input,button'))return;
 if(e.key===' '){e.preventDefault();togglePlay()}
 if(['ArrowDown','ArrowUp'].includes(e.key)){e.preventDefault();feed.scrollBy({top:feed.clientHeight*(e.key==='ArrowDown'?1:-1),behavior:'smooth'})}
};
function quiz(batch,i=0){
 const l=batch[i];
 show(batch.length===1?l.topic:'שאלה '+(i+1)+' מתוך '+batch.length,'<h3>'+l.question+'</h3>'+l.options.map(o=>'<button class="answer">'+o+'</button>').join('')+'<section id="feedback" aria-live="polite"></section>');
 const answers=all('.answer');
 answers.forEach((b,k)=>b.onclick=()=>{
   const ok=k===l.answer,first=!has('correct',l.id);
   state.tries++;if(ok){state.hits++;include('correct',l.id)}include('missed',l.id,!ok);
   answers.forEach(a=>a.disabled=true);answers[l.answer].classList.add('good');if(!ok)b.classList.add('bad');
   $('#feedback').innerHTML='<h3>'+(ok?(first?'נכון! קיבלת 10 נקודות':'תשובה נכונה!'):'כמעט. הנה ההסבר')+'</h3><p>'+l.why+'</p><button class="primary" id="done">'+(batch[i+1]?'לשאלה הבאה':'סיום התרגול')+'</button>'+(!ok?'<button id="retry">לנסות שוב</button>':'');
   $('#done').onclick=()=>batch[i+1]?quiz(batch,i+1):dialog.close();
   if(!ok)$('#retry').onclick=()=>quiz(batch,i);
   $('#done').scrollIntoView({block:'nearest'})
 })
}
$('#quiz').onclick=()=>quiz([lesson()]);
function row(l){return '<button class="lesson" data-id="'+l.id+'" style="--a:'+color(l.id)+'"><img loading="lazy" src="Media/'+l.id+'.jpg" alt=""><span><em>'+(l.id%2?'חדו״א א׳':'דיסקרטית')+(has('seen',l.id)?' · צפית':'')+'</em><b>'+l.topic+'</b><small>'+l.title+'</small></span>'+glyph.Play+'</button>'}
function rows(arr){$('#results').innerHTML=arr.length?arr.map(row).join(''):'<p class="dim">'+(tab===2?'אין כאן עדיין סרטונים. אפשר לסמן אותם במסך הבית.':'אין תוצאות מתאימות')+'</p>';
 all('.lesson').forEach(b=>b.onclick=()=>{navigate(0);start(0,Number(b.dataset.id))})}
function norm(t){return t.replace(/[^א-תa-z0-9]/gi,'').toLowerCase()}
function renderPage(){
 const page=$('#page');page.innerHTML='<div class="top"><h1>'+['','כל הנושאים','הספרייה שלי','ההתקדמות שלי'][tab]+'</h1><button id="settings" aria-label="התקנה והגדרות">'+glyph.Settings+'</button></div>';
 if(tab===3){
   const review=lessons.filter(l=>has('missed',l.id));
   page.insertAdjacentHTML('beforeend','<div class="numbers">'+[[state.correct.length*10,'נקודות'],[state.seen.length,'צפיתי'],[state.correct.length,'פתרתי'],[state.tries?Math.round(state.hits/state.tries*100)+'%':'—','הצלחה']].map(a=>'<span><b dir="ltr">'+a[0]+'</b>'+a[1]+'</span>').join('')+'</div><h3>צפייה לפי קורס</h3>'+[1,2].map(i=>{
     const n=state.seen.filter(x=>(x%2?1:2)===i).length;
     return '<div class="top">'+courses[i]+'<small>'+n+' מתוך 10</small></div><progress style="--a:'+color(i)+'" max="10" value="'+n+'"></progress>'
   }).join('')+'<button id="review" class="primary">'+(review.length?'תרגול חוזר על הטעויות שלי':'בוחן קצר · 5 שאלות')+'</button><p class="dim">ההתקדמות נשמרת במכשיר הזה. כל תשובה נכונה ראשונה לשאלה מזכה ב־10 נקודות.</p><div id="results"></div>');
   if(review.length)rows(review);
   $('#review').onclick=()=>quiz(review.length?review:[...lessons].sort(()=>Math.random()-.5).slice(0,5))
 }else{
  page.insertAdjacentHTML('beforeend','<input id="q" type="search" dir="auto" aria-label="חיפוש" placeholder="חיפוש נושא, מושג או שאלה"><div class="filters">'+(tab===1?courses:['שמורים','אהבתי','צפיתי']).map(txt=>'<button>'+txt+'</button>').join('')+'</div><div id="results"></div>');
  function search(){
    all('.filters button').forEach((b,i)=>b.classList.toggle('active',i===filter));
    const q=$('#q').value.split(/\s+/).map(norm);
    rows(lessons.filter(l=>{const c=l.id%2?1:2;return (tab===1?(!filter||filter===c):has(['saved','liked','seen'][filter],l.id))&&q.every(w=>norm([l.topic,l.title,courses[c],...l.captions,l.question,l.why,c===2?'בדידה':''].join(' ')).includes(w))}))
  }
  $('#q').oninput=search;all('.filters button').forEach((b,i)=>b.onclick=()=>{filter=i;search()});search()
 }
 $('#settings').onclick=install
}
function navigate(n){
 clearTimeout(tap);tab=n;filter=0;
 $('#home').hidden=n!==0;$('#page').hidden=!n;
 all('nav button').forEach((b,i)=>b.classList.toggle('active',i===n));
 if(n){V.pause();renderPage();$('#page').scrollTop=0}
 else{feed.scrollTop=idx*feed.clientHeight;play()}
}
$('nav').innerHTML=['בית','נושאים','שמורים','התקדמות'].map((t,i)=>'<button>'+[glyph.House,glyph.LayoutGrid,glyph.Bookmark,glyph.ChartNoAxesColumn][i]+t+'</button>').join('');
all('nav button').forEach((b,i)=>b.onclick=()=>navigate(i));
$('#search').innerHTML=glyph.Search;$('#search').onclick=()=>{navigate(1);$('#q').focus()};
all('#courses button').forEach((b,i)=>b.onclick=()=>start(i));
const standalone=matchMedia('(display-mode: standalone)').matches||navigator.standalone;
if(standalone)$('#install span').hidden=true;
window.addEventListener('beforeinstallprompt',e=>{e.preventDefault();deferred=e});
function install(){
 const android=/android/i.test(navigator.userAgent);
 show(standalone?'MathTok במכשיר שלי':'התקנת MathTok', (standalone?'<p>האפליקציה כבר נפתחה ממסך הבית.</p>':android?'<p>ב־Chrome פותחים את תפריט שלוש הנקודות ובוחרים התקנת אפליקציה או הוספה למסך הבית.</p>':'<ol><li>פותחים את הקישור ב־Safari באייפון.</li><li>לוחצים על שיתוף '+glyph.Share+' ובוחרים ״הוספה למסך הבית״ '+glyph.SquarePlus+'.</li><li>מפעילים ״פתיחה כיישום רשת״, אם האפשרות מופיעה, ולוחצים ״הוספה״.</li></ol>')+(deferred?'<button class="primary" id="prompt">התקנה במכשיר</button>':'')+'<h3>צפייה ללא אינטרנט</h3><p>כדי לשמור את הסרטונים באייפון, פתחו קודם את MathTok מהאייקון במסך הבית ולחצו כאן על הורדה.</p><button class="option" id="download">'+glyph.Download+'הורדת 20 הסרטונים · כ־32 מ״ב</button><p class="dim">הסרטונים וההתקדמות נשמרים במכשיר. מחיקת נתוני האתר עלולה להסיר אותם.</p>');
 if($('#prompt'))$('#prompt').onclick=async()=>{await deferred.prompt();deferred=null};
 $('#download').onclick=async e=>{
  const b=e.currentTarget;b.disabled=true;
  try{
   if(!('serviceWorker' in navigator))throw Error();
   await navigator.serviceWorker.ready;
   const cache=await caches.open('mathtok-movies-v1');
   let n=0;
   for(const l of lessons){
    b.textContent='מוריד סרטון '+(++n)+' מתוך 20';
    const path='Media/'+l.id+'.mp4';if(!await cache.match(path))await cache.add(path)
   }
   b.textContent='כל 20 הסרטונים זמינים במכשיר ✓'
  }catch{b.textContent='ההורדה נעצרה. לחצו להמשך';b.disabled=false}
 }
}
$('#install').onclick=install;
if('serviceWorker' in navigator)navigator.serviceWorker.register('./sw.js').catch(()=>toast('צפייה ללא אינטרנט אינה זמינה כעת'));
fetch('Media/lessons.json').then(r=>r.json()).then(data=>{
 lessons=data;const id=Number(new URL(location.href).searchParams.get('v'));
 navigate(0);start(id?0:state.course,id||state.current);
 if(location.hash==='#install')install()
}).catch(()=>show('לא הצלחנו לטעון את הסרטונים','<button class="primary" onclick="location.reload()">ניסיון נוסף</button>'));

