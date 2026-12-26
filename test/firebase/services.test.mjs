import {test} from 'node:test';
import assert from 'node:assert/strict';
const project='demo-llankay';
const auth='http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:';
async function authCall(action,data){const response=await fetch(`${auth}${action}?key=demo-emulator-only`,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(data)});const result=await response.json();assert.equal(response.status,200,JSON.stringify(result));return result;}
test('HU01/HU04 Auth and Storage emulator integration: register, login, reset, upload and reject unsafe files',async()=>{
 const email=`student-${Date.now()}@example.invalid`,password='Synthetic123';
 const account=await authCall('signUp',{email,password,returnSecureToken:true});
 const login=await authCall('signInWithPassword',{email,password,returnSecureToken:true});
 assert.equal(login.localId,account.localId);
 await authCall('sendOobCode',{requestType:'PASSWORD_RESET',email});
 const uid=account.localId,token=login.idToken;
 const user=await fetch(`http://127.0.0.1:8080/v1/projects/${project}/databases/(default)/documents/users/${uid}`,{method:'PATCH',headers:{Authorization:`Bearer ${token}`,'Content-Type':'application/json'},body:JSON.stringify({fields:{name:{stringValue:'Synthetic Student'},role:{stringValue:'student'},createdAt:{integerValue:'1'}}})});
 assert.equal(user.status,200,await user.text());
 async function upload(owner,contentType,bytes){return fetch(`http://127.0.0.1:9199/v0/b/${project}.appspot.com/o?uploadType=media&name=${encodeURIComponent(`avatars/${owner}/profile.jpg`)}`,{method:'POST',headers:{Authorization:`Bearer ${token}`,'Content-Type':contentType},body:bytes});}
 const jpeg=Buffer.from([255,216,255,217]);
 let result=await upload(uid,'image/jpeg',jpeg);assert.equal(result.status,200,await result.text());
 result=await upload('someone-else','image/jpeg',jpeg);assert.equal(result.status,403,await result.text());
 result=await upload(uid,'image/png',jpeg);assert.equal(result.status,403,await result.text());
 result=await upload(uid,'image/jpeg',Buffer.alloc(1024*1024+1));assert.equal(result.status,403,await result.text());
});
