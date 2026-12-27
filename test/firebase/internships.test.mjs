// Dedicated emulator/project: does not touch production or the main demo project.
import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
const project='demo-llankay-hu11',host='http://127.0.0.1:8180',root=`${host}/v1/projects/${project}/databases/(default)/documents`;
function token(uid){const enc=o=>Buffer.from(JSON.stringify(o)).toString('base64url');return `${enc({alg:'none',typ:'JWT'})}.${enc({iss:`https://securetoken.google.com/${project}`,aud:project,iat:Math.floor(Date.now()/1000),exp:Math.floor(Date.now()/1000)+3600,sub:uid,user_id:uid,email_verified:true,firebase:{sign_in_provider:'password'}})}.`;}
function value(v){if(v===null)return{nullValue:null};if(typeof v==='number')return Number.isInteger(v)?{integerValue:String(v)}:{doubleValue:v};if(typeof v==='string')return{stringValue:v};if(typeof v==='boolean')return{booleanValue:v};return{mapValue:{fields:fields(v)}};}
function fields(data){return Object.fromEntries(Object.entries(data).map(([k,v])=>[k,value(v)]));}
async function check(path,uid,data,status){const response=await fetch(`${root}/${path}`,{method:data?'PATCH':'GET',headers:{...(uid?{Authorization:`Bearer ${token(uid)}`}:{ }),'Content-Type':'application/json'},...(data?{body:JSON.stringify({fields:fields(data)})}:{})});assert.equal(response.status,status,`${path}: ${await response.text()}`);}
test('HU11 permisos por empresa, ubicación válida, ofertas abiertas y contactos',async()=>{
 const content=await readFile(new URL('../../firestore.rules',import.meta.url),'utf8');
 const load=await fetch(`${host}/emulator/v1/projects/${project}:securityRules`,{method:'PUT',headers:{'Content-Type':'application/json'},body:JSON.stringify({rules:{files:[{name:'firestore.rules',content}]}})});assert.equal(load.status,200,await load.text());
 await fetch(`${host}/emulator/v1/projects/${project}/databases/(default)/documents`,{method:'DELETE'});
 for(const [uid,role]of[['company-a','company'],['company-b','company'],['student','student']])await check(`users/${uid}`,uid,{name:'Synthetic user',role,createdAt:1},200);
 const place={latitude:-13.5319,longitude:-71.9675,address:'Synthetic address'},office={name:'Synthetic company',place,updatedAt:1};
 await check('companies/company-a','company-a',office,200);
 await check('companies/company-a','student',null,403);
 await check('internships/missing','company-a',null,404);
 await check('companies/company-a','company-b',office,403);
 await check('companies/student','student',office,403);
 await check('companies/company-a','company-a',{...office,place:{...place,latitude:91}},403);
 const offer={ownerId:'company-a',company:'Synthetic company',title:'Synthetic internship',description:'Synthetic description',mode:'Presencial',status:'open',email:'company@example.invalid',url:'',place,updatedAt:1};
 await check('internships/offer-a','company-a',offer,200);
 await check('internships/offer-a','student',null,200);
 await check('internships/offer-a',null,null,403);
 await check('internships/offer-a','company-b',{...offer,ownerId:'company-b'},403);
 await check('internships/student','student',{...offer,ownerId:'student'},403);
 await check('internships/invalid-place','company-a',{...offer,place:{...place,longitude:181}},403);
 await check('internships/invalid-contact','company-a',{...offer,email:'invalid'},403);
 await check('internships/valid-contact','company-a',{...offer,email:'student.smith@unsaac.edu.pe'},200);
 await check('internships/spaced-contact','company-a',{...offer,email:'bad email@example.invalid'},403);
 await check('internships/invalid-url','company-a',{...offer,url:'http://example.org'},403);
 await check('internships/missing-place','company-a',{...offer,place:null},403);
 await check('internships/extra-private-data','company-a',{...offer,studentLocation:place},403);
 await check('internships/hybrid','company-a',{...offer,mode:'Híbrida'},200);
 await check('internships/remote','company-a',{...offer,mode:'Remota',place:null},200);
 await check('internships/offer-a','company-a',{...offer,status:'closed',updatedAt:2},200);
 await check('internships/offer-a','student',null,403);
 await check('internships/offer-a','company-b',null,403);
 await check('internships/offer-a','company-a',null,200);
 await check('internships/offer-a','company-a',{...offer,updatedAt:3},200);
});
