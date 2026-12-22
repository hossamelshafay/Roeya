// Run with Firebase emulators only. Never points at the registered cloud project.
import {readFile} from 'node:fs/promises';
import {test, before, after} from 'node:test';
import {initializeTestEnvironment, assertFails, assertSucceeds} from '@firebase/rules-unit-testing';
import {doc, setDoc, updateDoc, deleteDoc, getDoc, serverTimestamp} from 'firebase/firestore';
import assert from 'node:assert/strict';
import {ref, uploadBytes, getBytes, deleteObject} from 'firebase/storage';

let environment;
before(async () => {
  if (!process.env.FIRESTORE_EMULATOR_HOST || !process.env.FIREBASE_STORAGE_EMULATOR_HOST) {
    throw new Error('Firestore and Storage emulator hosts are required. No cloud tests are allowed.');
  }
  environment = await initializeTestEnvironment({projectId: 'demo-roaye-rules',
    firestore: {rules: await readFile(new URL('./firestore.rules', import.meta.url), 'utf8')},
    storage: {rules: await readFile(new URL('./storage.rules', import.meta.url), 'utf8')},
  });
});
after(async () => { if (environment) await environment.cleanup(); });

test('projects require verified ownership on create, read, and update', async () => {
  const alice = environment.authenticatedContext('alice', {email_verified: true}).firestore();
  const bob = environment.authenticatedContext('bob', {email_verified: true}).firestore();
  const anonymous = environment.unauthenticatedContext().firestore();
  const unverified = environment.authenticatedContext('unverified').firestore();
  const data = {ownerId: 'alice', title: 'Project', type: 'residential', favorite: false,
    imageExtension: null, input: {}, result: {}, mediaState: 'none', updatedAt: serverTimestamp()};
  await assertSucceeds(setDoc(doc(alice, 'users/alice/projects/one'), data));
  await assertSucceeds(getDoc(doc(alice, 'users/alice/projects/one')));
  await assertFails(getDoc(doc(bob, 'users/alice/projects/one')));
  await assertFails(getDoc(doc(anonymous, 'users/alice/projects/one')));
  await assertFails(setDoc(doc(bob, 'users/alice/projects/one'), data));
  await assertFails(setDoc(doc(alice, 'users/alice/projects/one'), {...data, ownerId: 'bob'}));
  await assertFails(setDoc(doc(unverified, 'users/unverified/projects/one'), {...data, ownerId: 'unverified'}));
  const project = doc(alice, 'users/alice/projects/one');
  await assertSucceeds(updateDoc(project, {favorite: true, updatedAt: serverTimestamp()}));
  assert.equal((await getDoc(project)).data().favorite, true);
  await assertFails(updateDoc(doc(bob, 'users/alice/projects/one'), {
    favorite: false, updatedAt: serverTimestamp(),
  }));
});

test('private generated media rejects other users, invalid types and paths', async () => {
  const alice = environment.authenticatedContext('alice', {email_verified: true}).storage();
  const bob = environment.authenticatedContext('bob', {email_verified: true}).storage();
  const path = 'users/alice/projects/one/render.png';
  const image = new Uint8Array([137,80,78,71,13,10,26,10]);
  await assertSucceeds(uploadBytes(ref(alice, path), image, {contentType: 'image/png'}));
  await assertSucceeds(getBytes(ref(alice, path)));
  await assertFails(getBytes(ref(bob, path)));
  await assertFails(deleteObject(ref(bob, path)));
  await assertFails(uploadBytes(ref(alice, 'users/alice/projects/one/render.html'), image, {contentType: 'text/html'}));
  await assertFails(uploadBytes(ref(alice, 'users/bob/projects/one/render.png'), image, {contentType: 'image/png'}));
  await assertSucceeds(deleteObject(ref(alice, path)));
});

test('only verified owners can delete their profile document', async () => {
  const owner = environment.authenticatedContext('owner', {email_verified:true}).firestore();
  const stranger = environment.authenticatedContext('stranger', {email_verified:true}).firestore();
  const profile = 'users/owner';
  await assertSucceeds(setDoc(doc(owner,profile), {displayName:'Test',updatedAt:serverTimestamp()}));
  await assertFails(deleteDoc(doc(stranger,profile)));
  await assertSucceeds(deleteDoc(doc(owner,profile)));
});
test('email account lifecycle uses verified changes and fresh credentials', async () => {
  const host = process.env.FIREBASE_AUTH_EMULATOR_HOST;
  if (!/^127\.0\.0\.1:\d+$/.test(host ?? '')) throw Error('Loopback auth emulator required');
  const { initializeApp, deleteApp } = await import('firebase/app');
  const { getAuth, connectAuthEmulator, createUserWithEmailAndPassword, updateProfile,
    EmailAuthProvider, reauthenticateWithCredential, updatePassword, verifyBeforeUpdateEmail,
    applyActionCode, signOut, signInWithEmailAndPassword, deleteUser } = await import('firebase/auth');
  const assert = (await import('node:assert/strict')).default;
  const projectId = 'demo-roaye-rules';
  const app = initializeApp({projectId,apiKey:'demo-only'}, 'account-tests');
  try {
    const auth = getAuth(app);
    connectAuthEmulator(auth,`http://${host}`,{disableWarnings:true});
    const email = 'studio@example.test', updated = 'owner@example.test';
    const {user} = await createUserWithEmailAndPassword(auth,email,'test-original-pass');
    await updateProfile(user,{displayName:'Studio Owner'});
    assert.equal(user.displayName,'Studio Owner');
    await assert.rejects(reauthenticateWithCredential(user,EmailAuthProvider.credential(email,'incorrect')));
    await reauthenticateWithCredential(user,EmailAuthProvider.credential(email,'test-original-pass'));
    await updatePassword(user,'test-updated-pass');
    await verifyBeforeUpdateEmail(user,updated);
    const codes = await (await fetch(`http://${host}/emulator/v1/projects/${projectId}/oobCodes`)).json();
    const code = codes.oobCodes.findLast(row=>row.requestType==='VERIFY_AND_CHANGE_EMAIL');
    await applyActionCode(auth,code.oobCode);
    await signOut(auth);
    const changed=await signInWithEmailAndPassword(auth,updated,'test-updated-pass');
    await deleteUser(changed.user);
    await assert.rejects(signInWithEmailAndPassword(auth,updated,'test-updated-pass'));
  } finally {
    await deleteApp(app);
  }
});
