import { initializeApp } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { onDocumentWritten, onDocumentUpdated } from 'firebase-functions/v2/firestore';
initializeApp();
async function notify(uid, eventId, title, body) {
  const db=getFirestore();
  const notification=db.collection('notifications').doc(eventId);
  if((await notification.get()).exists)return;
  const devices=await db.collection('users').doc(uid).collection('devices').where('enabled','==',true).get();
  const tokens=devices.docs.map(d=>d.data().token).filter(t=>typeof t==='string');
  for(let offset=0;offset<tokens.length;offset+=500){
    const batch=tokens.slice(offset,offset+500);
    const result=await getMessaging().sendEachForMulticast({tokens:batch,notification:{title,body},data:{screen:'profile'}});
    await Promise.all(result.responses.map((r,i)=>r.error && ['messaging/registration-token-not-registered','messaging/invalid-registration-token'].includes(r.error.code)?db.collection('users').doc(uid).collection('devices').doc(batch[i]).delete():Promise.resolve()));
  }
  await notification.set({ownerId:uid,title,body,createdAt:FieldValue.serverTimestamp()});
}
export const favoriteCreated=onDocumentWritten('favorites/{id}',async event=>{
  const data=event.data?.after.data();if(!data || data.deleted===true || (event.data?.before.exists && event.data.before.data().deleted!==true))return;
  const profile=await getFirestore().collection('profiles').doc(data.profileId).get();
  if(profile.data()?.status==='active')await notify(data.profileId,event.id,'Llank’ay','Una empresa guardó tu perfil.');
});
export const profileModerated=onDocumentUpdated('profiles/{uid}',async event=>{
  const before=event.data?.before.data(),after=event.data?.after.data();
  if(before?.status!==after?.status)await notify(event.params.uid,event.id,'Estado de tu portafolio',`Tu perfil ahora está: ${after.status}`);
});
