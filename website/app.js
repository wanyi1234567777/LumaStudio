const repo="https://github.com/wanyi1234567777/LumaStudio", r=window.releaseInfo
const asset=repo+"/releases/download/v"+r.version+"/", prefix=asset+"LumaStudio-"+r.version+"-Windows-x64-"
const el=s=>document.querySelector(s), all=s=>document.querySelectorAll(s)
let language=0, slide=0
const shot=(key,label)=>`<button class="shot"><img alt="${label}" width="1920" height="1079" src="media/${key}.webp" loading="lazy"></button>`
const demos=[
 ['coffee','composition','分离杯碟，调整位置与角度，合成到新桌布。|The cup and saucer were repositioned on a new surface.'],
 ['before','after','放大碟子左边缘，观察画笔修整的轮廓。|Inspect the left rim at higher magnification.'],
 ['coffee','background','保持杯碟位置，只更换桌面。|A new tablecloth with the subject in place.'],
 ['background-detail','patched-detail','局部放大，观察红色碟面上的浅色斑点。|Look for the pale spot on the red saucer.']]
const gallery=[['studio','深色工作台|Dark studio'],['light','浅色工作台|Light studio'],['refine','400% 修边|Edges at 400%'],['white','白底检查|White proof'],['layers','图层管理|Layers'],['repair','照片修复|Repair'],['filter','图像滤波|Filtering'],['lab','算法实验|Experiments']]
const features=[
['cut','精细到每一处边缘|Cut out fine details','框选主体，用前景和背景笔纠正轮廓。放大至 400%，在黑底、白底和棋盘格间切换，看清杯沿残留的颜色，再用软蒙版修整。|Outline a subject with GrabCut, correct the mask with a brush and inspect edges at 400% on black, white or a checkerboard.'],
['place','自由组合你的画面|Find the right composition','换一张桌布，让杯子靠近光线。直接拖动画布手柄移动、缩放与旋转主体，关联的修复补丁会一起移动。|Change the tablecloth. Drag the handles to move, scale or rotate the cup. Linked repairs travel with their subject.'],
['open','从上一次编辑继续|Pick up where you left off','把原片、图层、蒙版和历史一起保存到 .luma 工程。再次打开，仍能撤销上一步，或尝试另一种构图。|Keep the original, layers, masks and history in a .luma project. Reopen it to undo a step or try a new arrangement.'],
['lab','让图像处理算法看得见|See how algorithms work','用同一张照片试验不同滤波器，观察差异图和质量指标。从阈值分割到区域分析，逐步验证自己的判断。|Compare filters on a single image using difference maps and quality scores. Explore thresholding and region analysis visually.']]
const faq=[
['是否免费？|Is it free?','免费。自主开发代码采用 MIT 许可，第三方组件保留各自条款。|Yes. Original code uses MIT. Third-party terms still apply.'],
['需要账号吗？|Do I need an account?','不需要。安装或解压后直接使用。|No. Install or extract and start editing.'],
['必须联网吗？|Can I work offline?','下载后可离线编辑。访问外部文档和反馈页面需联网。|Yes. External documentation and issue reporting need a connection.'],
['照片会上传吗？|Are photos uploaded?','照片在本机处理。分享工程时请注意其中嵌入了原片。|No. Editing is local. Shared projects include the source image.'],
['支持哪些系统？|Which platforms?','提供 Windows x64 版，建议 Windows 11。桌面界面为简体中文。|Windows x64. Windows 11 recommended. The editor uses Simplified Chinese.'],
['安装版和便携版有什么区别？|Installer or portable?','安装版创建快捷方式和卸载入口。便携版完整解压后运行，偏好设置仍保存在本机。|Setup creates shortcuts and an uninstall entry. Extract the entire ZIP for portable use. Preferences still live on the computer.'],
['怎样导出透明 PNG？|How do I export transparency?','应用抠图和修边，选中可见主体层，选择「透明主体 PNG」。|Apply the cutout, select the visible subject and use 透明主体 PNG.'],
['如何保存工程？|How do I save a project?','应用草稿，在文件菜单选择「保存工程」，保存为 .luma。|Apply drafts, choose 保存工程 from the file menu and save a .luma file.'],
['在哪里查看源码？|Where is the code?','从顶部 GitHub 进入仓库，打开 src、qml 与 shaders。|Open GitHub above and browse src, qml and shaders.'],
['如何反馈问题？|How can I report an issue?','在 GitHub Issues 选择模板，附版本、系统和复现步骤。请先移除私人照片和路径。|Use a GitHub issue template. Include the version and reproduction steps without private data.'],
['为什么提示未知发布者？|Why an unknown publisher?','此 Beta 未购买代码签名证书。请确认来源和校验值，保留 Windows 安全保护。存疑时不要运行。|This beta is unsigned. Verify its source and hash, keep Windows protections enabled and stop if unsure.'],
['怎样验证完整性？|How do I verify my file?','在下载目录用 PowerShell 运行 Get-FileHash 文件名 -Algorithm SHA256，将完整结果与 SHA256SUMS.txt 对照。|In PowerShell run Get-FileHash filename -Algorithm SHA256 and compare the full hash with SHA256SUMS.txt.']]
el('#features').innerHTML=features.map(([k,title,p])=>`<article>${shot(k,title)}<div><h2>${title}</h2><p>${p}</p></div></article>`).join('')
el('.gallery').innerHTML=gallery.map(([k,l])=>`<figure>${shot(k,l)}<figcaption>${l}</figcaption></figure>`).join('')
el('.faq').innerHTML+=faq.map(([q,a])=>`<details><summary>${q}</summary><p>${a}</p></details>`).join('')
all('[data-path]').forEach(a=>a.href=repo+a.dataset.path)
all('.v').forEach(v=>v.textContent='v'+r.version)
el('time').textContent=r.date||'待发布|Pending release'
el('#setup').href=prefix+'Setup.exe'
el('#zip').href=prefix+'Portable.zip'
el('#setup small').textContent='EXE　'+(r.setup/1e6).toFixed(2)+' MB'
el('#zip small').textContent='ZIP　'+(r.portable/1e6).toFixed(2)+' MB'
el('#source').href=repo+'/archive/refs/tags/v'+r.version+'.zip'
el('#hash').href=asset+'SHA256SUMS.txt'
const nodes=[],walker=document.createTreeWalker(document.body,NodeFilter.SHOW_TEXT)
while(walker.nextNode()){
 const n=walker.currentNode
 if(n.data.includes('|'))nodes.push([n,n.data.split('|')])
}
const labels=Array.from(all('.shot img'),img=>[img,img.alt.split('|')])
function translate(){
 document.documentElement.lang=['zh-CN','en'][language]
 document.title='Luma Studio · '+['免费开源的桌面照片编辑器','Free open-source photo editor'][language]
 for(const [n,data] of nodes)n.data=data[language]
 for(const [img,data] of labels)img.alt=data[language]||data[0]
 el('#note').textContent=demos[slide][2].split('|')[language]
}
el('#theme').onclick=()=>{
 const light=document.body.classList.toggle('light')
 el('#theme img').src=light?'moon.svg':'sun.svg'
 el('.heroImage img').src=light?'media/light.webp':'media/studio.webp'
}
el('#lang').onclick=()=>{language=1-language;translate()}
el('#menu').onclick=()=>el('#menu').setAttribute('aria-expanded',el('nav').classList.toggle('show'))
el('nav').onclick=()=>{el('nav').classList.remove('show');el('#menu').setAttribute('aria-expanded','false')}
all('.shot').forEach(b=>b.onclick=()=>{const pic=el('dialog img');pic.src=b.firstChild.src;pic.alt=b.firstChild.alt;el('dialog').showModal()})
el('dialog').onclick=e=>{if(e.target!==el('dialog img'))el('dialog').close()}
all('.tabs button').forEach((b,i)=>b.onclick=()=>select(i))
el('input').oninput=e=>el('.wipe').style.setProperty('--x',e.target.value+'%')
function select(i){
 slide=i
 all('.tabs button').forEach((b,n)=>b.setAttribute('aria-pressed',i===n))
 el('#before').src='media/'+demos[i][0]+'.png';el('#after').src='media/'+demos[i][1]+'.png'
 el('input').value=50;el('.wipe').style.setProperty('--x','50%')
 translate()
}
select(0)
