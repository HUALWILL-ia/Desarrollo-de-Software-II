// Explicitly LOCAL fixture seeding. This script cannot target production.
import {initializeApp} from 'firebase-admin/app';
import {getAuth} from 'firebase-admin/auth';
import {getFirestore} from 'firebase-admin/firestore';
process.env.FIREBASE_AUTH_EMULATOR_HOST='127.0.0.1:9099';
process.env.FIRESTORE_EMULATOR_HOST='127.0.0.1:8080';
initializeApp({projectId:'demo-llankay'});
const auth=getAuth(),db=getFirestore();
for(const [uid,role] of [['demo-student','student'],['demo-company','company'],['demo-admin','admin']]){
 const email=`${role}@example.invalid`;
 try{await auth.getUser(uid);}catch(e){if(e.code!=='auth/user-not-found')throw e;await auth.createUser({uid,email,emailVerified:true,password:'Synthetic123',displayName:`Demo ${role} (synthetic)`});}
 if(role==='admin')await auth.setCustomUserClaims(uid,{role:'admin'});
 else if(!(await db.collection('users').doc(uid).get()).exists)await db.collection('users').doc(uid).set({name:`Demo ${role} (synthetic)`,role,createdAt:Date.now()});
}
const profile=db.collection('profiles').doc('demo-student');
if(!(await profile.get()).exists)await profile.set({name:'Estudiante DEMO (sintético)',title:'Desarrollo Flutter',summary:'Perfil sintético exclusivo del emulador local.',level:'Pregrado',technologies:['Flutter','Dart'],github:'',shareEmail:false,sharePhone:false,email:'',phone:'',available:true,photo:'',status:'active',updatedAt:Date.now()});
console.log('Solo emuladores demo-llankay. Cuentas sintéticas student/company/admin@example.invalid; clave Synthetic123.');

const office=db.collection('companies').doc('demo-company');
const demoPlace={latitude:-13.5319,longitude:-71.9675,address:'Zona DEMO en Cusco (sede ficticia)'};
if(!(await office.get()).exists)await office.set({name:'Empresa DEMO (sintética)',place:demoPlace,updatedAt:Date.now()});
const vacancy=db.collection('internships').doc('demo-internship');
if(!(await vacancy.get()).exists)await vacancy.set({ownerId:'demo-company',company:'Empresa DEMO (sintética)',title:'DEMO - Prácticas Flutter',description:'Oferta sintética exclusiva del emulador. No es una oportunidad real.',mode:'Presencial',status:'open',email:'company@example.invalid',url:'',place:demoPlace,updatedAt:Date.now()});
