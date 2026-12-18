import test from "node:test";
import assert from "node:assert/strict";
import {LANGUAGE_KEY,normalizeLanguage,loadLanguage,saveLanguage,translateText} from "../i18n.mjs";
import {authErrorMessage} from "../auth-flow.mjs";

test("supports only Russian and Kazakh, defaulting safely to Russian",()=>{
 assert.equal(normalizeLanguage("kk"),"kk");
 assert.equal(normalizeLanguage("RU"),"ru");
 assert.equal(normalizeLanguage("en"),"ru");
});
test("persists the language under a namespaced local setting",()=>{
 const values=new Map(),storage={getItem:key=>values.get(key),setItem:(key,value)=>values.set(key,value)};
 assert.equal(loadLanguage(storage),"ru");
 assert.equal(saveLanguage("kk",storage),"kk");
 assert.equal(values.get(LANGUAGE_KEY),"kk");
 assert.equal(loadLanguage(storage),"kk");
});
test("translates known UI phrases and leaves user text or Kazakh mode untouched",()=>{
 assert.equal(translateText("  Жеке кабинет  ","ru"),"  Личный кабинет  ");
 assert.equal(translateText("Жеке кабинет","kk"),"Жеке кабинет");
 assert.equal(translateText("Пайдаланушы жазбасы","ru"),"Пайдаланушы жазбасы");
});
test("translates authentication success and error messages",()=>{
 assert.equal(translateText(authErrorMessage("Invalid login credentials"),"ru"),"Неверная почта или пароль.");
 assert.equal(translateText(authErrorMessage("Invalid login credentials"),"kk"),"Пошта немесе құпиясөз қате.");
});
