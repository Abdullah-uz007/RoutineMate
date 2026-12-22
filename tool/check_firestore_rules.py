"""Checks firestore.rules against the local emulator with two throwaway users."""
import json, time, urllib.request, urllib.error
P='routinemate-dev'; AUTH='http://127.0.0.1:9299/identitytoolkit.googleapis.com/v1/accounts:signUp?key=x'
BASE=f'http://127.0.0.1:8181/v1/projects/{P}/databases/(default)/documents'
def call(method,url,body=None,token=None):
    r=urllib.request.Request(url,method=method,data=json.dumps(body).encode() if body is not None else None,headers={'Content-Type':'application/json'})
    if token: r.add_header('Authorization','Bearer '+token)
    try:
        with urllib.request.urlopen(r,timeout=10) as x: return x.status,json.loads(x.read() or b'{}')
    except urllib.error.HTTPError as e: return e.code,json.loads(e.read() or b'{}')
def user(n):
    s,b=call('POST',AUTH,{'email':f'{n}-{time.time_ns()}@rules.test','password':'rules-check-1','returnSecureToken':True}); assert s==200,b
    return b['localId'],b['idToken']
def doc(uid,rid,title='Gym'): return {'fields':{'userId':{'stringValue':uid},'routineId':{'stringValue':rid},'title':{'stringValue':title}}}
def query(uid): return {'structuredQuery':{'from':[{'collectionId':'routines'}],'where':{'fieldFilter':{'field':{'fieldPath':'userId'},'op':'EQUAL','value':{'stringValue':uid}}}}}
a,ta=user('a'); b,tb=user('b'); mine=f'{BASE}/routines/{a}_r1'
cases=[
 ('Owner creates own routine',200,('PATCH',mine,doc(a,'r1'),ta)),
 ('Owner reads own routine',200,('GET',mine,None,ta)),
 ('Owner lists own routines',200,('POST',BASE+':runQuery',query(a),ta)),
 ('Owner updates own routine',200,('PATCH',mine,doc(a,'r1','Gym 2'),ta)),
 ('Signed-out user reads it',403,('GET',mine,None,None)),
 ('Other user reads it',403,('GET',mine,None,tb)),
 ('Other user lists them',403,('POST',BASE+':runQuery',query(a),tb)),
 ('Other user overwrites it',403,('PATCH',mine,doc(b,'r1'),tb)),
 ('Other user deletes it',403,('DELETE',mine,None,tb)),
 ('User creates one for someone else',403,('PATCH',f'{BASE}/routines/{a}_r2',doc(a,'r2'),tb)),
 ('Empty title is refused',403,('PATCH',f'{BASE}/routines/{a}_r3',doc(a,'r3',''),ta)),
 ('Any other collection',403,('PATCH',f'{BASE}/users/{a}',doc(a,'x'),ta)),
 ('Owner deletes own routine',200,('DELETE',mine,None,ta)),
]
bad=0
for name,want,(m,u,body,t) in cases:
    got,_=call(m,u,body,t); ok=got==want; bad+=not ok
    print(f"{'PASS' if ok else 'FAIL'}  {name:36} HTTP {got}")
print(f'{len(cases)-bad}/{len(cases)} rule checks passed')
raise SystemExit(bad)
