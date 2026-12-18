import test from "node:test";
import assert from "node:assert/strict";
import {readFileSync} from "node:fs";

const html=readFileSync(new URL("../index.html",import.meta.url),"utf8");
test("loginHelp is a real paragraph and is not emitted as plain text",()=>{
 assert.match(html,/<\/form><p id="loginHelp"[^>]*role="status"><\/p>/);
 assert.doesNotMatch(html,/<\/form>p id="loginHelp"/);
 assert.equal((html.match(/<p id="loginHelp"/g)||[]).length,1);
});
test("login, signup, recovery, reset and language controls exist in valid forms",()=>{
 for(const id of ["auth","signup","forgotPassword","resetPassword","languageToggle"]){assert.match(html,new RegExp("id=\\\""+id+"\\\""))}
 assert.equal((html.match(/<form\b/g)||[]).length,(html.match(/<\/form>/g)||[]).length);
 assert.match(html,/value="ru"[^>]*>🇷🇺 Русский/);
 assert.match(html,/value="kk"[^>]*>🇰🇿 Қазақша/);
});
