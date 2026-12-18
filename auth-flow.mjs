export function normalizeEmail(value){return String(value??"").trim().toLowerCase();}
export function isValidEmail(value){const email=normalizeEmail(value);return email.length<=254&&/^[^\s@]+@[^\s@]+\.[^\s@]+$/u.test(email);}
export function validatePassword(value){
 const password=String(value??"");
 const classes=[/[a-z]/u,/[A-Z]/u,/[0-9]/u,/[^A-Za-z0-9\s]/u].filter(pattern=>pattern.test(password)).length;
 if(password.length<10)return{valid:false,reason:"Use at least 10 characters."};
 if(password.length>128)return{valid:false,reason:"Password is too long."};
 if(/\s/u.test(password))return{valid:false,reason:"Password must not contain spaces."};
 if(classes<3)return{valid:false,reason:"Use at least three of: lowercase, uppercase, number, symbol."};
 return{valid:true,reason:""};
}
export function isValidTimeZone(value){try{new Intl.DateTimeFormat("en",{timeZone:value}).format();return true;}catch{return false;}}
export function parseAuthCallback(search="",hash=""){
 const text=String(hash||search||"").replace(/^[?#]/u,"");
 if(!text)return null;
 const params=new URLSearchParams(text);
 const error=params.get("error_description")||params.get("error")||params.get("error_code");
 if(error)return{error:decodeURIComponentSafe(error),type:params.get("type")||""};
 const access_token=params.get("access_token");
 if(!access_token)return null;
 return{access_token,refresh_token:params.get("refresh_token")||"",expires_in:Number(params.get("expires_in")||3600),type:params.get("type")||""};
}
function decodeURIComponentSafe(value){try{return decodeURIComponent(String(value).replace(/\+/gu,"%20"));}catch{return String(value);}}
export function authErrorMessage(error){
 const text=String(error?.message||error||"").toLowerCase();
 if(text.includes("invalid login credentials"))return"Пошта немесе құпиясөз қате.";
 if(text.includes("user already registered")||text.includes("already been registered"))return"Бұл поштада аккаунт болуы мүмкін. Кіріп көріңіз немесе құпиясөзді қалпына келтіріңіз.";
 if(text.includes("email not confirmed"))return"Алдымен поштаға келген растау сілтемесін ашыңыз.";
 if(text.includes("password")&&(text.includes("weak")||text.includes("characters")||text.includes("length")))return"Құпиясөз талапқа сай емес. Кемінде 10 таңба және әртүрлі таңбалар қолданыңыз.";
 if(text.includes("otp_expired")||text.includes("expired")||text.includes("invalid token"))return"Сілтеменің мерзімі өткен немесе ол жарамсыз. Жаңасын сұраңыз.";
 if(text.includes("rate limit")||text.includes("too many"))return"Сұрау тым жиі жіберілді. Біраздан кейін қайталап көріңіз.";
 if(text.includes("network")||text.includes("fetch"))return"Серверге қосыла алмадық. Интернетті тексеріп, қайталап көріңіз.";
 return"Сұрауды орындау мүмкін болмады. Деректерді тексеріп, қайталап көріңіз.";
}
