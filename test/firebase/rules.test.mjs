// Runs only against the local Firestore emulator. No production credentials.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
const root='http://127.0.0.1:8080/v1/projects/demo-llankay/databases/(default)/documents';
function token(uid,role,verified=true){const enc=o=>Buffer.from(JSON.stringify(o)).toString('base64url');return `${enc({alg:'none',typ:'JWT'})}.${enc({iss:'https://securetoken.google.com/demo-llankay',aud:'demo-llankay',iat:Math.floor(Date.now()/1000),exp:Math.floor(Date.now()/1000)+3600,sub:uid,user_id:uid,...(verified?{email_verified:true}:{}),firebase:{sign_in_provider:'password'},...(role?{role}:{})})}.`;}
function value(v){if(v===null)return {nullValue:null};if(Array.isArray(v))return {arrayValue:{values:v.map(value)}};if(typeof v==='boolean')return {booleanValue:v};if(typeof v==='number')return {integerValue:String(v)};if(typeof v==='object')return {mapValue:{fields:fields(v)}};return {stringValue:v};}
function fields(data){return Object.fromEntries(Object.entries(data).map(([k,v])=>[k,value(v)]));}
async function request(path,uid,data,role,verified=true){const response=await fetch(`${root}/${path}`,{method:data?'PATCH':'GET',headers:{Authorization:`Bearer ${token(uid,role,verified)}`,'Content-Type':'application/json'},...(data?{body:JSON.stringify({fields:fields(data)})}:{})});const body=await response.text();return {status:response.status,body};}
async function commit(uid,role,writes){const base='projects/demo-llankay/databases/(default)/documents';const response=await fetch(`${root}:commit`,{method:'POST',headers:{Authorization:`Bearer ${token(uid,role)}`,'Content-Type':'application/json'},body:JSON.stringify({writes:writes.map(([path,data])=>({update:{name:`${base}/${path}`,fields:fields(data)}}))})});return {status:response.status,body:await response.text()};}
const profile={name:'Synthetic Student',title:'Developer',summary:'Synthetic test data',level:'Pregrado',technologies:['Flutter'],github:'',shareEmail:false,sharePhone:false,email:'',phone:'',available:true,photo:'',status:'active',updatedAt:1};
test('Firebase rules: roles, ownership, privacy, project limits, favorites and audited moderation',async()=>{
 const rules=await readFile(new URL('../../firestore.rules',import.meta.url),'utf8');
 const load=await fetch('http://127.0.0.1:8080/emulator/v1/projects/demo-llankay:securityRules',{method:'PUT',headers:{'Content-Type':'application/json'},body:JSON.stringify({rules:{files:[{name:'firestore.rules',content:rules}]}})});
 assert.equal(load.status,200,await load.text());
 await fetch('http://127.0.0.1:8080/emulator/v1/projects/demo-llankay/databases/(default)/documents',{method:'DELETE'});
 async function check(path,uid,data,status,role,verified=true){const response=await request(path,uid,data,role,verified);assert.equal(response.status,status,`${path}: ${response.body}`);}
 await check('users/student','student',{name:'Synthetic student',role:'student',createdAt:1},200);
 await check('users/company','company',{name:'Synthetic company',role:'company',createdAt:1},200);
 await check('users/evil','evil',{name:'Synthetic evil',role:'admin',createdAt:1},403);
 await check('users/student','student',{name:'Synthetic student',role:'company',createdAt:1},403);
 await check('users/pending','pending',{name:'Synthetic pending',role:'student',createdAt:1},200,undefined,false);
 await check('profiles/pending','pending',profile,403,undefined,false);
 await check('profiles/student','student',profile,200);
 await check('profiles/student','pending',null,403,undefined,false);
 await check('reports/r0','pending',{reporterId:'pending',targetId:'student',reason:'Synthetic reason',resolved:false,updatedAt:1},403,undefined,false);
 await check('profiles/student','company',{...profile,name:'Unauthorized'},403);
 await check('profiles/student/private/contact','student',{email:'private@example.invalid',phone:'000'},200);
 await check('profiles/student/private/contact','company',null,403);
 await check('profiles/student','student',{...profile,summary:'x'.repeat(301)},403);
 await check('profiles/student','student',{...profile,photo:'data:image/jpeg;base64,'+'A'.repeat(40000)},200);
 await check('profiles/student','student',{...profile,photo:'data:image/jpeg;base64,'+'A'.repeat(70000)},403);
 await check('profiles/student','student',{...profile,photo:'https://example.invalid/x.jpg'},403);
 await check('profiles/student','student',{...profile,email:'private@example.invalid'},403);
 const project={ownerId:'student',title:'Synthetic project',description:'Synthetic description',technologies:['Dart'],category:'Investigación',url:'https://example.invalid',article:'',status:'active',updatedAt:1};
 await check('projects/student_19','student',project,200);
 await check('projects/student_20','student',project,403);
 await check('projects/student_0','company',{...project,ownerId:'company'},403);
 await check('projects/student_0','student',{...project,title:'x'.repeat(81)},403);
 const comment={projectId:'student_19',projectOwnerId:'student',authorId:'company',authorName:'Synthetic company',authorRole:'company',text:'Buen proyecto',status:'active',createdAt:5,updatedAt:5};
 await check('comments/c1','company',comment,200);
 await check('comments/c2','company',{...comment,projectOwnerId:'evil'},403);
 await check('comments/c3','company',{...comment,authorRole:'student'},403);
 await check('comments/c4','company',{...comment,text:'x'.repeat(501)},403);
 await check('comments/c5','pending',{...comment,authorId:'pending',authorRole:'student'},403,undefined,false);
 await check('comments/c1','company',{...comment,text:'Muy buen proyecto',updatedAt:6},200);
 await check('comments/c1','student',{...comment,text:'Editado por otro',updatedAt:7},403);
 await check('comments/c1','student',null,200);
 // Fase 5: aviso creado en el mismo batch que el comentario.
 const notice={ownerId:'student',type:'comment',senderId:'company',senderName:'Synthetic company',targetId:'student_19',refId:'c9',read:false,createdAt:9};
 let r=await commit('company','company',[['comments/c9',{...comment,createdAt:9,updatedAt:9}],['notifications/c_c9',notice]]);
 assert.equal(r.status,200,r.body);
 r=await commit('company','company',[['notifications/c_c1',{...notice,refId:'c1',senderName:'Fake'}]]);
 assert.equal(r.status,200,'c1 existe y es de company: permitido sin batch');
 r=await commit('company','company',[['notifications/c_cX',{...notice,refId:'cX'}]]);
 assert.equal(r.status,403,'aviso de un comentario inexistente');
 r=await commit('company','company',[['comments/c8',{...comment,createdAt:8,updatedAt:8}],['notifications/c_c8',{...notice,refId:'c8',ownerId:'evil'}]]);
 assert.equal(r.status,403,'aviso dirigido a quien no es dueño');
 await check('notifications/c_c9','student',null,200);
 await check('notifications/c_c9','evil',null,403);
 await check('notifications/c_c9','student',{...notice,read:true},200);
 await check('notifications/c_c9','student',{...notice,read:true,senderName:'Cambiado'},403);
 await check('favorites/company_student','company',{ownerId:'company',profileId:'student',savedAt:1,updatedAt:1},200);
 await check('favorites/student_student','student',{ownerId:'student',profileId:'student',savedAt:1,updatedAt:1},403);
 await check('reports/r1','company',{reporterId:'company',targetId:'student',reason:'Synthetic reason',resolved:false,updatedAt:1},200);
 await check('profiles/student','admin',{...profile,status:'suspended',moderationReason:'Synthetic reason',latestLogId:'missing',updatedAt:2},403,'admin');
 const name=path=>`projects/demo-llankay/databases/(default)/documents/${path}`;
 const result=await fetch(root+':commit',{method:'POST',headers:{Authorization:`Bearer ${token('admin','admin')}`,'Content-Type':'application/json'},body:JSON.stringify({writes:[{update:{name:name('profiles/student'),fields:fields({...profile,status:'suspended',moderationReason:'Synthetic reason',latestLogId:'a1',updatedAt:2})}},{update:{name:name('admin_logs/a1'),fields:fields({adminId:'admin',collection:'profiles',targetId:'student',action:'Suspender',reason:'Synthetic reason',createdAt:2})}}]})});
 assert.equal(result.status,200,await result.text());
 await check('profiles/student','company',null,403);
 await check('profiles/student','student',{...profile,updatedAt:3},403);
 await check('notifications/n1','company',{ownerId:'company',title:'Forged'},403);
});
