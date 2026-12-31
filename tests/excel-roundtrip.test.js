"use strict";
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const html = fs.readFileSync(path.join(__dirname,"..","index.html"),"utf8");
const script = [...html.matchAll(/<script(?:\s[^>]*)?>([\s\S]*?)<\/script>/g)].map(x=>x[1]).find(Boolean);
assert.ok(script);
assert.ok(!/https?:\/\/[^"']*supabase/i.test(html));
assert.ok(html.includes("connect-src 'none'"));
class Element {
  constructor(id){this.id=id;this.children=[];this.value="";this.events={};this.classList={toggle(){},add(){},remove(){}};this.dataset={};}
  addEventListener(k,f){this.events[k]=f;}
  querySelectorAll(){return [];}
  append(...x){this.children.push(...x);if(!this.value)this.value=this.children[0]?.value||"";}
  replaceChildren(...x){this.children=x;this.value=x[0]?.value||"";}
  setAttribute(){} focus(){} click(){}
}
const elements = new Map();
const document = {getElementById(id){if(!elements.has(id))elements.set(id,new Element(id));return elements.get(id);},createElement(tag){return new Element(tag);}};
const window = {addEventListener(){},confirm(){return true;},XLSX:{}};
function Option(text,value){this.textContent=text;this.value=value;}
const code = script.replace("\n})();","\nwindow.TEST={guessHeader,existingColumn,readGenericRow,readNativeRow,buildExportMatrix,validateCases,IMPORT_FIELDS,EXPORT_SCHEMA,finish,rowDefaults};\n})();");
new Function("document","window","navigator","crypto","Option","XLSX",code)(document,window,{},require("node:crypto"),Option,window.XLSX);
const T=window.TEST;
const expected=Array.from({length:322},(_,i)=>["A"+String(i+1).padStart(4,"0"),"客戶"+((i%5)+1),"測試工程 "+(i+1),i%2?"外銷":"內銷","設計測試","業務測試",i%2?"重型架":"輕型架","OK","有","額外資訊 "+i]);
const matrix=[["測試份表"],["案件編號","客戶名稱","工程名稱","內外銷","設計人員","業務","架型","成交","計算書","其它欄位"],...expected];
const header=T.guessHeader(matrix);
assert.equal(header,2);
const headers=matrix[header-1];
const mapping=Object.fromEntries(T.IMPORT_FIELDS.map(([k,l,a])=>[k,T.existingColumn(headers,a)]));
const imported=matrix.slice(header).map((r,i)=>T.readGenericRow(r,headers,mapping,header+i+1,"測試表","歷史案件")).filter(Boolean);
assert.equal(imported.length,322);
const exported=T.buildExportMatrix(imported);
const restored=exported.slice(1).map(r=>T.readNativeRow(r,exported[0]));
assert.equal(restored.length,322);
imported.forEach((r,i)=>{
  assert.equal(r.case_no,expected[i][0]);
  assert.equal(r.customer_name,expected[i][1]);
  assert.equal(r.content,expected[i][2]);
  assert.equal(r.historical,true);
  assert.equal(r.deal_closed,false);
  assert.equal(r.done,false);
  assert.equal(r.source_extra,restored[i].source_extra);
  assert.equal(r.content,restored[i].content);
});
assert.throws(()=>T.validateCases([T.rowDefaults({case_no:"A"}),T.rowDefaults({case_no:"A"})]),/重複/);
const active=T.finish(T.rowDefaults({case_no:"T0001",content:"測試",plan_done:true,calc_done:true,deal_closed:true,revision_count:3}));
const activeExport=T.buildExportMatrix([active]);
const active2=T.readNativeRow(activeExport[1],activeExport[0]);
assert.equal(active2.done,true);
assert.equal(active2.plan_done,true);
assert.equal(active2.calc_done,true);
assert.equal(active2.deal_closed,true);
assert.equal(active2.revision_count,3);
assert.ok(document.getElementById("import-open").events.click);
console.log("PASS: startup, header detection, 322-row round trip, original fields, duplicate check, active state, no database URL");
